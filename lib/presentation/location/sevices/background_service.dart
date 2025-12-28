import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/services.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:geolocator/geolocator.dart' as geolocator;
import 'package:hive_flutter/hive_flutter.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:transport_app/presentation/location/model/location_model.dart';
import 'package:transport_app/utils/constants/db_constants.dart';
import 'package:transport_app/utils/extensions/current_date.dart';

class BackgroundService {
  /// Request location permission, specifically for background location
  Future<bool> requestLocationPermissionAlways() async {
    // Check if location permission is granted
    PermissionStatus status = await Permission.locationAlways.status;

    if (status.isGranted) {
      return true; // Permission already granted
    }

    // Request location always permission
    status = await Permission.locationAlways.request();

    // Return true if permission is granted
    if (status.isGranted) {
      return true;
    } else if (status.isPermanentlyDenied) {
      // If permanently denied, open app settings
      await openAppSettings();
    }

    return false;
  }

  /// Initialize the foreground task with notification options
  void initService() {
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'foreground_service',
        channelName: 'Foreground Service Notification',
        channelDescription:
            'This notification appears when the service is running.',
        channelImportance: NotificationChannelImportance.LOW,
        priority: NotificationPriority.LOW,
      ),
      iosNotificationOptions: const IOSNotificationOptions(
        showNotification: false,
        playSound: false,
      ),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction:
            ForegroundTaskEventAction.repeat(5000), // Repeat every 5 seconds
        autoRunOnBoot: true, // Start service on boot
        autoRunOnMyPackageReplaced: true, // Auto-restart on package replacement
        allowWakeLock: true, // Keep the CPU awake
        allowWifiLock: true, // Prevent Wi-Fi from going into sleep mode
      ),
    );
  }

  /// Stop the foreground service
  Future<bool> stopService() async {
    bool serviceStopped = true;
    try {
      if (await FlutterForegroundTask.isRunningService) {
        await FlutterForegroundTask.stopService();
      }
      serviceStopped = false;
      log("Foreground service stopped");
    } catch (e) {
      log("Failed to stop foreground service: $e");
      serviceStopped = true;
    }
    return serviceStopped;
  }

  /// Start the foreground service
  Future<bool> startService() async {
    bool serviceStarted = false;

    if (await FlutterForegroundTask.isRunningService) {
      // Restart the service if it is already running
      await FlutterForegroundTask.restartService();
      serviceStarted = true;
      log("Foreground service restarted");
    } else {
      try {
        // Start the foreground service
        await FlutterForegroundTask.startService(
          notificationTitle: 'Foreground Service Running',
          notificationText: 'Sending location updates...',
          callback: startCallback, // Assign the task handler
        );
        serviceStarted = true;
        log("Foreground service started");
      } catch (e) {
        log("Failed to start foreground service: $e");
        serviceStarted = false;
      }
    }

    return serviceStarted;
  }

  /// Request necessary permissions for notifications
  Future<void> requestPermissions() async {
    final notificationPermission =
        await FlutterForegroundTask.checkNotificationPermission();
    if (notificationPermission != NotificationPermission.granted) {
      await FlutterForegroundTask.requestNotificationPermission();
    }
  }
}

// Callback to start the foreground task and assign the TaskHandler
@pragma('vm:entry-point')
void startCallback() {
  FlutterForegroundTask.setTaskHandler(MyTaskHandler());
}

class MyTaskHandler extends TaskHandler {
  late MqttServerClient client;
  late Box box; // Hive box instance

  MyTaskHandler();

  @override
  Future<void> onStart(DateTime timestamp, dynamic starter) async {
    // Initialize Hive in the background task before using it
    await _initHive();
    // Open Hive box for trip data storage
    await _ensureDetailsBoxOpened();

    final busId0 = box.get(busId);
    final topic0 = box.get(topic);

    if (busId0 == null || topic0 == null) {
      log("Bus ID or Topic is null. Skipping MQTT initialization.");
      return;
    }

    log("Bus ID: $busId0");
    log("Topic: $topic0");

    // Initialize MQTT client
    client = MqttServerClient(
        'a7nalq3sp79e9-ats.iot.ap-south-1.amazonaws.com', busId0);

    // Connect to MQTT and open location box
    await connectMqtt();
    await _ensureLocationBoxOpened();

    log('Foreground Service started');
  }

  Future<void> _initHive() async {
    await Hive.initFlutter(); // Ensure Hive is initialized in the background
    log('Hive initialized in background task.');
  }

  /// Ensure that Hive is initialized and the box is opened for trip data
  Future<void> _ensureDetailsBoxOpened() async {
    if (!Hive.isBoxOpen(tripDb)) {
      try {
        box = await Hive.openBox(tripDb);
        log("Hive tripDb box opened");
      } catch (e) {
        log("Error opening Hive box: $e");
      }
    } else {
      box = Hive.box(tripDb);
      log("Hive tripDb box already opened");
    }
  }

