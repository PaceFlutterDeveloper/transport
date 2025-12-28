import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:transport_app/core/services/dependancy_injection.dart';
import 'package:transport_app/domain/models/student_attendance_model.dart';
import 'package:transport_app/domain/models/students_model.dart';
import 'package:transport_app/domain/models/trip_model.dart';
import 'package:transport_app/presentation/location/model/location_model.dart';
import 'package:transport_app/utils/constants/db_constants.dart';
import 'package:transport_app/utils/extensions/location_permission.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'app/my_app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  WakelockPlus.enable();
  // Initialize Hive
  await Hive.initFlutter();
  
  // Register all adapters BEFORE opening boxes that use them
  Hive.registerAdapter<Student>(StudentAdapter());
  Hive.registerAdapter<TripModel>(TripModelAdapter());
  Hive.registerAdapter<LocationModel>(LocationModelAdapter());
  Hive.registerAdapter<StudentAttendanceModel>(StudentAttendanceModelAdapter());
  
  // Initialize dependencies
  serviceLocators();
  
  // Open all boxes after adapters are registered
  await Hive.openBox('settingsBox');
  await Hive.openBox(tripDb);
  await Hive.openBox<Student>(students);
  await Hive.openBox<TripModel>(studTrip);
  await Hive.openBox<LocationModel>("locationName");
  await Hive.openBox<StudentAttendanceModel>("tempStudentData");
  await Hive.openBox('trip_data');

  // Request location permission at startup (required for attendance tracking and bus monitoring)
  try {
    await getPermission();
  } catch (e) {
    // Log error but allow app to continue - permission can be requested again at login
    debugPrint('Failed to request location permission: $e');
  }
  
  runApp(const MyApp());
}
