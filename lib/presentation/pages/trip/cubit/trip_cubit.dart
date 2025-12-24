import 'dart:developer';

import 'package:bloc/bloc.dart';
import 'package:flutter/material.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:transport_app/core/services/dependancy_injection.dart';
import 'package:transport_app/data/resource/local/local_db.dart';
import 'package:transport_app/domain/models/transport_model.dart';
import 'package:transport_app/presentation/pages/trip/repository/trip_repository.dart';
import 'package:transport_app/utils/constants/db_constants.dart';

part 'trip_cubit.freezed.dart';
part 'trip_state.dart';

class TripCubit extends Cubit<TripState> {
  TripCubit() : super(const TripState.initial());
  final TripRepository tripRepository = locator<TripRepository>();

  // START TRIP

  startTrip({
    required Bus selectedBus,
    required Trip selectedTrip,
    required TransportModel transportModel,
    required BuildContext context,
  }) async {
    emit(TripState.startTrip(transportModel: transportModel));
    var res = await tripRepository.startTrip(
        busNumber: selectedBus.busNo, tripId: selectedTrip.tripTypeId);
    if (res.isLeft) {
      emit(TripState.stopTripError(
        message: res.left.message!,
        transportModel: transportModel,
      ));
    } else {
      if (res.right == null) {
        emit(TripState.stopTripError(
          message: "Something went wrong",
          transportModel: transportModel,
        ));
      } else {
        log("Response ${res.right}");
        addTripId(busId, selectedBus.busNo);
        addTripId(tripName, selectedTrip.tripTypeId);
        addTripId(tripId, res.right.toString());
        var box = Hive.box('settingsBox');
        String? schoolCode =
            box.get('schoolCode'); // Retrieve the selected school code
        addTripId(topic, "$schoolCode/transport/bus/${selectedBus.busNo}");
        addTripId(
            topicTow, "$schoolCode/transport/student/${selectedBus.busNo}");

        // _repository.fetchStudents(tripId: res.right);

        emit(TripState.stopTripSuccess(
          message: "Success",
          id: res.right.toString(),
          transportModel: transportModel,
        ));
      }
    }
  }

  // stopTrip({
  //   required Bus selectedBus,
  //   required Trip selectedTrip,
  //   required TransportModel transportModel,
  //   required BuildContext context,
  // }) async {
  //   emit(TripState.startTrip(transportModel: transportModel));
  //   var res = await tripRepository.startTrip(
  //       busNumber: selectedBus.busNo, tripId: selectedTrip.tripTypeId);
  //   if (res.isLeft) {
  //     emit(TripState.stopTripError(
  //       message: res.left.message!,
  //       transportModel: transportModel,
  //     ));
  //   } else {
  //     if (res.right == null) {
  //       emit(TripState.stopTripError(
  //         message: "Something went wrong",
  //         transportModel: transportModel,
  //       ));
  //     } else {
  //       log("Response ${res.right}");
  //       addTripId(busId, selectedBus.busNo);
  //       addTripId(tripName, selectedTrip.tripTypeId);
  //       addTripId(tripId, res.right.toString());
  //       addTripId(topic, "${F.name}/transport/bus/${selectedBus.busNo}");
  //       addTripId(topicTow, "${F.name}/transport/student/${selectedBus.busNo}");
  //       Provider.of<NfcProvider>(context, listen: false)
  //           .listenForNFCEvents(context);
  //       // _repository.fetchStudents(tripId: res.right);

  //       await BackgroundService().startService();
  //       emit(TripState.stopTripSuccess(
  //         message: "Success",
  //         id: res.right.toString(),
  //         transportModel: transportModel,
  //       ));
  //     }
  //   }

  getBuses() async {
    emit(const TripState.loading());
    var res = await tripRepository.getBusNumber();
    if (res.isLeft) {
      emit(TripState.error(res.left.message!));
    } else {
      if (res.right == null) {
        emit(const TripState.error("Something went wrong"));
      } else {
        emit(TripState.success(
            transportModel: TransportModel.fromJson(res.right)));
      }
    }
  }
}
