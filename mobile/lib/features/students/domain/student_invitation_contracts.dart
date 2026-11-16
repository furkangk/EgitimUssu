class StudentInvitation {
  const StudentInvitation({
    required this.id,
    required this.studentId,
    required this.kind,
    required this.status,
    this.code,
    this.expiresOnUtc,
  });
  final String id, studentId, kind, status;
  final String? code;
  final DateTime? expiresOnUtc;
  bool get pending =>
      status == 'Pending' || status == 'InviteSent' || status == 'Expired';
  factory StudentInvitation.fromJson(
    Map<String, dynamic> json, {
    String? kind,
    String? studentId,
  }) => StudentInvitation(
    id: (json['id'] ?? json['linkId']) as String,
    studentId: studentId ?? json['studentId'] as String,
    kind: kind ?? json['kind'] as String,
    status: json['status'] as String? ?? 'Pending',
    code: json['inviteCode'] as String?,
    expiresOnUtc: DateTime.tryParse(json['expiresOnUtc']?.toString() ?? ''),
  );
}

abstract interface class StudentInvitationRepository {
  Future<StudentInvitation> createSelfParentInvite(String studentId);
  Future<StudentInvitation> inviteStudent(String teacherId, String studentId);
  Future<StudentInvitation> createParentInvite(
    String teacherId,
    String studentId,
  );
  Future<List<StudentInvitation>> listInvitations(String teacherId);
  Future<void> cancelStudentInvite(String linkId);
  Future<void> cancelParentInvite(String inviteId);
  Future<void> claimStudentInvite(String code);
}
