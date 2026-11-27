import 'package:egitim_ussu_mobile/core/network/api_client.dart';
import '../../domain/student_invitation_contracts.dart';

class StudentInvitationRepositoryImpl implements StudentInvitationRepository {
  @override
  Future<StudentInvitation> createSelfParentInvite(String studentId) async =>
      StudentInvitation.fromJson(
        await client.post(
          '/api/students/profiles/$studentId/self-parent-invite',
          data: <String, dynamic>{},
          idempotent: true,
        ),
        kind: 'Parent',
        studentId: studentId,
      );
  StudentInvitationRepositoryImpl(this.client);
  final ApiClient client;
  @override
  Future<StudentInvitation> inviteStudent(
    String teacherId,
    String studentId,
  ) async => StudentInvitation.fromJson(
    await client.post(
      '/api/students/teachers/$teacherId/students/$studentId/invite',
      data: <String, dynamic>{},
      idempotent: true,
    ),
    kind: 'Student',
  );
  @override
  Future<StudentInvitation> createParentInvite(
    String teacherId,
    String studentId,
  ) async => StudentInvitation.fromJson(
    await client.post(
      '/api/students/profiles/$studentId/parent-invite',
      data: {'teacherUserId': teacherId},
      idempotent: true,
    ),
    kind: 'Parent',
    studentId: studentId,
  );
  @override
  Future<List<StudentInvitation>> listInvitations(String teacherId) async =>
      (await client.getList('/api/students/teachers/$teacherId/invitations'))
          .map(
            (json) => StudentInvitation.fromJson(json as Map<String, dynamic>),
          )
          .toList();
  @override
  Future<void> cancelStudentInvite(String id) async {
    await client.post(
      '/api/students/links/$id/cancel-invite',
      data: <String, dynamic>{},
      idempotent: true,
    );
  }

  @override
  Future<void> cancelParentInvite(String id) async {
    await client.post(
      '/api/students/parent-invites/$id/cancel',
      data: <String, dynamic>{},
      idempotent: true,
    );
  }

  @override
  Future<void> claimStudentInvite(String code) async {
    await client.post(
      '/api/students/links/claim',
      data: {'inviteCode': code.trim().toUpperCase()},
      idempotent: true,
    );
  }
}
