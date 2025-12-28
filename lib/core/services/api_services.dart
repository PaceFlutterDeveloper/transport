import 'dart:convert';
import 'dart:developer';

import 'package:dio/dio.dart';
import 'package:either_dart/either.dart';
import 'package:transport_app/core/error/error_exception.dart';

class DioAPIServices {
  final Dio _dio = Dio();

  // GET request
  Future<Either<MyError, dynamic>> getRequest(
    String endpoint,
    String? token, {
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      log('🌐 GET Request initiated');
      log('📍 Endpoint: $endpoint');
      if (queryParameters != null && queryParameters.isNotEmpty) {
        log('🔍 Query Parameters: $queryParameters');
      }
      log('🔑 Token: ${token != null ? "Present" : "Not provided"}');

      _dio.options = BaseOptions(
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'token': token
        },
      );
      final response =
          await _dio.get(endpoint, queryParameters: queryParameters);

      log('✅ GET Request successful');
      log('📊 Status Code: ${response.statusCode}');
      log('📦 Response Data: ${response.data}');

      return Right(json.decode(response.data));
    } on DioException catch (e) {
      log('❌ GET Request failed');
      log('⚠️ Error Type: ${e.type}');
      log('💬 Error Message: ${e.message}');
      log('📍 Failed Endpoint: $endpoint');
      if (e.response != null) {
        log('📊 Status Code: ${e.response?.statusCode}');
        log('📦 Error Response: ${e.response?.data}');
      }
      return Left(_handleError(e));
    }
  }

  // POST request
  Future<Either<MyError, dynamic>> postAPI({
    dynamic body,
    String url = '',
    String authorization = '',
  }) async {
    try {
      log('🌐 POST Request initiated');
      log('📍 URL: $url');
      log('🔑 Token: ${authorization.isNotEmpty ? "Present" : "Not provided"}');
      log('📤 Request Body: $body');

      _dio.options = BaseOptions(
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'token': authorization
        },
      );
      final response = await _dio.post(url, data: body);

      log('✅ POST Request successful');
      log('📊 Status Code: ${response.statusCode}');
      log('📦 Response Data: ${response.data}');

      return Right(json.decode(response.data));
    } on DioException catch (e) {
      log('❌ POST Request failed');
      log('⚠️ Error Type: ${e.type}');
      log('💬 Error Message: ${e.message}');
      log('📍 Failed URL: $url');
      if (e.response != null) {
        log('📊 Status Code: ${e.response?.statusCode}');
        log('📦 Error Response: ${e.response?.data}');
      }
      return Left(_handleError(e));
    }
  }

  // PUT request
  Future<Either<MyError, dynamic>> putRequest(
    String endpoint,
    String? token,
    dynamic data,
  ) async {
    try {
      log('🌐 PUT Request initiated');
      log('📍 Endpoint: $endpoint');
      log('🔑 Token: ${token != null ? "Present" : "Not provided"}');
      log('📤 Request Data: $data');

      _dio.options = BaseOptions(
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'token': token
        },
      );
      final response = await _dio.put(endpoint, data: data);

      log('✅ PUT Request successful');
      log('📊 Status Code: ${response.statusCode}');
      log('📦 Response Data: ${response.data}');

      return Right(json.decode(response.data));
    } on DioException catch (e) {
      log('❌ PUT Request failed');
      log('⚠️ Error Type: ${e.type}');
      log('💬 Error Message: ${e.message}');
      log('📍 Failed Endpoint: $endpoint');
      if (e.response != null) {
        log('📊 Status Code: ${e.response?.statusCode}');
        log('📦 Error Response: ${e.response?.data}');
      }
      return Left(_handleError(e));
    }
  }

  // DELETE request
  Future<Either<MyError, dynamic>> deleteRequest(
    String endpoint,
    String? token,
  ) async {
    try {
      log('🌐 DELETE Request initiated');
      log('📍 Endpoint: $endpoint');
      log('🔑 Token: ${token != null ? "Present" : "Not provided"}');

      _dio.options = BaseOptions(
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
          'token': token
        },
      );
      final response = await _dio.delete(endpoint);

      log('✅ DELETE Request successful');
      log('📊 Status Code: ${response.statusCode}');
      log('📦 Response Data: ${response.data}');

      return Right(response.data);
    } on DioException catch (e) {
      log('❌ DELETE Request failed');
      log('⚠️ Error Type: ${e.type}');
      log('💬 Error Message: ${e.message}');
      log('📍 Failed Endpoint: $endpoint');
      if (e.response != null) {
        log('📊 Status Code: ${e.response?.statusCode}');
        log('📦 Error Response: ${e.response?.data}');
      }
      return Left(_handleError(e));
    }
  }

  // Error handling method
  MyError _handleError(DioException error) {
    log('🔧 Handling DioException');
    log('🔴 Exception Type: ${error.type}');

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        log('⏱️ Timeout Error: ${error.type}');
        return const MyError(
            key: AppError.unknown, message: 'Connection Timeout');
      case DioExceptionType.badResponse:
        final statusCode = error.response?.statusCode;
        log('📊 Bad Response - Status Code: $statusCode');
        log('📦 Response Data: ${error.response?.data}');

        switch (statusCode) {
          case 400:
            log('⚠️ Error 400: Bad Request');
            return const MyError(
                key: AppError.badRequest, message: 'Bad Request');
          case 401:
            log('⚠️ Error 401: Unauthorized');
            // Hive.box<AuthModel>(USERDB).clear();
            return const MyError(
                key: AppError.unauthorized, message: 'Unauthorized');
          case 403:
            log('⚠️ Error 403: Forbidden');
            return const MyError(key: AppError.forbidden, message: 'Forbidden');
          case 404:
            log('⚠️ Error 404: Not Found');
            return const MyError(key: AppError.notFound, message: 'Not Found');
          case 500:
            log('⚠️ Error 500: Internal Server Error');
            return const MyError(
                key: AppError.internalServerError,
                message: 'Internal Server Error');
          default:
            log('⚠️ Unknown Status Code: $statusCode');
            return const MyError(
                key: AppError.unknown, message: 'Unknown Error');
        }
      case DioExceptionType.cancel:
        log('🚫 Request Cancelled');
        return const MyError(
            key: AppError.unknown, message: 'Request Cancelled');
      case DioExceptionType.unknown:
      default:
        log('❓ Unknown Error: ${error.message}');
        return MyError(key: AppError.unknown, message: error.message);
    }
  }
}
