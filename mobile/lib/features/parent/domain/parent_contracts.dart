import 'package:egitim_ussu_mobile/core/money/money.dart';
import 'package:egitim_ussu_mobile/features/parent/domain/child_assignment_item.dart';

export 'package:egitim_ussu_mobile/features/parent/domain/child_assignment_item.dart';
// Veli (Parent) modülü domain sözleşmeleri: entity'ler + repository arayüzü.
// Backend: `/api/parents` (M09). Bu rol büyük ölçüde okuyan/birleştiren bir read-model rolüdür.

class ParentNotificationPreferences {
  const ParentNotificationPreferences({
    required this.missedAssignment,
    required this.weeklyProgressSummary,
    required this.lessonReminders,
    required this.testResults,
    required this.payments,
    required this.channel,
  });

  final bool missedAssignment;
  final bool weeklyProgressSummary;
  final bool lessonReminders;
  final bool testResults;
  final bool payments;
  final String channel; // Push | Email | Both

  ParentNotificationPreferences copyWith({
    bool? missedAssignment,
    bool? weeklyProgressSummary,
    bool? lessonReminders,
    bool? testResults,
    bool? payments,
    String? channel,
  }) {
    return ParentNotificationPreferences(
      missedAssignment: missedAssignment ?? this.missedAssignment,
      weeklyProgressSummary:
          weeklyProgressSummary ?? this.weeklyProgressSummary,
      lessonReminders: lessonReminders ?? this.lessonReminders,
      testResults: testResults ?? this.testResults,
      payments: payments ?? this.payments,
      channel: channel ?? this.channel,
    );
  }

  static const ParentNotificationPreferences fallback =
      ParentNotificationPreferences(
        missedAssignment: true,
        weeklyProgressSummary: true,
        lessonReminders: false,
        testResults: true,
        payments: false,
        channel: 'Push',
      );
}

class ParentProfile {
  const ParentProfile({
    required this.id,
    required this.userId,
    required this.fullName,
    required this.preferences,
    required this.isActive,
    this.contactPhone,
    this.contactEmail,
  });

  final String id;
  final String userId;
  final String fullName;
  final String? contactPhone;
  final String? contactEmail;
  final ParentNotificationPreferences preferences;
  final bool isActive;
}

/// Veli–çocuk bağı: Pending → Approved / Rejected / Revoked.
class ChildLink {
  const ChildLink({
    required this.id,
    required this.parentUserId,
    required this.studentId,
    required this.status,
    required this.isPrimaryContact,
    required this.requestedOnUtc,
    this.childDisplayName,
    this.parentDisplayName,
    this.relationship,
    this.linkedOnUtc,
    this.progress,
  });

  final String id;
  final String parentUserId;
  final String studentId;
  final String? childDisplayName;
  final String? parentDisplayName;
  final String? relationship;
  final String status; // Pending | Approved | Rejected | Revoked
  final bool isPrimaryContact;
  final DateTime requestedOnUtc;
  final DateTime? linkedOnUtc;
  final ChildProgressSummary? progress;

  bool get isApproved => status == 'Approved';
  bool get isPending => status == 'Pending';

  String get displayName =>
      (childDisplayName != null && childDisplayName!.trim().isNotEmpty)
      ? childDisplayName!
      : 'Öğrenci';
}

class ChildProgressSummary {
  const ChildProgressSummary({
    required this.completedLessonCount,
    required this.openAssignmentCount,
    required this.weeklyStudyMinutes,
    this.lastLessonCompletedAtUtc,
    this.isStudyShared = false,
  });

  final int completedLessonCount;
  final int openAssignmentCount;

  /// Son 7 günün çalışma dakikası; [isStudyShared] `false` ise 0'dır.
  final int weeklyStudyMinutes;
  final DateTime? lastLessonCompletedAtUtc;

  /// Öğrenci çalışma verisini veliyle paylaşıyor mu (sunucu göndermezse kapalı).
  final bool isStudyShared;
}

class ChildDashboard {
  const ChildDashboard({
    required this.studentId,
    required this.linkStatus,
    required this.study,
    required this.lessons,
    required this.assignments,
    required this.payments,
    this.tests = const ChildTests(isShared: false, items: <ChildTestItem>[]),
    this.paymentSummaries = const [],
    this.paymentLines = const [],
    this.upcomingLessons = const <ChildUpcomingLesson>[],
    this.lastLesson,
    this.teacherNotes = const <ChildTeacherNote>[],
    this.assignmentItems = const <ChildAssignmentItem>[],
    this.childDisplayName,
    this.updatedOnUtc,
  });

  /// Yaklaşan öğretmen dersleri (sunucu en çok 5 döner, en yakın önce).
  final List<ChildUpcomingLesson> upcomingLessons;

  /// Son tamamlanan ders; hiç ders bitmediyse null.
  final ChildLastLesson? lastLesson;

  /// Veliye görünür öğretmen notları (en yeni önce).
  final List<ChildTeacherNote> teacherNotes;

  /// Ödevler tek tek (Veli Ödevler VÖ1): sunucu sırasıyla, en çok 60.
  final List<ChildAssignmentItem> assignmentItems;

  final String studentId;
  final String? childDisplayName;
  final String linkStatus;
  final StudySummary study;
  final LessonSummary lessons;
  final AssignmentSummary assignments;
  final PaymentSummary payments;

  /// Son denemeler (en çok 5, en yeni önce). Öğrenci paylaşmıyorsa [ChildTests.isShared] false.
  final ChildTests tests;
  final List<PaymentSummary> paymentSummaries;
  final List<ParentPaymentLine> paymentLines;
  final DateTime? updatedOnUtc;
}

