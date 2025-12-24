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

    // Convert each LocationModel to a JSON object
    final locationData =
        locationBox.values.map((location) => location.toJson()).toList();
    final jsonString = jsonEncode(locationData);
    final builder = MqttClientPayloadBuilder();
    builder.addUTF8String(jsonString);

    final busId0 = await box.get(busId);
    final topic0 = await box.get(topic);

    if (busId0 == null || topic0 == null) {
      log('Bus ID or Topic missing during publishing.');
      return;
    }

    log("Publishing to topic: $topic0");
    client.publishMessage(topic0, MqttQos.atLeastOnce, builder.payload!);
    log('Location data published: $locationData');

    await locationBox.clear(); // Clear local data after publishing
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
    client.port = 8883;
    client.secure = true;
    client.keepAlivePeriod = 20;

    final context = SecurityContext.defaultContext;
    try {
      // Load certificates
      final rootCA = await rootBundle.load('assets/certs/AmazonRootCA3.pem');
      context.setTrustedCertificatesBytes(rootCA.buffer.asUint8List());

      final clientCert =
          await rootBundle.load('assets/certs/certificate.pem.crt');
      context.useCertificateChainBytes(clientCert.buffer.asUint8List());

      final privateKey = await rootBundle.load('assets/certs/private.pem.key');
      context.usePrivateKeyBytes(privateKey.buffer.asUint8List());

      client.securityContext = context;

      await client.connect();
      if (client.connectionStatus!.state == MqttConnectionState.connected) {
        log('Connected to MQTT broker securely.');
      } else {
        log('Failed to connect securely.');
      }
    } catch (e) {
      log('Error connecting to MQTT: $e');
      client.disconnect();
    }
  }
}
