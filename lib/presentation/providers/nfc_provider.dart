// ignore_for_file: use_build_context_synchronously

import 'dart:async'; // Add this import for Timer
import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart' as geolocator;
import 'package:geolocator/geolocator.dart';
import 'package:get_it/get_it.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';
import 'package:nfc_manager/nfc_manager.dart';
import 'package:nfc_manager_ndef/nfc_manager_ndef.dart';
import 'package:transport_app/core/services/dependancy_injection.dart';
import 'package:transport_app/data/resource/local/student_db.dart';
import 'package:transport_app/data/resource/local/trip_db.dart';
import 'package:transport_app/domain/models/student_attendance_model.dart';
import 'package:transport_app/domain/models/students_model.dart';
import 'package:transport_app/domain/models/trip_model.dart';
import 'package:transport_app/presentation/location/model/location_model.dart';
import 'package:transport_app/presentation/pages/Students/repository/student_repository.dart';
import 'package:transport_app/utils/constants/db_constants.dart';
import 'package:transport_app/utils/extensions/toast.dart';

import '../../utils/extensions/current_date.dart';

class NfcProvider with ChangeNotifier {
  final StudentRepository studentRepository = locator<StudentRepository>();
  final HiveInterface hive = GetIt.instance<HiveInterface>();
  StreamSubscription<geolocator.Position>? locationSubscription;
  final locationBox = Hive.box<LocationModel>("locationName");
  NfcStates nfcStates = NfcStates.Uninitialized;
  late MqttServerClient mqttClient;
  Timer? timer; // Declare a Timer
  Timer? locationUpdateTimer; // Timer for time-based location updates

  int nfcData = 0;
  bool isInOut = true;
  bool isNfcStatus = false;

  // Constructor
  // NfcProvider() {
  //   startPeriodicDataCheck(); // Start periodic MQTT sending
  // }

  // Start Timer to send data every 5 seconds
  void startPeriodicDataCheck() {
    timer = Timer.periodic(const Duration(seconds: 5), (Timer t) async {
      await sendData(); // Attempt to send data to MQTT every 5 seconds
    });
  }

  // Cancel the timer when not needed (e.g., on dispose)
  void stopPeriodicDataCheck() {
    timer?.cancel();
  }

  // Start time-based location updates (for smooth real-time tracking)
  void startTimeBasedLocationUpdates() {
    locationUpdateTimer = Timer.periodic(const Duration(seconds: 3), (Timer t) async {
      // Fetch and store current location every 3 seconds for smooth tracking
      final box = Hive.box(tripDb);
      final busId0 = box.get(busId);
      final tripId0 = box.get(tripId);
      
      if (busId0 == null || tripId0 == null) {
        log('⚠️ Trip data not available. Stopping time-based location updates.');
        stopTimeBasedLocationUpdates();
        return;
      }
      
      try {
        final currentPosition = await Geolocator.getCurrentPosition(
          desiredAccuracy: geolocator.LocationAccuracy.high,
        );
        await storeLocation(currentPosition);
        log('📍 Time-based location update: ${currentPosition.latitude}, ${currentPosition.longitude}');
        
        // Try to publish immediately if MQTT is connected
        if (mqttClient.connectionStatus?.state == MqttConnectionState.connected) {
          await sendStoredLocationData();
        }
      } catch (e) {
        log('⚠️ Error in time-based location update: $e');
      }
    });
  }

  // Stop time-based location updates
  void stopTimeBasedLocationUpdates() {
    locationUpdateTimer?.cancel();
  }

  // Convert NFC bytes to decimal
  int toDec(List<int> bytes) {
    int result = 0;
    int factor = 1;
    for (int value in bytes) {
      result += (value & 0xFF) * factor;
      factor *= 256;
    }
    return result;
  }

// Store location in Hive (local DB)
  Future<void> storeLocation(geolocator.Position position) async {
    final box = Hive.box(tripDb);
    final busId0 = box.get(busId); // Remove incorrect await - box.get() is synchronous
    final tripId0 = box.get(tripId); // Remove incorrect await - box.get() is synchronous

    // Check if trip data is available before storing location
    if (busId0 == null || tripId0 == null) {
      log('⚠️ Trip data not available (busId: $busId0, tripId: $tripId0). Cannot store location.');
      log('💡 Location streaming may still be active after trip ended. Consider stopping location streaming.');
      return;
    }

    final location = LocationModel(
      latitude: position.latitude,
      longitude: position.longitude,
      busNumber: busId0.toString(),
      tripId: tripId0.toString(),
      time: DateTime.now().toIso8601String(),
    );

    await locationBox.add(location);
    log('💾 Location stored locally: ${location.toJson()}');
  }

