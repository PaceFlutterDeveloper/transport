import 'dart:developer';
import 'package:geolocator/geolocator.dart';

/// Requests location permission at app startup.
/// Handles errors gracefully without throwing exceptions.
Future<void> getPermission() async {
  try {
    // Test if location services are enabled.
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      // Location services are not enabled - log warning but don't block app
      log('⚠️ Location services are disabled. User can enable them in settings.');
      return;
    }

    // Check current permission status
    LocationPermission permission = await Geolocator.checkPermission();
    
    // Request permission if denied
    if (permission == LocationPermission.denied) {
      log('📍 Location permission denied. Requesting permission...');
      permission = await Geolocator.requestPermission();
      
      if (permission == LocationPermission.denied) {
        // Permissions are denied - log warning but don't block app
        // User will be prompted again when trying to use location features (e.g., at login)
        log('⚠️ Location permissions are denied. Permission can be requested again later.');
        return;
      }
      
      if (permission == LocationPermission.deniedForever) {
        // Permissions are denied forever - log warning
        log('⚠️ Location permissions are permanently denied. User needs to enable in settings.');
        return;
      }
      
      log('✅ Location permission granted: $permission');
    } else if (permission == LocationPermission.deniedForever) {
      // Permission was already permanently denied
      log('⚠️ Location permissions are permanently denied. User needs to enable in settings.');
    } else {
      log('✅ Location permission already granted: $permission');
    }
  } catch (e) {
    // Catch any unexpected errors and log them, but don't crash the app
    log('❌ Error requesting location permission: $e');
  }
}
