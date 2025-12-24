part of 'trip_cubit.dart';

@freezed
class TripState with _$TripState {
  const factory TripState.initial() = _Initial;
  const factory TripState.loading() = _Loading;
  const factory TripState.success({required TransportModel transportModel}) =
      _Success;
  const factory TripState.error(String message) = _Error;

  // START TRIP
  const factory TripState.startTrip({required TransportModel transportModel}) =
      _StartTrip;
  // STOP  TRIP
  const factory TripState.stopTrip({required TransportModel transportModel}) =
      _StopTrip;
  // Stop Trip Success
  const factory TripState.stopTripSuccess({
    required TransportModel transportModel,
    required String message,
    required String id,
  }) = _StopTripSuccess;
  // Stop Trip Error
  const factory TripState.stopTripError(
      {required TransportModel transportModel,
      required String message}) = _StopTripError;
}
