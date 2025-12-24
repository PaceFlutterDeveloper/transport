import 'dart:developer';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';

class MqttService {
  late MqttServerClient client;

  Future<void> connect(String busId, String topic) async {
    client = MqttServerClient(
      'a7nalq3sp79e9-ats.iot.ap-south-1.amazonaws.com',
      "$busId/student",
    )
      ..port = 8883
      ..secure = true
      ..keepAlivePeriod = 20;

    final context = SecurityContext.defaultContext;
    try {
      await _loadCertificates(context);
      await client.connect();
      log(client.connectionStatus!.state == MqttConnectionState.connected
          ? 'Connected to MQTT broker securely.'
          : 'Failed to connect securely.');
    } catch (e) {
      log('Error connecting to MQTT: $e');
      client.disconnect();
    }
  }

  Future<void> _loadCertificates(SecurityContext context) async {
    final rootCA = await rootBundle.load('assets/certs/AmazonRootCA3.pem');
    final clientCert =
        await rootBundle.load('assets/certs/certificate.pem.crt');
    final privateKey = await rootBundle.load('assets/certs/private.pem.key');

    context.setTrustedCertificatesBytes(rootCA.buffer.asUint8List());
    context.useCertificateChainBytes(clientCert.buffer.asUint8List());
    context.usePrivateKeyBytes(privateKey.buffer.asUint8List());
  }

  Future<void> publish(String topic, String message) async {
    final builder = MqttClientPayloadBuilder();
    builder.addUTF8String(message);
    client.publishMessage(topic, MqttQos.atLeastOnce, builder.payload!);
  }

  void disconnect() {
    client.disconnect();
  }
}
