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
    final busId0 = await box.get(busId);
    final tripId0 = await box.get(tripId);

    final location = LocationModel(
      latitude: position.latitude,
      longitude: position.longitude,
      busNumber: busId0,
      tripId: tripId0,
      time: DateTime.now().toIso8601String(),
    );

    await locationBox.add(location);
    log('Location stored locally: ${location.toJson()}');
  }

  // Send all stored location data via MQTT
  Future<void> sendStoredLocationData() async {
    if (locationBox.isEmpty) return;

    // Serialize data to JSON
    final locationData =
        locationBox.values.map((location) => location.toJson()).toList();
    final jsonString = jsonEncode(locationData);
    final builder = MqttClientPayloadBuilder();
    builder.addUTF8String(jsonString);

    final box = Hive.box(tripDb);
    final topic0 = await box.get(topic);

    // Publish to MQTT
    log("Publishing to topic: $topic0");
    mqttClient.publishMessage(topic0, MqttQos.atLeastOnce, builder.payload!);
    log('Location data published to MQTT: $locationData');

    // Clear location data after publishing
    await locationBox.clear();
  }

// Stream Location Data
  void startLocationStreaming() {
    const locationSettings = geolocator.LocationSettings(
      accuracy: geolocator.LocationAccuracy.high,
      distanceFilter: 2, // Stream every 10 meters
    );

    locationSubscription = geolocator.Geolocator.getPositionStream(
      locationSettings: locationSettings,
    ).listen((geolocator.Position position) async {
      // Store location in local DB
      await storeLocation(position);

      // Try to send location data via MQTT if connectivity is available
      if (mqttClient.connectionStatus!.state == MqttConnectionState.connected) {
        await sendStoredLocationData();
      }
    });
  }

  // NFC Session Handler
  Future<void> listenForNFCEvents(BuildContext context) async {
    await Geolocator.checkPermission();
    startPeriodicDataCheck();
    await connectMqtt();
    await sendData();

    startLocationStreaming(); // Start streaming location

    if (Platform.isAndroid || Platform.isIOS) {
      await NfcManager.instance.startSession(
        alertMessageIos: 'Hold your NFC tag near the device.',
        onDiscovered: (NfcTag tag) async {
          //   showProgressDialog(context);
          log("NFC Tag Data: ${tag.data}");
          await _handleNfcTag(
            tag,
          );
        },
        pollingOptions: {
          NfcPollingOption.iso14443,
          NfcPollingOption.iso15693,
        },
      );
    }
    nfcStates = NfcStates.NfcListenable;
    notifyListeners();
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

  // Access UID safely
  Uint8List? identifier;
  if (tag.data is Map) {
    final tagMap = tag.data as Map;
    identifier = tagMap['id'] as Uint8List?;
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
    mqttClient = MqttServerClient(
      'a7nalq3sp79e9-ats.iot.ap-south-1.amazonaws.com',
      "$busId0/student",
    )
      ..port = 8883
      ..secure = true
      ..keepAlivePeriod = 20;

    final context = SecurityContext.defaultContext;
    try {
      await _loadCertificates(context);
      await mqttClient.connect();
      log(mqttClient.connectionStatus!.state == MqttConnectionState.connected
          ? 'Connected to MQTT broker securely.'
          : 'Failed to connect securely.');
    } catch (e) {
      log('Error connecting to MQTT: $e');
      mqttClient.disconnect();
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
    log('sendData Task Event at: ${DateTime.now().toIso8601String()}');
    final connectivity = await Connectivity().checkConnectivity();
    if (!connectivity.contains(ConnectivityResult.none) &&
        mqttClient.connectionStatus!.state == MqttConnectionState.connected) {
      await publishStudentData(
          hive.box<StudentAttendanceModel>("tempStudentData"));
    } else {
      await connectMqtt();
    }
  }

  // Publish student attendance data
  Future<void> publishStudentData(
      Box<StudentAttendanceModel> studentBox) async {
    if (studentBox.isEmpty) return;

    final studentData =
        studentBox.values.map((student) => student.toJson()).toList();
    final jsonString = jsonEncode(studentData);

    final box = Hive.box(tripDb);
    final topic = box.get(topicTow);

    log("Publishing to topic: $topic");
    mqttClient.publishMessage(topic, MqttQos.atLeastOnce,
        MqttClientPayloadBuilder().addUTF8String(jsonString).payload!);
    log('Student data published: $studentData');

    await studentBox.clear(); // Clear local data after publishing
  }

  // Utility Functions
  void setInOut(bool value) {
    isInOut = value;
    notifyListeners();
  }

  Future<void> stop() async {
    await NfcManager.instance.stopSession();
    stopLocationStreaming();
    stopPeriodicDataCheck();
  }

// Stop Location Streaming
  void stopLocationStreaming() {
    locationSubscription?.cancel();
  }

  @override
  void dispose() {
    stopPeriodicDataCheck(); // Stop the timer when disposing
    stopLocationStreaming();
    mqttClient.disconnect();
    super.dispose();
  }
}

enum NfcStates {
  Uninitialized,
  NfcListenable,
}
