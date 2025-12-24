import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';
import 'package:transport_app/core/services/dependancy_injection.dart';
import 'package:transport_app/presentation/location/sevices/background_service.dart';
import 'package:transport_app/presentation/pages/login/cubit/login_cubit.dart';
import 'package:transport_app/utils/constants/db_constants.dart';

import '../../data/resource/local/local_db.dart';
import '../../data/resource/local/student_db.dart';
import '../../data/resource/local/trip_db.dart';
import '../providers/nfc_provider.dart';

class MyAlertDialog extends StatelessWidget {
  const MyAlertDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Confirmation'),
      content: const Text('Are you sure you want to proceed?'),
      actions: <Widget>[
        TextButton(
          child: const Text('Yes'),
          onPressed: () {
            BackgroundService().stopService();
            Provider.of<NfcProvider>(context, listen: false).stop();
            clearData();
            TripDB.clearDB();
            StudentDb.clardb();
            Hive.box(tripDb).clear();
            Hive.box(tripDb).clear();
            // Handle 'Yes' button tap
            //context.pushReplacement(Routes.root.name);
            // context.pushReplacementNamed(Routes.root.name);
            locator<LoginCubit>().logout();
            context.pop();
          },
        ),
        TextButton(
          child: const Text('No'),
          onPressed: () {
            // Handle 'No' button tap
            Navigator.of(context)
                .pop(false); // Return false when 'No' is pressed
          },
        ),
      ],
    );
  }
}
