/// Veli Ödevler VÖ1 (2026-12-03): çocuğun tek bir ödevi (salt okunur).
/// Sunucu: `ChildDashboardResponse.assignmentItems` (en çok 60; iptal edilenler
/// gelmez, onaylananlar yalnız son 30 gün).
library;

/// Ödevde topun kimde olduğu (veli gözünden).
enum ChildAssignmentPhase { todo, withTeacher, revision, approved }

/// Sunucu durum adını faza çevirir; iptal ve bilinmeyen durum `null`.
ChildAssignmentPhase? childAssignmentPhaseOf(String status) => switch (status) {
  'Pending' => ChildAssignmentPhase.todo,
  'InProgress' || 'Completed' => ChildAssignmentPhase.withTeacher,
  'ReturnedForRevision' => ChildAssignmentPhase.revision,
  'Approved' => ChildAssignmentPhase.approved,
  _ => null,
};

class ChildAssignmentItem {
  const ChildAssignmentItem({
    required this.id,
    required this.title,
    required this.createdOnUtc,
    required this.status,
    this.description,
    this.teacherName,
    this.subject,
    this.dueDateUtc,
    this.submittedOnUtc,
    this.isLate = false,
    this.score,
    this.gradedOnUtc,
    this.teacherFeedback,
  });

  final String id;
  final String title;
  final String? description;

  /// Öğretmenin adı; profili yoksa `null` (uydurulmaz).
  final String? teacherName;

  /// Ders = öğretmenin ana branşı; yoksa `null`.
  final String? subject;
  final DateTime createdOnUtc;
  final DateTime? dueDateUtc;

  /// `Pending` | `InProgress` | `Completed` | `ReturnedForRevision` | `Approved`.
  final String status;

  /// Son teslim anı.
  final DateTime? submittedOnUtc;
  final bool isLate;
  final int? score;
  final DateTime? gradedOnUtc;

  /// Öğretmenin onay ya da düzeltme notu (veliye görünür).
  final String? teacherFeedback;

  /// Eşleyici bilinmeyen durumları atar; burada her zaman bir faz vardır.
  ChildAssignmentPhase get phase =>
      childAssignmentPhaseOf(status) ?? ChildAssignmentPhase.todo;
}