  /// Ensure that Hive is initialized and the location and student boxes are opened
  Future<void> _ensureLocationBoxOpened() async {
    if (!Hive.isBoxOpen("locationName")) {
      Hive.registerAdapter(
          LocationModelAdapter()); // Register the LocationModel adapter
      await Hive.openBox<LocationModel>("locationName");
    }
  }

  /// Check for location permissions, including background permissions
  Future<bool> _checkLocationPermission() async {
    if (await Permission.location.isGranted &&
        await Permission.locationAlways.isGranted) {
      return true;
    }

    // Request permissions if not granted
    if (await Permission.location.request().isGranted &&
        await Permission.locationAlways.request().isGranted) {
      return true;
    } else {
      log('Location permission denied.');
      return false;
    }
  }

  /// Handle repeated foreground service events (e.g., location fetching)
  @override
  Future<void> onRepeatEvent(DateTime timestamp) async {
    log('Foreground Task Event at: $timestamp');

    // Ensure location permissions are granted
    if (!(await _checkLocationPermission())) {
      log('Location permissions not granted.');
      return;
    }

    // Fetch current location
    geolocator.Position? pos;
    try {
      pos = await geolocator.Geolocator.getCurrentPosition(
        locationSettings: const geolocator.LocationSettings(
          accuracy: geolocator.LocationAccuracy.bestForNavigation,
          distanceFilter: 5,
        ),
      );
      log('Position fetched: ${pos.latitude}, ${pos.longitude}');
    } catch (e) {
      log('Error fetching current position: $e');

      // Fallback to the last known position
      pos = await geolocator.Geolocator.getLastKnownPosition();
      if (pos != null) {
        log('Last known position fetched: Lat: ${pos.latitude}, Lon: ${pos.longitude}');
      } else {
        log('No last known position available.');
      }
    }

    if (pos == null) {
      log('Unable to fetch location.');
      return;
    }

    final busId0 = await box.get(busId);
    final topic0 = await box.get(topic);

    if (busId0 == null || topic0 == null) {
      log('Bus ID or Topic is missing. Skipping MQTT publishing.');
      return;
    }

    final location = LocationModel(
      latitude: pos.latitude,
      longitude: pos.longitude,
      busNumber: busId0,
      tripId: await box.get(tripId),
      time: currentDateTime(),
    );

    // Open Hive boxes and store location data
    await _ensureLocationBoxOpened();

    final locationBox = Hive.box<LocationModel>("locationName");

    await locationBox.add(location);
    log('Location stored locally: $location');

    // Check network connectivity
    final connectivity = await Connectivity().checkConnectivity();
    if (!connectivity.contains(ConnectivityResult.none)) {
      // If connected to the internet, publish data via MQTT
      if (client.connectionStatus!.state == MqttConnectionState.connected) {
        await _publishLocationData(locationBox);
      } else {
        await connectMqtt();
        if (client.connectionStatus!.state == MqttConnectionState.connected) {
          await _publishLocationData(locationBox);
        }
      }
    } else {
      log('No internet connection. Location saved locally.');
    }
  }

  /// Publish location data to MQTT
  Future<void> _publishLocationData(Box<LocationModel> locationBox) async {
    if (locationBox.isEmpty) return;

    // Verify MQTT connection first
    if (client.connectionStatus?.state != MqttConnectionState.connected) {
      log('⚠️ MQTT not connected. Cannot publish location data.');
      return;
    }

    // Convert each LocationModel to a JSON object
    final locationData =
        locationBox.values.map((location) => location.toJson()).toList();
    final jsonString = jsonEncode(locationData);
    final builder = MqttClientPayloadBuilder();
    builder.addUTF8String(jsonString);

    final busId0 = box.get(busId); // Remove incorrect await - box.get() is synchronous
    final topic0 = box.get(topic); // Remove incorrect await - box.get() is synchronous

    if (busId0 == null || topic0 == null) {
      log('❌ ERROR: Bus ID or Topic missing during publishing.');
      log('💡 Bus ID: $busId0, Topic: $topic0');
      return;
    }

    try {
      log("📡 Publishing location data to topic: $topic0");
      log('📦 Data payload size: ${jsonString.length} bytes');
      client.publishMessage(topic0.toString(), MqttQos.atLeastOnce, builder.payload!);
      log('✅ Location data published to MQTT successfully');
      log('📍 Published data: $locationData');

      // Only clear location data after successful publish
      await locationBox.clear();
    } catch (e) {
      log('❌ ERROR: Failed to publish location data to MQTT: $e');
      // Don't clear data on error - it will be retried
    }
  }

