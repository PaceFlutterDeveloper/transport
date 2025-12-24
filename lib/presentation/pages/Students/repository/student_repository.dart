import 'dart:convert';
import 'dart:developer';

import 'package:dio/dio.dart';
import 'package:either_dart/either.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:transport_app/core/error/error_exception.dart';
import 'package:transport_app/core/services/api_services.dart';
import 'package:transport_app/data/resource/local/student_db.dart';
import 'package:transport_app/domain/models/students_model.dart';
import 'package:transport_app/utils/constants/api_constant.dart';
import 'package:transport_app/utils/constants/db_constants.dart';

class StudentRepository {
  final DioAPIServices dioAPIServices;

  StudentRepository({required this.dioAPIServices});
  Future<Either<MyError, dynamic>> fetchStudents(
      {required String tripId}) async {
    var response = await dioAPIServices.getRequest(
        await ApiConstants.getStudentsUrl(tripId), "");

    if (response.isLeft) {
      return Left(response.left);
    } else {
      var box = Hive.box<Student>(students);
      if (box.isNotEmpty) {
      } else {
        for (var item in (response.right)) {
          StudentDb.addStudent(Student.fromJson(item));
        }
      }
      log("Response \n ${(response.right)}");

      return Right(response.right);
    }
  }

// for updating attendce of student when tapping
  Future<Either<MyError, dynamic>> markStudent(
      {required dynamic tripModel}) async {
    log("data $tripModel");
    FormData formData = FormData.fromMap({
      'Json': jsonEncode(tripModel),
    });
    var response = await dioAPIServices.postAPI(
      url: await ApiConstants.getStudAttUrl(),
      body: formData,
    );

    if (response.isLeft) {
      log("Response: ${response.left}");
      return Left(response.left);
    } else {
      log("Response: ${response.right}");
      return Right(response.right);
    }
  }
}
// $TRIPID = $data->TRIP_ID;
// 		$childId = $data->ID;
// 		$NFC_TAG = $data->NFC_TAG;
		
// 		$STUD_CODE = $data->STUDCODE;
		
// 		$ENTRY_TIME = $data->ENTRY_TIME;
// 		$EXIT_TIME = $data->EXIT_TIME;
// 		$ENTRY_STAT = $data->ENTRY_STAT;
// 		$EXIT_STAT = $data->EXIT_STAT;
// $ENTRYLAT = 0;
// 		if(isset($data->ENTRY_LAT)) {
// 			$ENTRYLAT = $data->ENTRY_LAT;
// 		}
// 		$ENTRYLONG = 0;
// 		if(isset($data->ENTRY_LONG)) {
// 			$ENTRYLONG = $data->ENTRY_LONG;
// 		}
		
// 		$EXITLAT = 0;
// 		if(isset($data->EXIT_LAT)) {
// 			$EXITLAT = $data->EXIT_LAT;
// 		}
// 		$EXITLONG = 0;
// 		if(isset($data->EXIT_LONG)) {
// 			$EXITLONG = $data->EXIT_LONG;
// 		}