  // Send all stored location data via MQTT
  Future<void> sendStoredLocationData() async {
    if (locationBox.isEmpty) {
      log('ℹ️ No location data to publish (locationName box is empty)');
      return;
    }

    // Verify MQTT connection first
    if (mqttClient.connectionStatus?.state != MqttConnectionState.connected) {
      log('⚠️ MQTT not connected. Cannot publish location data.');
      return;
    }

    // Serialize data to JSON
    final locationData =
        locationBox.values.map((location) => location.toJson()).toList();
    final jsonString = jsonEncode(locationData);
    final builder = MqttClientPayloadBuilder();
    builder.addUTF8String(jsonString);

    final box = Hive.box(tripDb);
    final topic0 = box.get(topic); // Remove incorrect await - box.get() is synchronous

    // Verify topic is not null before publishing
    if (topic0 == null || topic0.toString().isEmpty) {
      log('❌ ERROR: Topic is null or empty. Cannot publish location data.');
      log('💡 Check if trip has been started and topic is set correctly.');
      return;
    }

    // Publish to MQTT
    try {
      log('📡 Publishing location data to topic: $topic0');
      log('📦 Data payload size: ${jsonString.length} bytes');
      mqttClient.publishMessage(topic0.toString(), MqttQos.atLeastOnce, builder.payload!);
      log('✅ Location data published to MQTT successfully');
      log('📍 Published data: $locationData');

      // Only clear location data after successful publish
      await locationBox.clear();
    } catch (e) {
      log('❌ ERROR: Failed to publish location data to MQTT: $e');
      // Don't clear data on error - it will be retried
    }
  }

// Stream Location Data
  void startLocationStreaming() async {
    // Fetch initial location immediately to ensure we have data to publish
    // But only if trip data is available
    final box = Hive.box(tripDb);
    final busId0 = box.get(busId);
    final tripId0 = box.get(tripId);
    
    if (busId0 != null && tripId0 != null) {
      try {
        log('📍 Fetching initial location...');
        final initialPosition = await Geolocator.getCurrentPosition(
          desiredAccuracy: geolocator.LocationAccuracy.high,
        );
        await storeLocation(initialPosition);
        log('📍 Initial location received: ${initialPosition.latitude}, ${initialPosition.longitude}');
        
        // Try to publish initial location if MQTT is connected
        if (mqttClient.connectionStatus?.state == MqttConnectionState.connected) {
          log('🔗 MQTT connected, attempting to publish initial location data...');
          await sendStoredLocationData();
        }
      } catch (e) {
        log('⚠️ Error fetching initial location: $e');
      }
    } else {
      log('⚠️ Trip data not available. Cannot start location streaming.');
      return;
    }

    const locationSettings = geolocator.LocationSettings(
      accuracy: geolocator.LocationAccuracy.high,
      distanceFilter: 1, // Stream every 1 meter (reduced for smoother tracking)
    );

    locationSubscription = geolocator.Geolocator.getPositionStream(
      locationSettings: locationSettings,
    ).listen((geolocator.Position position) async {
      // Check if trip data is still available before storing location
      final box = Hive.box(tripDb);
      final busId0 = box.get(busId);
      final tripId0 = box.get(tripId);
      
      if (busId0 == null || tripId0 == null) {
        log('⚠️ Trip data not available. Stopping location streaming.');
        stopLocationStreaming();
        return;
      }
      
      // Store location in local DB
      await storeLocation(position);
      log('📍 New location received: ${position.latitude}, ${position.longitude}');

      // Try to send location data via MQTT if connectivity is available
      if (mqttClient.connectionStatus?.state == MqttConnectionState.connected) {
        log('🔗 MQTT connected, attempting to publish location data...');
        await sendStoredLocationData();
      } else {
        log('⚠️ MQTT not connected. Location stored locally, will publish when connected.');
        log('📊 Connection state: ${mqttClient.connectionStatus?.state}');
      }
    });
  }

