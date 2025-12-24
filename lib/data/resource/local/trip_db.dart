import 'dart:developer';

import 'package:hive_flutter/hive_flutter.dart';
import 'package:transport_app/domain/models/trip_model.dart';

import '../../../utils/constants/db_constants.dart';

class TripDB {
  static Box<TripModel> get tripBox => Hive.box<TripModel>(studTrip);

  // Add or update trip data based on the incoming data
  static TripDBModel processTrip(TripModel trip) {
    TripDBModel tripDBModel = TripDBModel();
    final box = tripBox;

    // Try to find an existing trip with the same NFC tag
    TripModel? existingTrip;
    try {
      existingTrip = box.values.firstWhere((t) => t.nfcTag == trip.nfcTag);
    } catch (e) {
      log("Trip not found for NFC Tag: ${trip.nfcTag}, treating as new entry.");
    }

    // Case 1: Existing trip found, handle exit update
    if (existingTrip != null) {
      if (existingTrip.entryStat == "1" && trip.exitStat == "1") {
        // Trip exists, update with exit data
        _updateExitForTrip(existingTrip, trip, box);
        tripDBModel.status = 3; // Status 3: Updated with exit data
        tripDBModel.tripModel = trip;
      } else {
        // Prevent duplicate entry or exit updates
        log("Duplicate entry/exit for NFC Tag: ${trip.nfcTag}");
        tripDBModel.status = 2; // Status 2: Duplicate
      }
    }
    // Case 2: New NFC Tag with exit data, treat as entry
    else if (trip.exitStat == "1") {
      log("New NFC tag with exit data detected. Treating as entry.");
      _handleNewExitAsEntry(trip, box);
      tripDBModel.status = 1; // Status 1: New trip added (entry)
      tripDBModel.tripModel = trip;
    }
    // Case 3: New entry data, add as a new trip
    else {
      log("New trip entry detected. Adding trip.");
      _addNewEntry(trip, box);
      tripDBModel.status = 1; // Status 1: New trip added
      tripDBModel.tripModel = trip;
    }

    return tripDBModel;
  }

  // Update the trip with exit data
  static void _updateExitForTrip(
      TripModel existingTrip, TripModel newTrip, Box<TripModel> box) {
    final index = box.keys.firstWhere((key) => box.get(key) == existingTrip);

    if (index != null) {
      existingTrip.exitTime = newTrip.exitTime;
      existingTrip.exitLat = newTrip.exitLat;
      existingTrip.exitLong = newTrip.exitLong;
      existingTrip.exitStat = "1"; // Mark as exited
      existingTrip.lastUpdated = DateTime.now(); // Update timestamp
      log("Trip updated with exit data: ${existingTrip.toString()}");
      box.putAt(index, existingTrip);
    }
  }

  // Add a new trip entry
  static void _addNewEntry(TripModel trip, Box<TripModel> box) {
    // Generate auto-incremented id for the new trip
    final lastItemId = box.values.isNotEmpty ? box.values.last.id : 0;
    final newId = lastItemId + 1;

    // Set the new id and last updated timestamp on the trip
    trip.id = newId;
    trip.lastUpdated = DateTime.now();

    log("Adding new trip entry: ${trip.toString()}");
    box.add(trip);
  }

  // Handle case where "exit" is received for a new NFC tag - treat it as an entry
  static void _handleNewExitAsEntry(TripModel trip, Box<TripModel> box) {
    // Generate auto-incremented id for the new trip
    final lastItemId = box.values.isNotEmpty ? box.values.last.id : 0;
    final newId = lastItemId + 1;

    // Set the new id and last updated timestamp on the trip
    trip.id = newId;
    trip.lastUpdated = DateTime.now();

    // Treat the exit as entry, reset exit fields
    trip.entryTime = trip.exitTime;
    trip.entryLat = trip.exitLat;
    trip.entryLong = trip.exitLong;
    trip.entryStat = "1"; // Mark as entered
    trip.exitStat = "0"; // Reset exit status
    trip.exitLat = 0.0;
    trip.exitLong = 0.0;
    trip.exitTime = "";

    log("Handling new exit as entry: ${trip.toString()}");
    box.add(trip);
  }

  // Fetch all trips
  static List<TripModel> fetchTrips() {
    return tripBox.values.toList();
  }

  // Get the count of entries where entryStat is '1'
  static int getCountOfEntryStat() {
    return tripBox.values.where((trip) => trip.entryStat == '1').length;
  }

  // Get the count of exits where exitStat is '1'
  static int getCountOfExitStat() {
    return tripBox.values.where((trip) => trip.exitStat == '1').length;
  }

  // Get a list of students who are currently "In" (entryStat is '1' and exitStat is '0')
  static List<TripModel> getInStudentList() {
    return tripBox.values
        .where((trip) => trip.entryStat == '1' && trip.exitStat == '0')
        .toList();
  }

  // Get a list of students who are currently "Out" (entryStat is '0' and exitStat is '1')
  static List<TripModel> getOutStudentList() {
    return tripBox.values
        .where((trip) => trip.entryStat == '0' && trip.exitStat == '1')
        .toList();
  }

  // Function to clear all trip data
  static Future<void> clearDB() async {
    await tripBox.clear();
    log("Trip database cleared.");
  }

  // Fetch the most recently updated trip entry
  static TripModel? getLastUpdatedItem() {
    if (tripBox.isEmpty) {
      return null; // Box is empty
    }

    final sortedList = tripBox.values.toList()
      ..sort((a, b) => b.lastUpdated.compareTo(a.lastUpdated));

    return sortedList.first;
  } // New function to check if the "in" count and "out" count are equal

  static bool areInAndOutCountsEqual() {
    int inCount = getCountOfEntryStat();
    int outCount = getCountOfExitStat();
    log("In Count: $inCount, Out Count: $outCount");
    return inCount == outCount;
  }

  // New function to check if the "exception in" and "exception out" counts are equal
  static bool areInAndOutExceptionCountsEqual() {
    int inExceptionCount = getCountOfEntryStat();
    int outExceptionCount = getCountOfExitStat();
    log("In Exception Count: $inExceptionCount, Out Exception Count: $outExceptionCount");
    return inExceptionCount == outExceptionCount;
  }
}

class TripDBModel {
  int status = 0; // Status: 1 = New Trip, 2 = Duplicate, 3 = Updated
  TripModel? tripModel;
}
