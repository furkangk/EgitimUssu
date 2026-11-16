import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../students/domain/student_invitation_contracts.dart';
import '../../domain/parent_contracts.dart';

class StudentParentsState {
  const StudentParentsState({
    this.loading = false,
    this.saving = false,
    this.links = const [],
    this.invitation,
    this.error,
    this.alreadyApproved = false,
  });
  final bool loading, saving, alreadyApproved;
  final List<ChildLink> links;
  final StudentInvitation? invitation;
  final String? error;
}

class StudentParentsCubit extends Cubit<StudentParentsState> {
  StudentParentsCubit(this.parents, this.invites, this.studentId)
    : super(const StudentParentsState());
  final ParentRepository parents;
  final StudentInvitationRepository invites;
  final String studentId;
  int _generation = 0;
  Future<void> load() async {
    if (state.saving) return;
    final generation = ++_generation;
    emit(
      StudentParentsState(
        loading: true,
        links: state.links,
        invitation: state.invitation,
      ),
    );
    try {
      final links = await parents.listStudentLinks(studentId);
      if (!isClosed && generation == _generation) {
        emit(StudentParentsState(links: links, invitation: state.invitation));
      }
    } on ApiException catch (error) {
      if (!isClosed && generation == _generation) {
        emit(
          StudentParentsState(
            links: state.links,
            invitation: state.invitation,
            error: error.message,
          ),
        );
      }
    }
  }

  Future<void> respond(String id, String action) async {
    if (state.saving || isClosed) return;
    ++_generation;
    emit(
      StudentParentsState(
        saving: true,
        links: state.links,
        invitation: state.invitation,
      ),
    );
    try {
      switch (action) {
        case 'approve':
          await parents.approveLink(id);
        case 'reject':
          await parents.rejectLink(id);
        case 'revoke':
          await parents.revokeLink(id);
        default:
          throw ArgumentError.value(action);
      }
      if (isClosed) return;
      final links = await parents.listStudentLinks(studentId);
      if (!isClosed) {
        emit(StudentParentsState(links: links, invitation: state.invitation));
      }
    } on ApiException catch (error) {
      if (isClosed) return;
      if (error.isConflict) {
        try {
          final links = await parents.listStudentLinks(studentId);
          if (isClosed) return;
          final approved =
              action == 'approve' &&
              links.any((l) => l.id == id && l.isApproved);
          emit(
            StudentParentsState(
              links: links,
              invitation: state.invitation,
              alreadyApproved: approved,
              error: approved ? null : error.message,
            ),
          );
        } on ApiException catch (refreshError) {
          if (!isClosed) {
            emit(
              StudentParentsState(
                links: state.links,
                invitation: state.invitation,
                error: refreshError.message,
              ),
            );
          }
        }
      } else {
        emit(
          StudentParentsState(
            links: state.links,
            invitation: state.invitation,
            error: error.message,
          ),
        );
      }
    }
  }

  Future<void> createInvite() async {
    if (state.saving || isClosed) return;
    ++_generation;
    emit(
      StudentParentsState(
        saving: true,
        links: state.links,
        invitation: state.invitation,
      ),
    );
    try {
      final invitation = await invites.createSelfParentInvite(studentId);
      if (!isClosed) {
        emit(StudentParentsState(links: state.links, invitation: invitation));
      }
    } on ApiException catch (error) {
      if (!isClosed) {
        emit(
          StudentParentsState(
            links: state.links,
            invitation: state.invitation,
            error: error.message,
          ),
        );
      }
    }
  }
}
