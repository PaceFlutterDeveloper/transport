import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
// import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:transport_app/core/routes/app_routes.dart';
import 'package:transport_app/core/services/dependancy_injection.dart';
import 'package:transport_app/data/resource/remote/app_providers.dart';
import 'package:transport_app/presentation/location/sevices/background_service.dart';
import 'package:transport_app/presentation/pages/Students/cubit/student_cubit.dart';
import 'package:transport_app/presentation/pages/login/cubit/login_cubit.dart';
import 'package:transport_app/presentation/pages/trip/cubit/trip_cubit.dart';

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  void initState() {
    BackgroundService().requestLocationPermissionAlways();

    FlutterForegroundTask.initCommunicationPort();
    // TODO: implement initState
    super.initState();
  }

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    // Call setStream here after providers

    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => locator<LoginCubit>()),
        BlocProvider(create: (_) => locator<StudentCubit>()),
        BlocProvider(create: (_) => locator<TripCubit>()),
      ],
      child: MultiProvider(
        providers: allProviders(),
        child: Builder(builder: (context) {
          AppRoute.setStream(context);
          return MaterialApp.router(
            debugShowCheckedModeBanner: false,
            title: "PG Transport",
            theme: ThemeData(
              // textTheme: GoogleFonts.robotoTextTheme(),
              scaffoldBackgroundColor: Colors.white,
              appBarTheme: const AppBarTheme(color: Colors.black),
              useMaterial3: true,
              colorScheme: ColorScheme.fromSeed(
                seedColor: const Color.fromARGB(255, 0, 0, 0),
                // ignore: deprecated_member_use
                background: Colors.white,
              ).copyWith(surface: Colors.white),
            ),
            routerConfig: AppRoute.router,
            // home: ValueListenableBuilder(
            //     valueListenable: Hive.box(tripDb).listenable(),
            //     builder: (BuildContext context, Box value, Widget? child) {
            //       if (value.get("logged") != null &&
            //           value.get(tripId) == null &&
            //           value.get(tripName) == null) {
            //         return const TransportScreen();
            //       } else if (value.get(tripId) != null &&
            //           value.get(tripName) != null &&
            //           value.get("logged") != null) {
            //         return const HomeScreen();
            //       } else {
            //         return const LoginScreen();
            //       }
            //     }),
          );
        }),
      ),
    );
  }
}