  // NFC Session Handler
  Future<void> listenForNFCEvents(BuildContext context) async {
    log('📱 Starting NFC session setup...');

    await Geolocator.checkPermission();
    log('✅ Location permission checked');

    startPeriodicDataCheck();
    log('⏱️ Periodic data check started');

    await connectMqtt();
    log('🔐 MQTT connection attempted');

    await sendData();
    log('📤 Initial data send attempted');

    startLocationStreaming();
    log('📍 Location streaming started');
    
    // Start time-based location updates for smooth real-time tracking
    startTimeBasedLocationUpdates();
    log('⏰ Time-based location updates started (every 3 seconds)');

    if (Platform.isAndroid || Platform.isIOS) {
      try {
        // IMPORTANT: Stop any existing NFC session first to prevent "session_already_exists" error
        log('🛑 Stopping any existing NFC session...');
        try {
          await NfcManager.instance.stopSession();
          log('✅ Previous NFC session stopped (if any)');
          // Small delay to ensure session is fully stopped
          await Future.delayed(const Duration(milliseconds: 300));
        } catch (e) {
          log('ℹ️ No active session to stop or stop failed: $e');
        }

        log('🎯 Starting new NFC session...');
        await NfcManager.instance.startSession(
          alertMessageIos: 'Hold your NFC tag near the device.',
          onDiscovered: (NfcTag tag) async {
            log('📡 NFC Tag discovered!');
            await _handleNfcTag(tag);
          },
          pollingOptions: {
            NfcPollingOption.iso14443,
            NfcPollingOption.iso15693,
          },
        );
        log('✅ NFC session started successfully');
      } catch (e) {
        log('❌ Error starting NFC session: $e');
        log('📍 Error Type: ${e.runtimeType}');

        if (e is PlatformException) {
          log('🔴 Platform Exception Code: ${e.code}');
          log('🔴 Platform Exception Message: ${e.message}');
          log('🔴 Platform Exception Details: ${e.details}');

          if (e.code == 'session_already_exists') {
            log('💡 Session already exists - attempting force stop and retry...');
            try {
              await NfcManager.instance.stopSession();
              await Future.delayed(const Duration(milliseconds: 500));

              log('🔄 Retrying NFC session start...');
              await NfcManager.instance.startSession(
                alertMessageIos: 'Hold your NFC tag near the device.',
                onDiscovered: (NfcTag tag) async {
                  log('📡 NFC Tag discovered!');
                  await _handleNfcTag(tag);
                },
                pollingOptions: {
                  NfcPollingOption.iso14443,
                  NfcPollingOption.iso15693,
                },
              );
              log('✅ NFC session started successfully after retry');
            } catch (retryError) {
              log('❌ Retry failed: $retryError');
              rethrow;
            }
          }
        }
      }
    } else {
      log('⚠️ Platform not supported for NFC (not Android or iOS)');
    }

    nfcStates = NfcStates.NfcListenable;
    notifyListeners();
    log('✅ NFC session setup completed');
  }

  // Handle discovered NFC Tag
  // Future<void> _handleNfcTag(
  //   NfcTag tag,
  // ) async {
  //   final ndefTag = NdefFormatable.from(tag);
  //   if (ndefTag == null) {
  //     showToast("Invalid NFC Tag or Trip Type not selected.");
  //     return;
  //   }

  //   final identifier = ndefTag.identifier;
  //   final number = toDec(identifier);
  //   nfcData = number;
  //   log("NFC Tag Number: $nfcData");

  //   final position = await Geolocator.getCurrentPosition();
  //   log("Location: ${position.latitude}, ${position.longitude}");

  //   Student? student = StudentDb.getStudentByNfcTag(nfcData.toString());
  //   TripModel tripModel = _createTripModel(student, position);

  //   await _processAttendance(tripModel, student);
  // }


