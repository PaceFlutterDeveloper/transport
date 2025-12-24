// import 'package:flutter/material.dart';
// import 'package:flutter_background_geolocation/flutter_background_geolocation.dart'
//     as bg;
// import 'package:mqtt_client/mqtt_client.dart';
// import 'package:mqtt_client/mqtt_server_client.dart';

// class LocationMqttPublisher extends StatefulWidget {
//   const LocationMqttPublisher({super.key});

//   @override
//   LocationMqttPublisherState createState() => LocationMqttPublisherState();
// }

// class LocationMqttPublisherState extends State<LocationMqttPublisher> {
//   final client = MqttServerClient(
//       'a7nalq3sp79e9-ats.iot.ap-south-1.amazonaws.com',
//       'flutter_client'); // Replace with your AWS IoT endpoint

//   bool isConnected = false;
//   bool isSendingLocation = false;
//   String connectionStatus = "Disconnected";

//   TextEditingController clientIdController = TextEditingController();
//   TextEditingController topicController = TextEditingController();

//   @override
//   void initState() {
//     super.initState();
//     configureBackgroundGeolocation();
//   }

//   // Connect to the MQTT broker using TLS/SSL
//   Future<void> connectToMqtt(String clientId, String topic) async {
//     client.port = 8883; // Standard port for MQTT over TLS
//     client.secure = true; // Enable SSL/TLS
//     client.keepAlivePeriod = 20;
//     client.onDisconnected = onDisconnected;
//     client.onConnected = onConnected;
//     client.onSubscribed = onSubscribed;

//     try {
//       await client.connect();
//     } catch (e) {
//       print('Error connecting: $e');
//       client.disconnect();
//     }

//     if (client.connectionStatus!.state == MqttConnectionState.connected) {
//       setState(() {
//         isConnected = true;
//         connectionStatus = "Connected to MQTT broker";
//       });
//       print('Connected to MQTT broker securely.');
//     } else {
//       setState(() {
//         connectionStatus = "Failed to connect";
//       });
//       print('Failed to connect securely.');
//     }
//   }

//   // Configure background geolocation
//   void configureBackgroundGeolocation() {
//     // 1. Listen to location updates from the plugin.
//     bg.BackgroundGeolocation.onLocation((bg.Location location) {
//       if (isConnected) {
//         publishLocation(location.coords.latitude, location.coords.longitude,
//             topicController.text);
//       }
//     });

//     // 2. Listen to motion changes (for more power-efficient tracking)
//     bg.BackgroundGeolocation.onMotionChange((bg.Location location) {
//       print("[motionchange] - $location");
//     });

//     // 3. Configure the plugin with desired options.
//     bg.BackgroundGeolocation.ready(bg.Config(
//       desiredAccuracy: bg.Config.DESIRED_ACCURACY_HIGH,
//       distanceFilter: 10.0,
//       stopOnTerminate: false, // Continue tracking after app is terminated.
//       startOnBoot: true, // Auto start tracking when device is rebooted.
//     )).then((bg.State state) {
//       if (!state.enabled) {
//         print("Background Geolocation is not enabled. Starting...");
//         bg.BackgroundGeolocation.start(); // Start tracking location
//       }
//     });
//   }

//   // Start the location service in background
//   void startSendingLocation() {
//     if (isConnected) {
//       bg.BackgroundGeolocation.start();
//       setState(() {
//         isSendingLocation = true;
//         connectionStatus = "Sending location data in the background...";
//       });
//     }
//   }

//   // Stop the background location service
//   void stopSendingLocation() {
//     bg.BackgroundGeolocation.stop();
//     setState(() {
//       isSendingLocation = false;
//       connectionStatus = "Location updates stopped.";
//     });
//   }

//   // Publish location data to MQTT topic
//   void publishLocation(double latitude, double longitude, String topic) {
//     final builder = MqttClientPayloadBuilder();
//     final locationMessage = {
//       'latitude': latitude,
//       'longitude': longitude,
//       'bus_number': "1234"
//     };
//     builder.addString(locationMessage.toString());

//     client.publishMessage(topic, MqttQos.atLeastOnce, builder.payload!);

//     print('Location data published: $locationMessage');
//   }

//   // Handle connection callbacks
//   void onConnected() {
//     print('Connected to MQTT broker');
//   }

//   void onDisconnected() {
//     setState(() {
//       isConnected = false;
//       connectionStatus = "Disconnected from MQTT broker";
//     });
//     print('Disconnected from MQTT broker');
//   }

//   void onSubscribed(String topic) {
//     print('Subscribed to $topic');
//   }

//   @override
//   void dispose() {
//     client.disconnect();
//     clientIdController.dispose();
//     topicController.dispose();
//     bg.BackgroundGeolocation.stop();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text('MQTT Location Publisher'),
//       ),
//       body: Padding(
//         padding: const EdgeInsets.all(20.0),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.center,
//           children: [
//             TextFormField(
//               controller: clientIdController,
//               decoration: const InputDecoration(
//                 labelText: 'Client ID',
//                 border: OutlineInputBorder(),
//               ),
//             ),
//             const SizedBox(height: 10),
//             TextFormField(
//               controller: topicController,
//               decoration: const InputDecoration(
//                 labelText: 'MQTT Topic',
//                 border: OutlineInputBorder(),
//               ),
//             ),
//             const SizedBox(height: 20),
//             ElevatedButton(
//               onPressed: isConnected
//                   ? null
//                   : () {
//                       connectToMqtt(
//                           clientIdController.text, topicController.text);
//                     },
//               child: const Text("Connect to MQTT Broker"),
//             ),
//             const SizedBox(height: 20),
//             ElevatedButton(
//               onPressed: isSendingLocation
//                   ? null
//                   : () {
//                       startSendingLocation();
//                     },
//               child: const Text("Start Sending Location"),
//             ),
//             const SizedBox(height: 20),
//             ElevatedButton(
//               onPressed: isSendingLocation
//                   ? () {
//                       stopSendingLocation();
//                     }
//                   : null,
//               child: const Text("Stop Sending Location"),
//             ),
//             const SizedBox(height: 20),
//             Text(
//               'Status: $connectionStatus',
//               style: const TextStyle(fontSize: 16, color: Colors.black),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
