import 'package:egitim_ussu_mobile/core/money/money.dart';
import 'package:egitim_ussu_mobile/features/parent/data/models/child_assignment_item_mapper.dart';
import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';

/// `/api/parents` JSON yanıtlarını domain entity'lerine çeviren yardımcılar.
class ParentMappers {
  static DateTime? _dateOrNull(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }

  static int _toInt(dynamic value) =>
      value == null ? 0 : (value as num).toInt();

  // Dersler sayfası (VD1): tarihi okunamayan ders atlanır.
  static List<ChildUpcomingLesson> _upcomingLessons(dynamic value) {
    final items = <ChildUpcomingLesson>[];
    for (final v in value as List? ?? const []) {
      final j = v as Map<String, dynamic>;
      final start = _dateOrNull(j['startAtUtc']);
      if (start == null) continue;
      items.add(
        ChildUpcomingLesson(
          id: j['lessonScheduleId'] as String? ?? '',
          subject: j['subject'] as String? ?? '',
          startAtUtc: start,
          endAtUtc: _dateOrNull(j['endAtUtc']) ?? start,
        ),
      );
    }
    return items;
  }

  static ChildLastLesson? _lastLesson(dynamic value) {
    if (value is! Map<String, dynamic>) return null;
    return ChildLastLesson(
      id: value['lessonSessionId'] as String? ?? '',
      topicTitle: value['topicTitle'] as String? ?? '',
      completedOnUtc: _dateOrNull(value['completedOnUtc']),
    );
  }

  static List<ChildTeacherNote> _teacherNotes(dynamic value) {
    final items = <ChildTeacherNote>[];
    for (final v in value as List? ?? const []) {
      final j = v as Map<String, dynamic>;
      final created = _dateOrNull(j['createdOnUtc']);
      final content = (j['content'] as String? ?? '').trim();
      if (created == null || content.isEmpty) continue;
      items.add(
        ChildTeacherNote(
          id: j['id'] as String? ?? '',
          content: content,
          createdOnUtc: created,
        ),
      );
    }
    return items;
  }

  static ParentNotificationPreferences preferences(Map<String, dynamic> json) {
    return ParentNotificationPreferences(
      missedAssignment: json['missedAssignment'] as bool? ?? false,
      weeklyProgressSummary: json['weeklyProgressSummary'] as bool? ?? false,
      lessonReminders: json['lessonReminders'] as bool? ?? false,
      testResults: json['testResults'] as bool? ?? false,
      payments: json['payments'] as bool? ?? false,
      channel: json['channel'] as String? ?? 'Push',
    );
  }

  static ParentProfile profile(Map<String, dynamic> json) {
    final prefs = json['preferences'];
    return ParentProfile(
      id: json['id'] as String,
      userId: json['userId'] as String,
      fullName: json['fullName'] as String? ?? '',
      contactPhone: json['contactPhone'] as String?,
      contactEmail: json['contactEmail'] as String?,
      isActive: json['isActive'] as bool? ?? true,
      preferences: prefs is Map<String, dynamic>
          ? preferences(prefs)
          : ParentNotificationPreferences.fallback,
    );
  }

  static ChildProgressSummary? progress(dynamic json) {
    if (json is! Map<String, dynamic>) return null;
    return ChildProgressSummary(
      completedLessonCount: _toInt(json['completedLessonCount']),
      openAssignmentCount: _toInt(json['openAssignmentCount']),
      weeklyStudyMinutes: _toInt(json['weeklyStudyMinutes']),
      lastLessonCompletedAtUtc: _dateOrNull(json['lastLessonCompletedAtUtc']),
      isStudyShared: json['isStudyShared'] as bool? ?? false,
    );
  }

  static ChildLink childLink(Map<String, dynamic> json) {
    return ChildLink(
      id: json['id'] as String,
      parentUserId: json['parentUserId'] as String,
      studentId: json['studentId'] as String,
      childDisplayName: json['childDisplayName'] as String?,
      relationship: json['relationship'] as String?,
      parentDisplayName: json['parentDisplayName'] as String?,
      status: json['status'] as String? ?? 'Pending',
      isPrimaryContact: json['isPrimaryContact'] as bool? ?? false,
      requestedOnUtc:
          _dateOrNull(json['requestedOnUtc']) ?? DateTime.now().toUtc(),
      linkedOnUtc: _dateOrNull(json['linkedOnUtc']),
      progress: progress(json['progress']),
    );
  }

