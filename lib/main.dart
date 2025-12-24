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
  await Hive.initFlutter(); // Initialize dependencies
  serviceLocators();
  await Hive.openBox('settingsBox');
  await Hive.openBox(tripDb);
  Hive.registerAdapter<Student>(StudentAdapter());
  await Hive.openBox<Student>(students);
  Hive.registerAdapter<TripModel>(TripModelAdapter());
  Hive.registerAdapter<LocationModel>(LocationModelAdapter());
  Hive.registerAdapter<StudentAttendanceModel>(StudentAttendanceModelAdapter());
  await Hive.openBox<TripModel>(studTrip);
  await Hive.openBox<LocationModel>("locationName");
  await Hive.openBox<StudentAttendanceModel>("tempStudentData");
  await Hive.openBox('trip_data');

  getPermission();
  runApp(const MyApp());
}
