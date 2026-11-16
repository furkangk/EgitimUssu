import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/scheduling_contracts.dart';

class LessonRequestsState {
  const LessonRequestsState({
    this.loading = false,
    this.saving = false,
    this.items = const [],
    this.error,
  });
  final bool loading, saving;
  final List<LessonChangeRequest> items;
  final String? error;
}

class LessonRequestsCubit extends Cubit<LessonRequestsState> {
  LessonRequestsCubit(this.repository) : super(const LessonRequestsState());
  final SchedulingRepository repository;
  int _generation = 0;
  String? _teacher;
  Future<void> load(String teacher) async {
    if (isClosed) return;
    final generation = ++_generation;
    final sameTeacher = _teacher == teacher;
    _teacher = teacher;
    emit(
      LessonRequestsState(
        loading: true,
        saving: sameTeacher && state.saving,
        items: sameTeacher ? state.items : [],
      ),
    );
    try {
      final items = await repository.listTeacherChangeRequests(teacher);
      if (!isClosed && generation == _generation) {
        emit(LessonRequestsState(items: items, saving: state.saving));
      }
    } on ApiException catch (e) {
      if (!isClosed && generation == _generation) {
        emit(
          LessonRequestsState(
            items: state.items,
            error: e.message,
            saving: state.saving,
          ),
        );
      }
    }
  }

  Future<bool> resolve(
    String teacher,
    String id, {
    required bool accept,
    bool isChargeable = false,
  }) async {
    if (isClosed || state.saving || teacher != _teacher) return false;
    emit(LessonRequestsState(items: state.items, saving: true));
    try {
      if (accept) {
        await repository.acceptChangeRequest(id, isChargeable: isChargeable);
      } else {
        await repository.rejectChangeRequest(id);
      }
      if (isClosed || teacher != _teacher) return false;
      await load(teacher);
      if (isClosed || teacher != _teacher) return false;
      final success = state.error == null;
      emit(LessonRequestsState(items: state.items, error: state.error));
      return success;
    } on ApiException catch (e) {
      if (isClosed || teacher != _teacher) return false;
      if (e.isConflict) await load(teacher);
      if (!isClosed && teacher == _teacher) {
        emit(LessonRequestsState(items: state.items, error: e.message));
      }
      return false;
    }
  }
}
