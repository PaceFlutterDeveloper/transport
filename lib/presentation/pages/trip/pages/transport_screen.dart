import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:transport_app/core/routes/app_routes.dart';
import 'package:transport_app/core/services/dependancy_injection.dart';
import 'package:transport_app/domain/models/transport_model.dart';
import 'package:transport_app/presentation/pages/Students/cubit/student_cubit.dart';
import 'package:transport_app/presentation/pages/trip/cubit/trip_cubit.dart';
import 'package:transport_app/presentation/providers/nfc_provider.dart';
import 'package:transport_app/presentation/widgets/custom_drop_down.dart';

class TransportScreen extends StatefulWidget {
  const TransportScreen({super.key});

  @override
  State<TransportScreen> createState() => _TransportScreenState();
}

class _TransportScreenState extends State<TransportScreen> {
  Bus? selectedBus;
  Trip? selectedTrip;
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: SafeArea(
            child: BlocConsumer<TripCubit, TripState>(
          builder: (context, state) => state.when(
            initial: () => const Center(
              child: CircularProgressIndicator(),
            ),
            loading: () => const Center(
              child: CircularProgressIndicator(),
            ),
            success: (transportModel) => uiWidget(transportModel),
            error: (message) => Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Center(
                  child: ElevatedButton(
                      onPressed: () {
                        locator<TripCubit>().getBuses();
                      },
                      child: const Text("Retry")),
                )
              ],
            ),
            startTrip: (transportModel) => uiWidget(transportModel),
            stopTrip: (transportModel) => uiWidget(transportModel),
            stopTripSuccess: (transportModel, message, id) =>
                uiWidget(transportModel),
            stopTripError: (transportModel, message) =>
                uiWidget(transportModel),
          ),
          listener: (context, state) {
            state.whenOrNull(
              stopTripSuccess: (transportModel, message, id) {
                Provider.of<NfcProvider>(context, listen: false)
                    .listenForNFCEvents(context);
                BlocProvider.of<StudentCubit>(context).fetchStudent(id);
                context.goNamed(Routes.homePage.name, queryParameters: {
                  'id': id.toString(),
                });
//             .listenForNFCEvents(context);
              },
            );
          },
        )),
      ),
    );
  }

  uiWidget(
    TransportModel transportModel, {
    bool isLoading = false,
  }) {
    log(transportModel.bus.toString());
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Image.asset("assets/images/bus.png"),
          Text(
            "Select Bus",
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(
            height: 10,
          ),
          DropdownInput(
            getLabel: (bus) => bus?.busNo.toString() ?? 'No bus selected',
            options: transportModel.bus,
            value: selectedBus,
            onChanged: (p0) {
              setState(() {
                selectedBus = p0;
              });
            },
          ),
          const SizedBox(
            height: 15,
          ),
          Text(
            "Select Trip",
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(
            height: 10,
          ),
          DropdownInput(
            getLabel: (p0) => p0!.tripName.toString(),
            options: transportModel.trip,
            value: selectedTrip,
            onChanged: (p0) {
              setState(() {
                selectedTrip = p0;
              });
            },
          ),
          const SizedBox(
            height: 20,
          ),
          selectedBus == null && selectedBus == null
              ? const SizedBox()
              : Center(
                  child: isLoading
                      ? const CircularProgressIndicator()
                      : GestureDetector(
                          onTap: () {
                            locator<TripCubit>().startTrip(
                              selectedBus: selectedBus!,
                              selectedTrip: selectedTrip!,
                              transportModel: transportModel,
                              context: context,
                            );
                            //   valstartTrip(context);
                          },
                          child: Container(
                            decoration: BoxDecoration(
                                color: Colors.green,
                                borderRadius: BorderRadius.circular(10)),
                            child: Padding(
                              padding: const EdgeInsets.only(
                                  left: 30.0,
                                  right: 30.0,
                                  top: 18.0,
                                  bottom: 18.0),
                              child: Text(
                                "START",
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge!
                                    .merge(const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w500,
                                    )),
                              ),
                            ),
                          ),
                        ),
                )
        ],
      ),
    );
  }
}
