import 'dart:convert';
import 'dart:developer';

import 'package:dio/dio.dart';
import 'package:either_dart/either.dart';
import 'package:flutter/foundation.dart';
import 'package:transport_app/core/error/error_exception.dart';
import 'package:transport_app/core/services/api_services.dart';
import 'package:transport_app/utils/constants/api_constant.dart';

class LoginRepository {
  final DioAPIServices dioAPIServices;

  LoginRepository({required this.dioAPIServices});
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

    var response = await dioAPIServices.postAPI(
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
}
