import 'dart:developer';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:transport_app/core/utils/go_router_refresh_stream.dart';
import 'package:transport_app/presentation/pages/home/home_screen.dart';
import 'package:transport_app/presentation/pages/login/cubit/login_cubit.dart';
import 'package:transport_app/presentation/pages/login/login_screen.dart';
import 'package:transport_app/presentation/pages/trip/cubit/trip_cubit.dart';
import 'package:transport_app/presentation/pages/trip/pages/transport_screen.dart';
import 'package:transport_app/utils/constants/db_constants.dart';

final List<String> globalPaths = [];

final GlobalKey<NavigatorState> _rootNavigatorKey =
    GlobalKey<NavigatorState>(debugLabel: 'root');

class AppRoute {
  static late BuildContext context;

  static final GoRouter router = GoRouter(
    // navigatorKey: _rootNavigatorKey,
    routes: [
      // GoRoute(
      //   path: Routes.splashScreen.path,
      //   name: Routes.splashScreen.name,
      //   builder: (_, __) => const SplashScreenPage(),
      // ),
      // GoRoute(
      //   path: Routes.intro.path,
      //   name: Routes.intro.name,
      //   builder: (_, __) => const IntroPage(),
      // ),
      GoRoute(
        path: Routes.root.path,
        name: Routes.root.name,
        redirect: (_, __) => Routes.loginPage.path,
      ),
      GoRoute(
        path: Routes.loginPage.path,
        name: Routes.loginPage.name,
        builder: (_, __) => const LoginScreen(),
      ),
      GoRoute(
        path: Routes.homePage.path,
        name: Routes.homePage.name,
        builder: (_, __) => const HomeScreen(),
      ),
      GoRoute(
        path: Routes.transportPage.path,
        name: Routes.transportPage.name,
        builder: (_, __) => BlocProvider.value(
            value: BlocProvider.of<TripCubit>(context)..getBuses(),
            child: const TransportScreen()),
      ),
    ],
    initialLocation: Routes.root.path,
    debugLogDiagnostics: kDebugMode,
    refreshListenable:
        GoRouterRefreshStream(context.watch<LoginCubit>().stream),
    redirect: (_, GoRouterState state) async {
      var box = Hive.box(tripDb);

// Log all key-value pairs in the box
      for (var key in box.keys) {
        log('Key: $key, Value: ${box.get(key)}');
      }

      log("tripId   ${box.get(tripId)}");
      log("tripName   ${box.get(tripName)}");
      log("logged   ${box.get("logged")}");

      if (box.get("logged") != null &&
          box.get(tripId) == null &&
          box.get(tripName) == null) {
        return Routes.transportPage.path;
      } else if (box.get(tripId) != null &&
          box.get(tripName) != null &&
          box.get("logged") != null) {
        return Routes.homePage.path;
      } else {
        return Routes.loginPage.path;
      }

      // return Routes.bottom.path;
    },
  );

  AppRoute.setStream(BuildContext ctx) {
    context = ctx;
  }
}

enum Routes {
  root("/"),
  loginPage("/loginPage"),
  homePage("/homePage"),
  transportPage("/transportpage");

  final String path;

  const Routes(this.path);
}
// hashiqvh@Hashiqs-MacBook-Pro transport % fvm flutter build apk --release  -t lib/main/pax_main.dart