  Future<void> _handleNfcTag(NfcTag tag) async {
  // Get NDEF instance
  final ndef = Ndef.from(tag);
  if (ndef == null) {
    showToast("This tag is not compatible with NDEF or Trip Type not selected.");
    return;
  }

  // Read the NDEF message
  final ndefMessage = await ndef.read();
  log("NDEF Message: ${ndefMessage?.records}");

  // Access UID safely - use dynamic access to work around protected data property
  Uint8List? identifier;
  try {
    // Access tag data through dynamic cast to bypass protected property restriction
    final tagData = (tag as dynamic).data;
    if (tagData is Map) {
      // Try to get identifier from various tag types (nfca, nfcb, nfcf, nfcv)
      if (tagData.containsKey('nfca')) {
        final nfca = tagData['nfca'] as Map?;
        identifier = nfca?['identifier'] as Uint8List?;
      } else if (tagData.containsKey('nfcb')) {
        final nfcb = tagData['nfcb'] as Map?;
        identifier = nfcb?['identifier'] as Uint8List?;
      } else if (tagData.containsKey('nfcf')) {
        final nfcf = tagData['nfcf'] as Map?;
        identifier = nfcf?['identifier'] as Uint8List?;
      } else if (tagData.containsKey('nfcv')) {
        final nfcv = tagData['nfcv'] as Map?;
        identifier = nfcv?['identifier'] as Uint8List?;
      }
    }
  } catch (e) {
    log('Error accessing tag identifier: $e');
    // If identifier extraction fails, set to 0 (will be handled as invalid)
    identifier = null;
  }

  // Convert UID bytes to decimal
  final number = identifier != null ? toDec(identifier) : 0;
  nfcData = number;
  log("NFC Tag Number: $nfcData");

  // Get current location
  final position = await Geolocator.getCurrentPosition();
  log("Location: ${position.latitude}, ${position.longitude}");

  // Lookup student
  Student? student = StudentDb.getStudentByNfcTag(nfcData.toString());
  TripModel tripModel = _createTripModel(student, position);

  await _processAttendance(tripModel, student);
}


  // Create TripModel
  TripModel _createTripModel(Student? student, Position position) {
    final box = Hive.box(tripDb);
    return TripModel(
      tripId: box.get(tripId),
      id: 0,
      name: student?.studName ?? "",
      nfcTag: nfcData.toString(),
      studCode: student?.studCode ?? "",
      entryTime: isInOut ? currentDateTime() : "",
      exitTime: !isInOut ? currentDateTime() : "",
      entryStat: isInOut ? "1" : "0",
      exitStat: !isInOut ? "1" : "0",
      entryLat: isInOut ? position.latitude : 0,
      entryLong: isInOut ? position.longitude : 0,
      exitLat: !isInOut ? position.latitude : 0,
      exitLong: !isInOut ? position.longitude : 0,
      lastUpdated: DateTime.now(),
    );
  }

  // Process and store the attendance
  Future<void> _processAttendance(TripModel tripModel, Student? student) async {
    var box = Hive.box(tripDb);
    final result = TripDB.processTrip(tripModel);

    if (result.status == 2) {
      log("Duplicate Attendance. Total count: ${hive.box<StudentAttendanceModel>("tempStudentData").length}");
      showToast("Duplicate Attendance marked");
      // Navigator.pop(context);
    } else {
      StudentAttendanceModel attendanceModel = StudentAttendanceModel(
        tripId: box.get(tripId),
        id: result.tripModel!.id,
        name: student?.studName ?? "",
        nfcTag: nfcData.toString(),
        studCode: student?.studCode ?? "",
        entryTime: result.tripModel!.entryTime,
        exitTime: result.tripModel!.exitTime,
        entryStat: result.tripModel!.entryStat,
        exitStat: result.tripModel!.exitStat,
        entryLat: result.tripModel!.entryLat,
        entryLong: result.tripModel!.entryLong,
        exitLat: result.tripModel!.exitLat,
        exitLong: result.tripModel!.exitLong,
        lastUpdated: DateTime.now(),
      );
      await hive
          .box<StudentAttendanceModel>("tempStudentData")
          .add(attendanceModel);
      log('Attendance added: ${attendanceModel.toJson()}');
      // Navigator.pop(context);
      showToast(result.status == 1 ? "Attendance marked" : "Exit marked");
    }
  }

