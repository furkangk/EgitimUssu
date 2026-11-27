import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/student_invitation_contracts.dart';

class StudentInvitationsState {
  const StudentInvitationsState({
    this.loading = false,
    this.saving = false,
    this.items = const [],
    this.error,
  });
  final bool loading, saving;
  final List<StudentInvitation> items;
  final String? error;
}

class StudentInvitationsCubit extends Cubit<StudentInvitationsState> {
  StudentInvitationsCubit(this.repository, this.teacherId)
    : super(const StudentInvitationsState());
  final StudentInvitationRepository repository;
  final String teacherId;
  int _generation = 0;
  Future<void> load() async {
    if (isClosed || state.saving) return;
    final generation = ++_generation;
    emit(StudentInvitationsState(loading: true, items: state.items));
    try {
      final items = await repository.listInvitations(teacherId);
      if (!isClosed && generation == _generation) {
        emit(StudentInvitationsState(items: items));
      }
    } on ApiException catch (e) {
      if (!isClosed && generation == _generation) {
        emit(StudentInvitationsState(items: state.items, error: e.message));
      }
    }
  }

  Future<bool> create(String studentId, {required bool parent}) {
    if (studentId.trim().isEmpty) return Future.value(false);
    return _write(() async {
      if (parent) {
        await repository.createParentInvite(teacherId, studentId);
      } else {
        await repository.inviteStudent(teacherId, studentId);
      }
    });
  }

  Future<bool> cancel(StudentInvitation invitation) => _write(
    () => invitation.kind == 'Parent'
        ? repository.cancelParentInvite(invitation.id)
        : repository.cancelStudentInvite(invitation.id),
  );
  Future<bool> claim(String code) => _write(
    () => repository.claimStudentInvite(code.trim().toUpperCase()),
    refresh: false,
  );
  Future<bool> _write(
    Future<void> Function() action, {
    bool refresh = true,
  }) async {
    if (isClosed || state.saving) return false;
    ++_generation;
    emit(StudentInvitationsState(saving: true, items: state.items));
    try {
      await action();
      if (isClosed) return false;
      final items = refresh
          ? await repository.listInvitations(teacherId)
          : state.items;
      if (isClosed) return false;
      emit(StudentInvitationsState(items: items));
      return true;
    } on ApiException catch (e) {
      if (!isClosed) {
        emit(StudentInvitationsState(items: state.items, error: e.message));
      }
      return false;
    }
  }
}