/// Çocuğun yaklaşan bir öğretmen dersi (Dersler sayfası VD1).
class ChildUpcomingLesson {
  const ChildUpcomingLesson({
    required this.id,
    required this.subject,
    required this.startAtUtc,
    required this.endAtUtc,
  });

  final String id;
  final String subject;
  final DateTime startAtUtc;
  final DateTime endAtUtc;
}

/// Çocuğun son tamamlanan dersi.
class ChildLastLesson {
  const ChildLastLesson({
    required this.id,
    required this.topicTitle,
    this.completedOnUtc,
  });

  final String id;
  final String topicTitle;
  final DateTime? completedOnUtc;
}

/// Öğretmenin veliye görünür notu.
class ChildTeacherNote {
  const ChildTeacherNote({
    required this.id,
    required this.content,
    required this.createdOnUtc,
  });

  final String id;
  final String content;
  final DateTime createdOnUtc;
}

/// Velinin çocuk panosundaki deneme sonuçları bölümü.
class ChildTests {
  const ChildTests({required this.isShared, required this.items});

  final bool isShared;
  final List<ChildTestItem> items;
}

class ChildTestItem {
  const ChildTestItem({
    required this.title,
    required this.net,
    required this.takenOnUtc,
  });

  final String title;
  final double net;
  final DateTime takenOnUtc;
}

class StudySummary {
  const StudySummary({
    required this.weeklyStudyMinutes,
    required this.streakDays,
    required this.hasData,
    this.isShared = false,
    this.weeklyBreakdownMinutes = const <int>[],
    this.subjectBreakdown = const <ChildSubjectMinutes>[],
  });

  final int weeklyStudyMinutes;
  final int streakDays;
  final bool hasData;
  final bool isShared;

  /// Pzt→Paz 7 günlük dakika dağılımı (grafik için; API vermezse boş).
  final List<int> weeklyBreakdownMinutes;

  /// Son 7 günün derslere göre dakikası (sunucu `study.subjectBreakdown`).
  final List<ChildSubjectMinutes> subjectBreakdown;
}

class ChildSubjectMinutes {
  const ChildSubjectMinutes({required this.subject, required this.minutes});

  final String subject;
  final int minutes;
}

class LessonSummary {
  const LessonSummary({
    required this.completedLessonCount,
    required this.plannedLessonCount,
    this.lastLessonCompletedAtUtc,
  });

  final int completedLessonCount;
  final int plannedLessonCount;
  final DateTime? lastLessonCompletedAtUtc;
}

class AssignmentSummary {
  const AssignmentSummary({
    required this.totalCount,
    required this.openCount,
    required this.completedCount,
  });

  final int totalCount;
  final int openCount;
  final int completedCount;
}

class ParentPaymentLine {
  const ParentPaymentLine({
    required this.id,
    required this.description,
    required this.currency,
    required this.expectedAmount,
    required this.collectedAmount,
    required this.status,
    this.dueDate,
    this.declarationStatus,
    this.declaredOn,
  });
  final String id, description, currency, status;
  final int expectedAmount, collectedAmount;

  /// Son ödeme günü (yerel saat); eski sunucu göndermezse `null`.
  final DateTime? dueDate;

  /// Kayıttaki en son veli beyanı: `Declared` (öğretmen onayı bekliyor),
  /// `Confirmed`, `Rejected`; beyan yoksa `null` (Ödemeler ÖM1+ÖM2, 2026-12-02).
  final String? declarationStatus;

  /// En son beyanın verildiği an (yerel saat); beyan yoksa `null`.
  final DateTime? declaredOn;

  int get outstandingAmount =>
      (expectedAmount - collectedAmount).clamp(0, Money.maxMinor);
  bool get isAwaitingApproval => declarationStatus == 'Declared';

  /// Sunucu kayıt başına tek bekleyen beyana izin verir; beklerken yeni beyan yok.
  bool get canDeclare =>
      status != 'Cancelled' && outstandingAmount > 0 && !isAwaitingApproval;
}

class PaymentSummary {
  const PaymentSummary({
    required this.currency,
    required this.expectedTotal,
    required this.collectedTotal,
    required this.outstandingTotal,
    this.lastUpdatedAtUtc,
  });

  final String currency;
  final int expectedTotal;
  final int collectedTotal;
  final int outstandingTotal;
  final DateTime? lastUpdatedAtUtc;
}

abstract interface class ParentRepository {
  Future<ChildLink> claimInvite(String inviteCode);
  Future<List<ChildLink>> listStudentLinks(String studentId);
  Future<ChildLink> approveLink(String linkId);
  Future<ChildLink> rejectLink(String linkId);
  Future<ChildLink> revokeLink(String linkId);
  Future<ParentProfile> getProfile(String userId);

  Future<ParentProfile> ensureProfile({
    required String userId,
    required String fullName,
    String? contactPhone,
    String? contactEmail,
  });

  Future<ParentProfile> updateNotificationPreferences({
    required String parentUserId,
    required ParentNotificationPreferences preferences,
  });

  Future<List<ChildLink>> listChildren(String parentUserId);

  Future<ChildLink> requestChildLink({
    required String parentUserId,
    required String studentId,
    String? relationship,
    String? childDisplayName,
    bool isPrimaryContact,
  });

  Future<ChildDashboard> getChildDashboard({
    required String parentUserId,
    required String studentId,
  });
}
