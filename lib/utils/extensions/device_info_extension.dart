import 'dart:developer';
import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';

extension DeviceInfoPluginExtensions on DeviceInfoPlugin {
  Future<String> getImeiNumber() async {
    log('📱 Attempting to get device IMEI/Identifier...');
    String imei = "";

    try {
      if (Platform.isAndroid) {
        log('🤖 Platform: Android');
        final AndroidDeviceInfo androidInfo = await this.androidInfo;
        imei = androidInfo.id; // Access the Android ID as an alternative

        log('✅ Android Device ID retrieved: ${imei.isNotEmpty ? imei : "EMPTY"}');
        log('📊 Device Model: ${androidInfo.model}');
        log('📊 Device Manufacturer: ${androidInfo.manufacturer}');
        log('📊 Android Version: ${androidInfo.version.release}');

        if (imei.isEmpty) {
          log('⚠️ WARNING: Android Device ID is empty!');
        }
      } else if (Platform.isIOS) {
        log('🍎 Platform: iOS');
        final IosDeviceInfo iosInfo = await this.iosInfo;
        imei = iosInfo.identifierForVendor ?? ""; // Use identifierForVendor for iOS

        log('✅ iOS Identifier retrieved: ${imei.isNotEmpty ? imei : "EMPTY"}');
        log('📊 Device Model: ${iosInfo.model}');
        log('📊 Device Name: ${iosInfo.name}');
        log('📊 iOS Version: ${iosInfo.systemVersion}');
        log('📊 Is Physical Device: ${iosInfo.isPhysicalDevice}');

        if (imei.isEmpty) {
          log('⚠️ WARNING: iOS Identifier is empty or null!');
          log('💡 This may happen on simulator or if identifierForVendor is not available');
        }
      } else {
        log('⚠️ Unsupported platform: ${Platform.operatingSystem}');
      }
    } catch (e, stackTrace) {
      log('❌ Failed to get IMEI/Device ID: $e');
      log('📍 Error Type: ${e.runtimeType}');
      log('📚 Stack Trace: $stackTrace');
    }

    if (imei.isEmpty) {
      log('🔴 CRITICAL: Device identifier is EMPTY - API calls may fail!');
    } else {
      log('✅ Final Device Identifier: $imei');
    }

    return imei;
  }
}
