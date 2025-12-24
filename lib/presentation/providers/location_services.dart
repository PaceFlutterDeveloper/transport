import 'dart:developer';

import 'package:geolocator/geolocator.dart';

class LocationService {
  Future<Position?> getCurrentLocation() async {
    Position? position;
    try {
      const LocationSettings locationSettings = LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
      );

      position = await Geolocator.getCurrentPosition(
          locationSettings: locationSettings);

      log('Location: ${position.latitude}, ${position.longitude}');
    } catch (e) {
      log('Error fetching current position: $e');
      position = await Geolocator.getLastKnownPosition();
      if (position != null) {
        log('Last known position fetched: Lat: ${position.latitude}, Lon: ${position.longitude}');
      } else {
        log('No last known position available.');
      }
    }
    return position;
  }
}
