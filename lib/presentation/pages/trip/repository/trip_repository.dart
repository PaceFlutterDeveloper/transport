import 'dart:developer';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:dio/dio.dart';
import 'package:either_dart/either.dart';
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
    log('🚌 Getting bus number...');
    String iemiNumber = await _deviceInfo.getImeiNumber();
    log('📱 IMEI Number for API: "$iemiNumber"');

    final url = await ApiConstants.getBusesUrl() + iemiNumber;
    log('🌐 Request URL: $url');

    if (iemiNumber.isEmpty) {
      log('⚠️ WARNING: IMEI is empty! API request may fail!');
    }

    var response = await dioAPIServices.getRequest(
      url,
      "",
    );

    if (response.isLeft) {
      log('❌ getBusNumber failed: ${response.left}');
      return Left(response.left);
    } else {
      log('✅ getBusNumber success');
      log('📦 Response: ${response.right.toString()}');
      return Right(response.right);
    }
  }

  Future<Either<MyError, dynamic>> startTrip(
      {required String tripId, required String busNumber}) async {
    log('🚀 Starting trip...');
    log('📊 Trip ID: $tripId, Bus Number: $busNumber');

    final imeiNumber = await _deviceInfo.getImeiNumber();
    log('📱 IMEI for startTrip: "$imeiNumber"');

    if (imeiNumber.isEmpty) {
      log('⚠️ WARNING: IMEI is empty in startTrip! API may reject the request!');
    }

    // Create FormData object and add form fields
    FormData formData = FormData.fromMap({
      'page': 'startTrip',
      'ACTION': 'START',
      'IMEI': imeiNumber,
      'BUS_NO': busNumber,
      'START_TIME': currentDateTime(),
      'TRIP_TYPE': tripId,
    });

    log('📤 Form Data being sent:');
    for (MapEntry<String, dynamic> entry in formData.fields) {
      log('   ${entry.key}: ${entry.value}');
    }

    final url = await ApiConstants.getStartTripUrl();
    log('🌐 Request URL: $url');

    var response = await dioAPIServices.postAPI(url: url, body: formData);

    if (response.isLeft) {
      log('❌ startTrip failed: ${response.left}');
      return Left(response.left);
    } else {
      log('✅ startTrip success');
      log('📦 Response: ${response.right}');
      return Right(response.right);
    }
  }

  Future<Either<MyError, dynamic>> stopTrip(
      {required String tripType,
      required String tripId,
      required String busNumber}) async {
    log('🛑 Stopping trip...');
    log('📊 Trip ID: $tripId, Trip Type: $tripType, Bus Number: $busNumber');

    final imeiNumber = await _deviceInfo.getImeiNumber();
    log('📱 IMEI for stopTrip: "$imeiNumber"');

    if (imeiNumber.isEmpty) {
      log('⚠️ WARNING: IMEI is empty in stopTrip! API may reject the request!');
    }

    // Create FormData object and add form fields
    FormData formData = FormData.fromMap({
      'page': 'startTrip',
      'ACTION': 'STOP',
      'IMEI': imeiNumber,
      'BUS_NO': busNumber,
      'START_TIME': currentDateTime(),
      'TRIP_TYPE': tripType,
      'TRIP_ID': tripId,
    });

    log('📤 Form Data being sent:');
    for (MapEntry<String, dynamic> entry in formData.fields) {
      log('   ${entry.key}: ${entry.value}');
    }

    final url = await ApiConstants.getStartTripUrl();
    log('🌐 Request URL: $url');

    var response = await dioAPIServices.postAPI(url: url, body: formData);

    if (response.isLeft) {
      log('❌ stopTrip failed: ${response.left}');
      return Left(response.left);
    } else {
      log('✅ stopTrip success');
      log('📦 Response: ${response.right}');
      return Right(response.right);
    }
  }
}