  // Handle MQTT Connection
  Future<void> connectMqtt() async {
    final box = Hive.box(tripDb);
    final busId0 = box.get(busId);
    
    // Verify busId is not null
    if (busId0 == null || busId0.toString().isEmpty) {
      log('❌ ERROR: Bus ID is null or empty. Cannot connect to MQTT.');
      return;
    }

    mqttClient = MqttServerClient(
      'a7nalq3sp79e9-ats.iot.ap-south-1.amazonaws.com',
      "$busId0/student",
    )
      ..port = 8883
      ..secure = true
      ..keepAlivePeriod = 20;

    final context = SecurityContext.defaultContext;
    try {
      log('🔐 Loading certificates for MQTT connection...');
      await _loadCertificates(context);
      log('🔌 Attempting to connect to MQTT broker...');
      await mqttClient.connect();
      
      if (mqttClient.connectionStatus!.state == MqttConnectionState.connected) {
        log('✅ Connected to MQTT broker securely.');
        log('📊 Client ID: $busId0/student');
      } else {
        log('❌ Failed to connect to MQTT broker.');
        log('📊 Connection state: ${mqttClient.connectionStatus!.state}');
      }
    } catch (e) {
      log('❌ ERROR connecting to MQTT: $e');
      log('📊 Connection state: ${mqttClient.connectionStatus?.state}');
      try {
        mqttClient.disconnect();
      } catch (disconnectError) {
        log('⚠️ Error during disconnect: $disconnectError');
      }
    }
  }

  // Load Certificates
  Future<void> _loadCertificates(SecurityContext context) async {
    final rootCA = await rootBundle.load('assets/certs/AmazonRootCA3.pem');
    final clientCert =
        await rootBundle.load('assets/certs/certificate.pem.crt');
    final privateKey = await rootBundle.load('assets/certs/private.pem.key');

    context.setTrustedCertificatesBytes(rootCA.buffer.asUint8List());
    context.useCertificateChainBytes(clientCert.buffer.asUint8List());
    context.usePrivateKeyBytes(privateKey.buffer.asUint8List());
  }

  // Send data to MQTT
  Future<void> sendData() async {
    log('📤 sendData Task Event at: ${DateTime.now().toIso8601String()}');
    
    // Check if trip data is still available
    final box = Hive.box(tripDb);
    final busId0 = box.get(busId);
    final tripId0 = box.get(tripId);
    
    if (busId0 == null || tripId0 == null) {
      log('⚠️ Trip data not available. Stopping periodic data check and location streaming.');
      stopPeriodicDataCheck();
      stopLocationStreaming();
      return;
    }
    
    final connectivity = await Connectivity().checkConnectivity();
    
    // Check connection status safely
    final isConnected = mqttClient.connectionStatus?.state == MqttConnectionState.connected;
    
    if (!connectivity.contains(ConnectivityResult.none) && isConnected) {
      // Publish student attendance data if available
      await publishStudentData(
          hive.box<StudentAttendanceModel>("tempStudentData"));
      
      // Also try to publish any stored location data
      if (!locationBox.isEmpty) {
        log('📍 Found stored location data, attempting to publish...');
        await sendStoredLocationData();
      } else {
        // If locationBox is empty, fetch current location and publish it
        // This ensures location data is published regularly even if device hasn't moved 2 meters
        // But only if trip data is available
        final box = Hive.box(tripDb);
        final busId0 = box.get(busId);
        final tripId0 = box.get(tripId);
        
        if (busId0 != null && tripId0 != null) {
          try {
            log('📍 Location box is empty, fetching current location...');
            final currentPosition = await Geolocator.getCurrentPosition(
              desiredAccuracy: geolocator.LocationAccuracy.high,
            );
            await storeLocation(currentPosition);
            log('📍 Current location fetched: ${currentPosition.latitude}, ${currentPosition.longitude}');
            await sendStoredLocationData();
          } catch (e) {
            log('⚠️ Error fetching current location in sendData: $e');
          }
        } else {
          log('⚠️ Trip data not available. Skipping location fetch.');
        }
      }
    } else {
      if (connectivity.contains(ConnectivityResult.none)) {
        log('⚠️ No connectivity. Cannot send data to MQTT.');
      } else {
        log('⚠️ MQTT not connected. Attempting to reconnect...');
        await connectMqtt();
        
        // After reconnection, try to publish pending data
        if (mqttClient.connectionStatus?.state == MqttConnectionState.connected) {
          if (!locationBox.isEmpty) {
            log('📍 Publishing pending location data after reconnection...');
            await sendStoredLocationData();
          } else {
            // Fetch and publish current location after reconnection
            // But only if trip data is available
            final box = Hive.box(tripDb);
            final busId0 = box.get(busId);
            final tripId0 = box.get(tripId);
            
            if (busId0 != null && tripId0 != null) {
              try {
                log('📍 Fetching current location after reconnection...');
                final currentPosition = await Geolocator.getCurrentPosition(
                  desiredAccuracy: geolocator.LocationAccuracy.high,
                );
                await storeLocation(currentPosition);
                await sendStoredLocationData();
              } catch (e) {
                log('⚠️ Error fetching location after reconnection: $e');
              }
            } else {
              log('⚠️ Trip data not available. Skipping location fetch after reconnection.');
            }
          }
        }
      }
    }
  }

