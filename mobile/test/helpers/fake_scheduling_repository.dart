import 'package:egitim_ussu_mobile/features/scheduling/domain/scheduling_contracts.dart';

/// Takvim/ders testlerinin ortak sahtesi. Gercek [SchedulingRepository] imzasini birebir
/// uygular; imza degisirse yalniz burasi guncellenir.
///
/// Okuma metotlari yapicidan verilen listeleri doner (varsayilan bos), yazma metotlari
/// cagrilirsa [UnimplementedError] firlatir — testin beklemedigi bir yazma sessizce gecmez.
class FakeSchedulingRepository implements SchedulingRepository {
  @override Future<List<LessonChangeRequest>> listStudentChangeRequests(String studentId) async => [];
  @override Future<LessonChangeRequest> createChangeRequest({required String studentId,required String lessonScheduleId,required DateTime occurrenceStartAtUtc,required LessonChangeRequestKind kind,required String reason,DateTime? proposedStartAtUtc,DateTime? proposedEndAtUtc}) async => throw UnimplementedError();

  @override
  Future<LessonSchedule> rescheduleLesson({
    required LessonSchedule lesson,
    required OccurrenceScope scope,
    required DateTime newStartAtUtc,
    required DateTime newEndAtUtc,
    String? note,
    bool allowTimeOffOverride = false,
  }) async => throw UnimplementedError();
  @override
  Future<List<TimeOffBlock>> listTimeOff(
    String teacherUserId,
    DateTime startAtUtc,
    DateTime endAtUtc,
  ) async => timeOffBlocks;
  @override
  Future<CreatedTimeOff> createTimeOff(
    String teacherUserId,
    TimeOffBlock block,
  ) async => throw UnimplementedError();
  @override
  Future<void> deleteTimeOff(String teacherUserId, String id) async =>
      throw UnimplementedError();
  @override
  Future<List<LessonChangeRequest>> listTeacherChangeRequests(
    String teacherUserId, {
    bool onlyPending = true,
  }) async => [];
  @override
  Future<void> acceptChangeRequest(String id, {bool isChargeable = false}) async =>
      throw UnimplementedError();
  @override
  Future<void> rejectChangeRequest(String id) async =>
      throw UnimplementedError();

  FakeSchedulingRepository({
    this.teacherLessons = const <LessonSchedule>[],
    this.timeOffBlocks = const [],
    this.studentLessons = const <LessonSchedule>[],
    this.studentCalendar = const <CalendarOccurrence>[],
  });

  final List<LessonSchedule> teacherLessons;
  final List<TimeOffBlock> timeOffBlocks;
  final List<LessonSchedule> studentLessons;
  final List<CalendarOccurrence> studentCalendar;

  @override
  Future<LessonSchedule> createLesson(LessonSchedule lessonSchedule) {
    throw UnimplementedError();
  }

  @override
  Future<LessonSchedule> updateLesson(LessonSchedule lessonSchedule) {
    throw UnimplementedError();
  }

  @override
  Future<LessonSchedule> getLesson(String lessonId) {
    throw UnimplementedError();
  }

  @override
  Future<LessonSchedule> cancelLesson({
    required LessonSchedule lesson,
    required OccurrenceScope scope,
    LessonCancellationReason reason = LessonCancellationReason.teacherCancelled,
    bool isChargeable = true,
    String? cancellationNote,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<List<LessonSchedule>> listTeacherLessons({
    required String teacherUserId,
    DateTime? startAtUtc,
    DateTime? endAtUtc,
  }) async {
    return teacherLessons;
  }

  @override
  Future<List<LessonSchedule>> listStudentLessons({
    required String studentId,
    DateTime? startAtUtc,
    DateTime? endAtUtc,
  }) async {
    return studentLessons;
  }

  @override
  Future<List<CalendarOccurrence>> getStudentCalendar({
    required String studentId,
    required DateTime startAtUtc,
    required DateTime endAtUtc,
  }) async {
    return studentCalendar;
  }

  @override
  Future<StudyScheduleEntry> createStudyEntry({
    required String studentId,
    required StudyScheduleEntry entry,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<StudyScheduleEntry> updateStudyEntry(StudyScheduleEntry entry) {
    throw UnimplementedError();
  }

  @override
  Future<void> deleteStudyEntry(String entryId) {
    throw UnimplementedError();
  }
}
