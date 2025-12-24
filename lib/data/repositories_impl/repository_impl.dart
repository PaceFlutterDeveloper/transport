import 'dart:convert';
import 'dart:developer';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:dio/dio.dart';
import 'package:either_dart/either.dart';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:transport_app/core/error/error_exception.dart';
import 'package:transport_app/core/services/api_services.dart';
import 'package:transport_app/data/resource/local/student_db.dart';
import 'package:transport_app/domain/models/students_model.dart';
import 'package:transport_app/domain/repository/repository.dart';
import 'package:transport_app/utils/constants/api_constant.dart';
import 'package:transport_app/utils/constants/db_constants.dart';
import 'package:transport_app/utils/extensions/device_info_extension.dart';

import '../../utils/extensions/current_date.dart';

class RepositoryImpl extends Repository {
  final DioAPIServices apiService;
  final DeviceInfoPlugin _deviceInfo = DeviceInfoPlugin();
  RepositoryImpl(this.apiService);

  @override
  Future<Either<MyError, dynamic>> addTrip(
      {required String tripId, required String busNumber}) {
    // TODO: implement addTrip
    throw UnimplementedError();
  }

  @override
  Future<Either<MyError, dynamic>> fetchStudents(
      {required String tripId}) async {
    var response = await apiService.getRequest(
        await ApiConstants.getStudentsUrl(tripId), "");

    if (response.isLeft) {
      return Left(response.left);
    } else {
      await Hive.box<Student>(students).clear();
      log("Response \n ${jsonDecode(response.right)}");
      for (var item in jsonDecode(response.right)) {
        StudentDb.addStudent(Student.fromJson(item));
      }
      return Right(response.right);
    }
  }

  @override
  Future<Either<MyError, dynamic>> getBusNumber() async {
    String iemiNumber = await _deviceInfo.getImeiNumber();
    var response = await apiService.getRequest(
      await ApiConstants.getBusesUrl() + iemiNumber,
      "",
    );

    if (response.isLeft) {
      return Left(response.left);
    } else {
      return Right(response.right);
    }
  }

  @override
  Future<Either<MyError, dynamic>> login({
    required String username,
    required String password,
  }) async {
    // Create FormData object and add form fields
    FormData formData = FormData.fromMap({
      'username': username,
      'password': password,
    });
    if (kDebugMode) {
      print('Form Data:');
    }
    for (MapEntry<String, dynamic> entry in formData.fields) {
      if (kDebugMode) {
        print('${entry.key}: ${entry.value}');
      }
    }

    var response = await apiService.postAPI(
      url: await ApiConstants.getLoginUrl(),
      body: formData,
      authorization: "",
    );

    if (response.isLeft) {
      log("Login error \n${jsonEncode(response.left)}");
      return Left(response.left);
    } else {
      log("Login response \n${jsonEncode(response.right)}");
      return Right(response.right);
    }
  }

  @override
  Future<Either<MyError, dynamic>> startTrip(
      {required String tripId, required String busNumber}) async {
    // Create FormData object and add form fields
    FormData formData = FormData.fromMap({
      'page': 'startTrip',
      'ACTION': 'START',
      'IMEI': await _deviceInfo.getImeiNumber(),
      'BUS_NO': busNumber,
      'START_TIME': currentDateTime(),
      'TRIP_TYPE': tripId,
    });
    if (kDebugMode) {
      print('Form Data:');
    }
    for (MapEntry<String, dynamic> entry in formData.fields) {
      if (kDebugMode) {
        print('${entry.key}: ${entry.value}');
      }
    }

    var response = await apiService.postAPI(
        url: await ApiConstants.getStartTripUrl(), body: formData);

    if (response.isLeft) {
      return Left(response.left);
    } else {
      return Right(response.right);
    }
  }
}
