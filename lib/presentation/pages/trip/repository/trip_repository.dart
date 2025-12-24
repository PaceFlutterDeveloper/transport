import 'dart:developer';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:dio/dio.dart';
import 'package:either_dart/either.dart';
import 'package:flutter/foundation.dart';
import 'package:transport_app/core/error/error_exception.dart';
import 'package:transport_app/core/services/api_services.dart';
import 'package:transport_app/utils/constants/api_constant.dart';
import 'package:transport_app/utils/extensions/current_date.dart';
import 'package:transport_app/utils/extensions/device_info_extension.dart';

class TripRepository {
  final DioAPIServices dioAPIServices;
  final DeviceInfoPlugin _deviceInfo = DeviceInfoPlugin();
  TripRepository({required this.dioAPIServices});
  Future<Either<MyError, dynamic>> getBusNumber() async {
    String iemiNumber = await _deviceInfo.getImeiNumber();
    var response = await dioAPIServices.getRequest(
      await ApiConstants.getBusesUrl() + iemiNumber,
      "",
    );

    if (response.isLeft) {
      return Left(response.left);
    } else {
      log(response.right.toString());
      return Right(response.right);
    }
  }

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

    var response = await dioAPIServices.postAPI(
        url: await ApiConstants.getStartTripUrl(), body: formData);

    if (response.isLeft) {
      return Left(response.left);
    } else {
      return Right(response.right);
    }
  }

  Future<Either<MyError, dynamic>> stopTrip(
      {required String tripType,
      required String tripId,
      required String busNumber}) async {
    // Create FormData object and add form fields
    FormData formData = FormData.fromMap({
      'page': 'startTrip',
      'ACTION': 'STOP',
      'IMEI': await _deviceInfo.getImeiNumber(),
      'BUS_NO': busNumber,
      'START_TIME': currentDateTime(),
      'TRIP_TYPE': tripType,
      'TRIP_ID': tripId,
    });
    if (kDebugMode) {
      print('Form Data:');
    }
    for (MapEntry<String, dynamic> entry in formData.fields) {
      if (kDebugMode) {
        print('${entry.key}: ${entry.value}');
      }
    }

    var response = await dioAPIServices.postAPI(
        url: await ApiConstants.getStartTripUrl(), body: formData);

    if (response.isLeft) {
      return Left(response.left);
    } else {
      return Right(response.right);
    }
  }
}