  static ChildDashboard dashboard(Map<String, dynamic> json) {
    final study = json['study'] as Map<String, dynamic>? ?? const {};
    final lessons = json['lessons'] as Map<String, dynamic>? ?? const {};
    final assignments =
        json['assignments'] as Map<String, dynamic>? ?? const {};
    final payments = json['payments'] as Map<String, dynamic>? ?? const {};
    final tests = json['tests'] as Map<String, dynamic>? ?? const {};
    return ChildDashboard(
      studentId: json['studentId'] as String,
      paymentSummaries: (json['paymentSummaries'] as List? ?? []).map((v) {
        final j = v as Map<String, dynamic>;
        return PaymentSummary(
          currency: j['currency'] as String,
          expectedTotal: Money.fromJson(j['expectedTotal']).minor,
          collectedTotal: Money.fromJson(j['collectedTotal']).minor,
          outstandingTotal: Money.fromJson(j['outstandingTotal']).minor,
        );
      }).toList(),
      paymentLines: (json['paymentLines'] as List? ?? []).map((v) {
        final j = v as Map<String, dynamic>;
        return ParentPaymentLine(
          id: j['id'] as String,
          description: j['description'] as String,
          currency: j['currency'] as String,
          expectedAmount: Money.fromJson(j['expectedAmount']).minor,
          collectedAmount: Money.fromJson(j['collectedAmount']).minor,
          status: j['status'] as String,
          dueDate: _dateOrNull(j['dueDateUtc'])?.toLocal(),
          declarationStatus: j['declarationStatus'] as String?,
          declaredOn: _dateOrNull(j['declaredOnUtc'])?.toLocal(),
        );
      }).toList(),
      childDisplayName: json['childDisplayName'] as String?,
      upcomingLessons: _upcomingLessons(json['upcomingLessons']),
      lastLesson: _lastLesson(json['lastLesson']),
      teacherNotes: _teacherNotes(json['teacherNotes']),
      assignmentItems: childAssignmentItemsFromJson(json['assignmentItems']),
      tests: ChildTests(
        isShared: tests['isShared'] as bool? ?? false,
        items: (tests['items'] as List? ?? []).map((v) {
          final j = v as Map<String, dynamic>;
          return ChildTestItem(
            title: j['title'] as String? ?? '',
            net: (j['net'] as num? ?? 0).toDouble(),
            takenOnUtc: _dateOrNull(j['takenOnUtc']) ?? DateTime.now().toUtc(),
          );
        }).toList(),
      ),
      linkStatus: json['linkStatus'] as String? ?? 'Approved',
      updatedOnUtc: _dateOrNull(json['updatedOnUtc']),
      study: StudySummary(
        weeklyStudyMinutes: _toInt(study['weeklyStudyMinutes']),
        streakDays: _toInt(study['streakDays']),
        hasData: study['hasData'] as bool? ?? false,
        isShared: study['isShared'] as bool? ?? false,
        subjectBreakdown: (study['subjectBreakdown'] as List? ?? []).map((v) {
          final j = v as Map<String, dynamic>;
          return ChildSubjectMinutes(
            subject: j['subject'] as String? ?? '',
            minutes: _toInt(j['minutes']),
          );
        }).toList(),
      ),
      lessons: LessonSummary(
        completedLessonCount: _toInt(lessons['completedLessonCount']),
        plannedLessonCount: _toInt(lessons['plannedLessonCount']),
        lastLessonCompletedAtUtc: _dateOrNull(
          lessons['lastLessonCompletedAtUtc'],
        ),
      ),
      assignments: AssignmentSummary(
        totalCount: _toInt(assignments['totalCount']),
        openCount: _toInt(assignments['openCount']),
        completedCount: _toInt(assignments['completedCount']),
      ),
      payments: PaymentSummary(
        currency: payments['currency'] as String? ?? 'TRY',
        expectedTotal: Money.fromJson(payments['expectedTotal']).minor,
        collectedTotal: Money.fromJson(payments['collectedTotal']).minor,
        outstandingTotal: Money.fromJson(payments['outstandingTotal']).minor,
        lastUpdatedAtUtc: _dateOrNull(payments['lastUpdatedAtUtc']),
      ),
    );
  }
}