  @override
  Future<void> onDestroy(DateTime timestamp) async {
    log('Foreground Service stopped');
  }

  @override
  void onNotificationPressed() {
    FlutterForegroundTask.launchApp('/');
    log('Notification pressed');
  }

  @override
  void onNotificationDismissed() {
    log('Notification dismissed');
  }

  /// Connect to MQTT server using certificates for authentication
  Future<void> connectMqtt() async {
    log('🔐 Starting MQTT secure connection...');
    log('📍 MQTT Broker: ${client.server}');
    log('🆔 Client ID: ${client.clientIdentifier}');

    client.port = 8883;
    client.secure = true;
    client.keepAlivePeriod = 20;

    log('🔌 Port: ${client.port}');
    log('🔒 Secure: ${client.secure}');
    log('💓 Keep Alive Period: ${client.keepAlivePeriod}s');

    final context = SecurityContext.defaultContext;
    try {
      log('📜 Loading SSL/TLS certificates...');

      // Load Root CA certificate
      log('📥 Loading Root CA: assets/certs/AmazonRootCA3.pem');
      final rootCA = await rootBundle.load('assets/certs/AmazonRootCA3.pem');
      context.setTrustedCertificatesBytes(rootCA.buffer.asUint8List());
      log('✅ Root CA loaded successfully (${rootCA.lengthInBytes} bytes)');

      // Load Client certificate
      log('📥 Loading Client Certificate: assets/certs/certificate.pem.crt');
      final clientCert =
          await rootBundle.load('assets/certs/certificate.pem.crt');
      context.useCertificateChainBytes(clientCert.buffer.asUint8List());
      log('✅ Client certificate loaded successfully (${clientCert.lengthInBytes} bytes)');

      // Load Private key
      log('📥 Loading Private Key: assets/certs/private.pem.key');
      final privateKey = await rootBundle.load('assets/certs/private.pem.key');
      context.usePrivateKeyBytes(privateKey.buffer.asUint8List());
      log('✅ Private key loaded successfully (${privateKey.lengthInBytes} bytes)');

      client.securityContext = context;
      log('🔐 Security context configured');

      log('🌐 Attempting connection to MQTT broker...');
      await client.connect();

      log('📊 Connection Status: ${client.connectionStatus!.state}');
      log('📊 Return Code: ${client.connectionStatus!.returnCode}');

      if (client.connectionStatus!.state == MqttConnectionState.connected) {
        log('✅ Successfully connected to MQTT broker securely.');
      } else {
        log('❌ Failed to connect securely.');
        log('⚠️ Connection State: ${client.connectionStatus!.state}');
        log('⚠️ Return Code: ${client.connectionStatus!.returnCode}');

        // Log detailed connection failure reason
        final returnCode = client.connectionStatus!.returnCode;
        log('🔴 Return Code Details: $returnCode');

        if (returnCode == MqttConnectReturnCode.connectionAccepted) {
          log('🟢 Connection accepted but state is not connected - unusual case');
        } else if (returnCode == MqttConnectReturnCode.unacceptedProtocolVersion) {
          log('🔴 Unacceptable protocol version');
        } else if (returnCode == MqttConnectReturnCode.identifierRejected) {
          log('🔴 Client identifier rejected');
        } else if (returnCode == MqttConnectReturnCode.badUsernameOrPassword) {
          log('🔴 Bad username or password');
        } else if (returnCode == MqttConnectReturnCode.notAuthorized) {
          log('🔴 Not authorized - Check certificate permissions');
        } else {
          log('🔴 Connection failed with return code: $returnCode');
        }
      }
    } catch (e, stackTrace) {
      log('❌ Error connecting to MQTT: $e');
      log('📍 Error Type: ${e.runtimeType}');
      log('📚 Stack Trace: $stackTrace');

      // Check for specific error types
      if (e is SocketException) {
        log('🌐 Socket Error: ${e.message}');
        log('🌐 OS Error: ${e.osError}');
        log('🌐 Address: ${e.address}');
        log('🌐 Port: ${e.port}');
      } else if (e is HandshakeException) {
        log('🤝 TLS Handshake failed: ${e.message}');
        log('💡 Possible causes:');
        log('   - Certificate expired or not yet valid');
        log('   - Certificate doesn\'t match the domain');
        log('   - Root CA not trusted');
        log('   - Private key doesn\'t match certificate');
      } else if (e is CertificateException) {
        log('📜 Certificate Error: ${e.message}');
      } else if (e.toString().contains('Unable to load asset')) {
        log('🐛 Asset Loading Error');
        log('💡 Check if certificate files exist in assets/certs/');
        log('💡 Verify pubspec.yaml includes the assets folder');
      }

      client.disconnect();
      log('🔌 Client disconnected after error');
    }
  }
}