  // Publish student attendance data
  Future<void> publishStudentData(
      Box<StudentAttendanceModel> studentBox) async {
    if (studentBox.isEmpty) {
      log('ℹ️ No student attendance data to publish (tempStudentData box is empty)');
      return;
    }

    // Verify MQTT connection first
    if (mqttClient.connectionStatus?.state != MqttConnectionState.connected) {
      log('⚠️ MQTT not connected. Cannot publish student data.');
      return;
    }

    final studentData =
        studentBox.values.map((student) => student.toJson()).toList();
    final jsonString = jsonEncode(studentData);

    final box = Hive.box(tripDb);
    final topicValue = box.get(topicTow);

    // Verify topic is not null before publishing
    if (topicValue == null || topicValue.toString().isEmpty) {
      log('❌ ERROR: Attendance topic is null or empty. Cannot publish student data.');
      log('💡 Check if trip has been started and topicTow is set correctly.');
      return;
    }

    try {
      log('📡 Publishing student attendance data to topic: $topicValue');
      log('📦 Data payload size: ${jsonString.length} bytes');
      mqttClient.publishMessage(topicValue.toString(), MqttQos.atLeastOnce,
          MqttClientPayloadBuilder().addUTF8String(jsonString).payload!);
      log('✅ Student data published to MQTT successfully');
      log('👥 Published data: $studentData');

      // Only clear data after successful publish
      await studentBox.clear();
    } catch (e) {
      log('❌ ERROR: Failed to publish student data to MQTT: $e');
      // Don't clear data on error - it will be retried
    }
  }

  // Utility Functions
  void setInOut(bool value) {
    isInOut = value;
    notifyListeners();
  }

  Future<void> stop() async {
    // Stop NFC session with error handling for devices without NFC support
    try {
      await NfcManager.instance.stopSession();
      log('✅ NFC session stopped successfully');
    } catch (e) {
      // Handle cases where NFC is not supported or session doesn't exist
      if (e is PlatformException) {
        if (e.code == 'not_supported') {
          log('ℹ️ NFC is not supported on this device, skipping stopSession');
        } else {
          log('ℹ️ Error stopping NFC session: ${e.message}');
        }
      } else {
        log('ℹ️ Unexpected error stopping NFC session: $e');
      }
      // Continue with cleanup even if NFC stop fails
    }
    stopLocationStreaming();
    stopPeriodicDataCheck();
    stopTimeBasedLocationUpdates();
  }

// Stop Location Streaming
  void stopLocationStreaming() {
    locationSubscription?.cancel();
  }

  @override
  void dispose() {
    stopPeriodicDataCheck(); // Stop the timer when disposing
    stopLocationStreaming();
    stopTimeBasedLocationUpdates();
    mqttClient.disconnect();
    super.dispose();
  }
}

enum NfcStates {
  Uninitialized,
  NfcListenable,
}
