import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:transport_app/core/services/dependancy_injection.dart';
import 'package:transport_app/presentation/location/sevices/background_service.dart';
import 'package:transport_app/presentation/pages/login/cubit/login_cubit.dart';
import 'package:transport_app/presentation/widgets/custom_drop_down.dart';
import 'package:transport_app/utils/extensions/toast.dart';

import '../../widgets/custom_textformfield.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  String selectedSchool = "";
  List schools = [
    "pace",
    "demo",
    "iiss",
    "gaes",
    "cbsa",
    "dpsa",
    "pbss",
    "pmbs",
    "pcbs",
    "sisd",
  ];
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
          child: Padding(
              padding: const EdgeInsets.all(18.0),
              child: BlocConsumer<LoginCubit, LoginState>(
                builder: (context, state) => state.when(
                  initial: () => uiWidget(),
                  loading: () => uiWidget(isLoading: true),
                  error: (message) => uiWidget(),
                  success: (message) => uiWidget(),
                  logout: () => uiWidget(),
                ),
                listener: (context, state) {
                  state.when(
                    initial: () {},
                    loading: () {},
                    error: (message) {
                      showToast(message);
                    },
                    success: (message) {
                      showToast(message);
                    },
                    logout: () {},
                  );
                },
              ))),
    );
  }

  uiWidget({bool isLoading = false}) {
    return SingleChildScrollView(
      child: Form(
        key: _formKey,
        child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                  child: Image.asset(
                "assets/logo/group.png",
                height: MediaQuery.sizeOf(context).height * 0.22,
              )),
              Center(
                child: Text(
                  "PG Transport",
                  style: Theme.of(context).textTheme.headlineMedium!.apply(
                        color: const Color(0xff312e49),
                      ),
                ),
              ),
              Text(
                "Login",
                style: Theme.of(context).textTheme.headlineSmall!.apply(
                      color: const Color(0xff312e49),
                    ),
              ),
              const SizedBox(height: 10.80),
              DropdownInput(
                getLabel: (school) =>
                    capitalizeWords(school) ?? 'No School selected',
                options: schools,
                value: selectedSchool,
                onChanged: (p0) async {
                  setState(() {
                    selectedSchool = p0;
                  }); // Store the selected school in Hive for global usage
                  var box = Hive.box('settingsBox');
                  box.put(
                      'schoolCode', selectedSchool); // Save the selected school
                },
              ),
              const SizedBox(height: 10.80),
              const Text(
                "Username",
                style: TextStyle(
                  color: Color(0xff312e49),
                  fontSize: 14,
                  fontFamily: "Glory",
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              CustomTexformFieldWidget(
                hintText: "Enter username",
                textEditingController: emailController,
              ),
              const SizedBox(height: 15),
              const Text(
                "Password",
                style: TextStyle(
                  color: Color(0xff312e49),
                  fontSize: 14,
                  fontFamily: "Glory",
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              CustomTexformFieldWidget(
                hintText: "Enter Password",
                obsecureText: true,
                textEditingController: passwordController,
              ),
              const SizedBox(height: 54.80),
              Ink(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  color: const Color(0xFFB22222),
                ),
                child: InkWell(
                  // onTap: () async {
                  //   if (emailController.text.isNotEmpty &&
                  //       passwordController.text.isNotEmpty &&
                  //       selectedSchool != "") {
                  //     bool hasPermission = await BackgroundService()
                  //         .requestLocationPermissionAlways();
                  //     if (hasPermission) {
                  //       locator<LoginCubit>().login(
                  //           userName: emailController.text,
                  //           password: passwordController.text);
                  //       // Permission granted, proceed with location-related functionality
                  //     } else {
                  //       await openAppSettings();
                  //       // Permission denied, handle appropriately
                  //     }
                  //   }

                  //   //     Navigator.pushNamed(context, OtpScreen.routeName);
                  // },

                  //ashiq's code to handle location permission

                  // onTap: () async {
                  //   if (emailController.text.isNotEmpty &&
                  //       passwordController.text.isNotEmpty &&
                  //       selectedSchool != "") {
                  //     // First, check if we have at least "When In Use"
                  //     var whenInUseStatus =
                  //         await Permission.locationWhenInUse.status;

                  //     if (!whenInUseStatus.isGranted) {
                  //       // Request "When In Use" first
                  //       var result =
                  //           await Permission.locationWhenInUse.request();

                  //       if (!result.isGranted) {
                  //         showToast(
                  //             "Location permission is required to use this app");
                  //         if (result.isPermanentlyDenied) {
                  //           await openAppSettings();
                  //         }
                  //         return;
                  //       }
                  //     }

                  //     // Now try to upgrade to "Always" (optional)
                  //     var alwaysStatus = await Permission.locationAlways.status;
                  //     if (!alwaysStatus.isGranted) {
                  //       // Request "Always" but don't block login if denied
                  //       await Permission.locationAlways.request();
                  //     }

                  //     // Proceed with login regardless of "Always" permission
                  //     locator<LoginCubit>().login(
                  //         userName: emailController.text,
                  //         password: passwordController.text);
                  //   }
                  // },

                  // Updated code to directly request "Always" permission

                  onTap: () async {
                    // Validate fields first
                    if (emailController.text.isEmpty ||
                        passwordController.text.isEmpty ||
                        selectedSchool.isEmpty) {
                      showToast("Please fill all fields");
                      return;
                    }

                    // Check if location services are enabled
                    bool serviceEnabled =
                        await Geolocator.isLocationServiceEnabled();
                    if (!serviceEnabled) {
                      showToast("Please enable location services");
                      return;
                    }

                    // Check current permission status
                    LocationPermission permission =
                        await Geolocator.checkPermission();

                    debugPrint("Current permission status: $permission");

                    // Handle denied - request permission
                    if (permission == LocationPermission.denied) {
                      permission = await Geolocator.requestPermission();
                      debugPrint(
                          "After request, permission status: $permission");

                      if (permission == LocationPermission.denied) {
                        showToast("Location permission is required");
                        return;
                      }
                    }

                    // Handle permanently denied - need to open settings
                    if (permission == LocationPermission.deniedForever) {
                      showToast(
                          "Please enable location permission in settings");
                      await Geolocator.openAppSettings();
                      return;
                    }

                    // If we reach here, permission is either whileInUse or always - PROCEED!
                    if (permission == LocationPermission.whileInUse ||
                        permission == LocationPermission.always) {
                      debugPrint(
                          "Permission granted, proceeding with login...");
                      locator<LoginCubit>().login(
                        userName: emailController.text,
                        password: passwordController.text,
                      );
                    }
                  },

                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 13,
                    ),
                    child: isLoading
                        ? const Center(
                            child: CircularProgressIndicator(
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            "Login",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontFamily: "Glory",
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 54.80),
            ]),
      ),
    );
  }
}

String? capitalizeWords(String input) {
  if (input.isEmpty) return input;

  return input.split(' ').map((word) {
    if (word.isEmpty) return word; // In case of multiple spaces
    return word[0].toUpperCase() + word.substring(1).toLowerCase();
  }).join(' ');
}
