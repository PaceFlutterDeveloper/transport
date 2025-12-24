import 'package:bloc/bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:transport_app/core/services/dependancy_injection.dart';
import 'package:transport_app/presentation/pages/Students/repository/student_repository.dart';

part 'student_cubit.freezed.dart';
part 'student_state.dart';

class StudentCubit extends Cubit<StudentState> {
  StudentCubit() : super(const StudentState.initial());
  final StudentRepository studentRepository = locator<StudentRepository>();

  fetchStudent(String tripId) async {
    emit(const StudentState.loading());

    var res = await studentRepository.fetchStudents(tripId: tripId);
    res.fold(
      (left) => emit(StudentState.failure(left.message!)),
      (right) => emit(const StudentState.success("Success")),
    );
  }
}
