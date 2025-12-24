import 'package:get_it/get_it.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:transport_app/core/services/api_services.dart';
import 'package:transport_app/presentation/pages/Students/cubit/student_cubit.dart';
import 'package:transport_app/presentation/pages/Students/repository/student_repository.dart';
import 'package:transport_app/presentation/pages/login/cubit/login_cubit.dart';
import 'package:transport_app/presentation/pages/login/repository/login_repository.dart';
import 'package:transport_app/presentation/pages/trip/cubit/trip_cubit.dart';
import 'package:transport_app/presentation/pages/trip/repository/trip_repository.dart';

GetIt locator = GetIt.instance;

Future<void> serviceLocators() async {
  locator.registerLazySingleton<HiveInterface>(() => Hive);
  // locator.registerLazySingleton(() => InternetConnectionChecker());
  // locator.registerLazySingleton<NetworkInfo>(() => NetworkInfoImpl(locator()));
  locator.registerLazySingleton<DioAPIServices>(() => DioAPIServices());

  // Authentication
  locator.registerLazySingleton<LoginRepository>(
    () => LoginRepository(dioAPIServices: locator()),
  );
  locator.registerLazySingleton<LoginCubit>(
    () => LoginCubit(),
  ); // Strudent
  locator.registerLazySingleton<StudentRepository>(
    () => StudentRepository(dioAPIServices: locator()),
  );
  locator.registerLazySingleton<StudentCubit>(
    () => StudentCubit(),
  );
  // trip
  locator.registerLazySingleton<TripRepository>(
    () => TripRepository(dioAPIServices: locator()),
  );
  locator.registerLazySingleton<TripCubit>(
    () => TripCubit(),
  );
}
