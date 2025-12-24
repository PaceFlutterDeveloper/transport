// import 'dart:convert';

// import 'package:hive/hive.dart';
// import 'package:transport_app/data/resource/local/trip_db.dart';
// import 'package:transport_app/domain/models/student_attendance_model.dart';
// import 'package:transport_app/domain/models/trip_model.dart';
// import 'package:transport_app/presentation/location/model/location_model.dart';

// class DataService {
//   final HiveInterface hive;

//   DataService(this.hive);

//   Future<void> storeAttendance(StudentAttendanceModel model) async {
//     await hive.box<StudentAttendanceModel>("tempStudentData").add(model);
//   }

//   Future<void> clearAttendance() async {
//     await hive.box<StudentAttendanceModel>("tempStudentData").clear();
//   }

//   Future<void> storeTripModel(TripModel model) async {
//     TripDB.addTrip(model);
//   }

//   Future<void> clearTripModel() async {
//     await TripDB.clardb();
//   }

//   Future<void> storeLocation(LocationModel location) async {
//     await hive.box<LocationModel>("locationName").add(location);
//   }

//   Future<void> clearLocation(LocationModel location) async {
//     await hive.box<LocationModel>("locationName").add(location);
//   }

//   String serializeAttendanceData() {
//     final studentBox = hive.box<StudentAttendanceModel>("tempStudentData");
//     final studentData =
//         studentBox.values.map((student) => student.toJson()).toList();
//     return jsonEncode(studentData);
//   }

//   String serializeLocationData() {
//     final locationBox = hive.box<LocationModel>("locationName");
//     final locationData =
//         locationBox.values.map((location) => location.toJson()).toList();
//     return jsonEncode(locationData);
//   }
// }
