import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/scheduling_contracts.dart';

class StudentLessonRequestsState {
  const StudentLessonRequestsState({
    this.loading = false,
    this.saving = false,
    this.items = const [],
    this.error,
  });
  final bool loading, saving;
  final List<LessonChangeRequest> items;
  final String? error;
}

class StudentLessonRequestsCubit extends Cubit<StudentLessonRequestsState> {
  StudentLessonRequestsCubit(this.repository)
    : super(const StudentLessonRequestsState());
  final SchedulingRepository repository;
  int _generation = 0, _identity = 0;
  String? _student;
  Future<void> load(String studentId) async {
    if (isClosed) return;
    final generation = ++_generation;
    final same = _student == studentId;
    if (!same) _identity++;
    _student = studentId;
    emit(
      StudentLessonRequestsState(
        loading: true,
        saving: same && state.saving,
        items: same ? state.items : [],
      ),
    );
    try {
      final items = await repository.listStudentChangeRequests(studentId);
      if (!isClosed && generation == _generation) {
        emit(StudentLessonRequestsState(items: items, saving: state.saving));
      }
    } on ApiException catch (e) {
      if (!isClosed && generation == _generation) {
        emit(
          StudentLessonRequestsState(
            items: state.items,
            error: e.message,
            saving: state.saving,
          ),
        );
      }
    }
  }

  Future<bool> submit({
    required String studentId,
    required String lessonId,
    required DateTime occurrenceStartAtUtc,
    required LessonChangeRequestKind kind,
    required String reason,
    DateTime? proposedStartAtUtc,
    DateTime? proposedEndAtUtc,
  }) async {
    if (isClosed || state.loading || state.saving || _student != studentId) {
      return false;
    }
    final identity = _identity;
    emit(StudentLessonRequestsState(items: state.items, saving: true));
    try {
      await repository.createChangeRequest(
        studentId: studentId,
        lessonScheduleId: lessonId,
        occurrenceStartAtUtc: occurrenceStartAtUtc,
        kind: kind,
        reason: reason,
        proposedStartAtUtc: proposedStartAtUtc,
        proposedEndAtUtc: proposedEndAtUtc,
      );
      if (isClosed || identity != _identity) return false;
      await load(studentId);
      if (isClosed || identity != _identity) return false;
      final success = state.error == null;
      emit(StudentLessonRequestsState(items: state.items, error: state.error));
      return success;
    } on ApiException catch (e) {
      if (isClosed || identity != _identity) return false;
      if (e.isConflict) await load(studentId);
      if (!isClosed && identity == _identity) {
        emit(StudentLessonRequestsState(items: state.items, error: e.message));
      }
      return false;
    }
  }
}
