part of 'student_cubit.dart';

@freezed
class StudentState with _$StudentState {
  const factory StudentState.initial() = _Initial;
  const factory StudentState.loading() = _Loading;
  const factory StudentState.success(String message) = _Success;
  const factory StudentState.failure(String error) = _Failure;
}
