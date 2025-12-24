import 'package:either_dart/either.dart';
import 'package:transport_app/core/error/error_exception.dart';

abstract class Repository {
  Future<Either<MyError, dynamic>> addTrip({
    required String tripId,
    required String busNumber,
  });
  Future<Either<MyError, dynamic>> fetchStudents({
    required String tripId,
  });
  Future<Either<MyError, dynamic>> getBusNumber();
  Future<Either<MyError, dynamic>> login({
    required String username,
    required String password,
  });
  Future<Either<MyError, dynamic>> startTrip({
    required String tripId,
    required String busNumber,
  });
}
