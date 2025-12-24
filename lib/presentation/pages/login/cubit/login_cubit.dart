import 'package:bloc/bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:transport_app/core/services/dependancy_injection.dart';
import 'package:transport_app/data/resource/local/local_db.dart';
import 'package:transport_app/data/resource/local/student_db.dart';
import 'package:transport_app/data/resource/local/trip_db.dart';
import 'package:transport_app/presentation/pages/login/repository/login_repository.dart';
import 'package:transport_app/presentation/pages/trip/repository/trip_repository.dart';
import 'package:transport_app/utils/constants/db_constants.dart';

part 'login_cubit.freezed.dart';
part 'login_state.dart';

class LoginCubit extends Cubit<LoginState> {
  LoginCubit() : super(const LoginState.initial());
  final LoginRepository loginRepository = locator<LoginRepository>();
  final TripRepository tripRepository = locator<TripRepository>();
  login({required String userName, required String password}) async {
    emit(const LoginState.loading());
    var res =
        await loginRepository.login(username: userName, password: password);
    if (res.isLeft) {
      emit(LoginState.error(res.left.message ?? "Something went wrong"));
    } else {
      // Debugging: Log the response to check its structure
      print("Right Response: ${res.right}");

      // Ensure 'res.right' is a Map and handle status and message correctly
      var right = res.right as Map<String, dynamic>;
      if (right['status'] == false) {
        emit(LoginState.error(right['message'] ?? "Something went wrong"));
      } else {
        addTripId("logged", "true");
        emit(LoginState.success(right["message"] ?? "Something went wrong"));
      }
    }
  }

  logout() async {
    emit(const LoginState.loading());
    var box = Hive.box(tripDb);
    var res = await tripRepository.stopTrip(
      busNumber: box.get(busId),
      tripId: box.get(tripId),
      tripType: box.get(tripName),
    );
    if (res.isLeft) {
      emit(LoginState.error(res.left.message ?? "Something went wrong"));
    } else {
      if (res.right == null) {
        emit(LoginState.error(res.left.message ?? "Something went wrong"));
      } else {
        await clearData();
        await TripDB.clearDB();
        await StudentDb.clardb();
        await Hive.box(tripDb).clear();
        await Hive.box(tripDb).clear();
        emit(const LoginState.logout());
      }
    }
  }
}
