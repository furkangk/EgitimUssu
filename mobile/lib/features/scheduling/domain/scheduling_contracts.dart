enum LessonCancellationReason {
  teacherCancelled(1),
  studentCancelled(2),
  holiday(3),
  other(4);

  const LessonCancellationReason(this.apiValue);
  final int apiValue;
}

/// P17 T1 / N-01 (K-20): tekrarlı derste iptal/erteleme kapsamı. Değerler backend
/// `OccurrenceScope` enum'uyla aynıdır; tekrarlı derste kapsamsız istek `400
/// scheduling.scope_required` alır.
enum OccurrenceScope {
  single(1),
  thisAndFuture(2),
  all(3);

  const OccurrenceScope(this.apiValue);

  final int apiValue;
}

class LessonSchedule {
  const LessonSchedule({
    required this.id,
    required this.teacherUserId,
    required this.studentId,
    required this.subject,
    required this.lessonFormat,
    required this.startAtUtc,
    required this.endAtUtc,
    required this.timeZone,
    this.status = 'Planned',
    this.recurrenceRule,
    this.reminderOffsetMinutes,
    this.locationLabel,
    this.meetingUrl,
    this.notes,
    this.occurrenceStartAtUtc,
  });

  final String id;
  final String teacherUserId;
  final String studentId;
  final String subject;
  final String lessonFormat;
  final DateTime startAtUtc;
  final DateTime endAtUtc;
  final String timeZone;
  final String status;
  final String? recurrenceRule;
  final int? reminderOffsetMinutes;
  final String? locationLabel;

  /// Online dersler icin toplanti baglantisi (Zoom/Meet vb.).
  final String? meetingUrl;
  final String? notes;

  /// Serinin bu oluşumunun **orijinal** başlangıcı (iCal RECURRENCE-ID). Ertelenmiş
  /// oluşumda [startAtUtc] yeni saattir, bu alan ilk planlanan saattir — tek oluşum
  /// iptal/erteleme istekleri bununla hedeflenir (master §4).
  final DateTime? occurrenceStartAtUtc;

  LessonSchedule withStatus(String value) => LessonSchedule(
    id: id,
    teacherUserId: teacherUserId,
    studentId: studentId,
    subject: subject,
    lessonFormat: lessonFormat,
    startAtUtc: startAtUtc,
    endAtUtc: endAtUtc,
    timeZone: timeZone,
    status: value,
    recurrenceRule: recurrenceRule,
    reminderOffsetMinutes: reminderOffsetMinutes,
    locationLabel: locationLabel,
    meetingUrl: meetingUrl,
    notes: notes,
    occurrenceStartAtUtc: occurrenceStartAtUtc,
  );

  bool get isRecurring => (recurrenceRule ?? '').trim().isNotEmpty;

  /// İstek anahtarı: sunucu orijinali gönderdiyse o, değilse dersin başlangıcı.
  DateTime get occurrenceKeyUtc => occurrenceStartAtUtc ?? startAtUtc;
}

/// Öğrencinin kendi oluşturduğu kişisel program girdisi (öğretmenden bağımsız).
/// Backend: `scheduling.study_schedule_entries`. Tekrar kuralı [LessonSchedule] ile aynı
/// iCal formatını (FREQ/BYDAY/UNTIL) kullanır.
class StudyScheduleEntry {
  const StudyScheduleEntry({
    required this.id,
    required this.studentId,
    required this.subject,
    required this.startAtUtc,
    required this.endAtUtc,
    required this.timeZone,
    this.topic,
    this.recurrenceRule,
    this.reminderOffsetMinutes,
    this.colorHex,
    this.notes,
    this.status = 'Active',
  });

  final String id;
  final String studentId;
  final String subject;
  final String? topic;
  final DateTime startAtUtc;
  final DateTime endAtUtc;
  final String timeZone;
  final String? recurrenceRule;
  final int? reminderOffsetMinutes;
  final String? colorHex;
  final String? notes;
  final String status;
}

/// Öğrenci takviminde gösterilen tek bir somut oluşum. Hem öğretmenin planladığı dersleri
/// hem öğrencinin kendi programını temsil eder ([source] ile ayrışır). Tekrarlar backend'de
/// genişletildiği için her occurrence somut başlangıç/bitiş taşır.
class CalendarOccurrence {
  const CalendarOccurrence({
    required this.entryId,
    required this.source,
    required this.subject,
    required this.startAtUtc,
    required this.endAtUtc,
    required this.isEditable,
    this.topic,
    this.lessonFormat,
    this.locationLabel,
    this.colorHex,
    this.recurrenceRule,
    this.notes,
    this.completed = false,
    this.conflictsWithLesson = false,
    this.occurrenceStartAtUtc,
  });

  /// Kaynak girdinin (ders planı ya da program girdisi) kimliği.
  final String entryId;

  /// 'Teacher' → öğretmenin planladığı ders (salt-okunur); 'Self' → öğrencinin kendi girdisi.
  final String source;
  final String subject;
  final String? topic;
  final DateTime startAtUtc;
  final DateTime endAtUtc;
  final String? lessonFormat;
  final String? locationLabel;
  final String? colorHex;
  final String? recurrenceRule;
  final String? notes;

  /// Yalnızca öğrencinin kendi girdileri düzenlenebilir; öğretmen dersleri salt-okunurdur.
  final bool isEditable;

  /// Ç-06: bu occurrence'ın gününde derse bağlı tamamlanmış bir çalışma seansı var mı (çalışıldı rozeti).
  final bool completed;

  /// M04-2/M08-1: Bu bireysel plan öğesi aynı saatteki bir özel dersle çakışıyor mu?
  /// Yalnız `Self` kaynaklı öğelerde anlamlıdır; öğretmen dersleri için her zaman `false`.
  final bool conflictsWithLesson;
  final DateTime? occurrenceStartAtUtc;
  DateTime get occurrenceKeyUtc => occurrenceStartAtUtc ?? startAtUtc;

  bool get isTeacher => source == 'Teacher';
  bool get isSelf => source == 'Self';
  bool get isRecurring => (recurrenceRule ?? '').isNotEmpty;
}

class TimeOffBlock {
  const TimeOffBlock({
    required this.id,
    required this.title,
    required this.startAtUtc,
    required this.endAtUtc,
    this.type = 'Holiday',
    this.isAllDay = false,
  });
  final String id, title, type;
  final DateTime startAtUtc, endAtUtc;
  final bool isAllDay;
}

class CreatedTimeOff {
  const CreatedTimeOff(this.block, this.conflictingLessons);
  final TimeOffBlock block;
  final List<LessonSchedule> conflictingLessons;
}

enum LessonChangeRequestKind { reschedule(1), cancel(2); const LessonChangeRequestKind(this.apiValue); final int apiValue; }

class LessonChangeRequest {
  const LessonChangeRequest({
    required this.id,
    required this.lessonScheduleId,
    required this.studentId,
    required this.reason,
    required this.status,
    this.kind = LessonChangeRequestKind.reschedule,
    this.proposedStartAtUtc,
    this.proposedEndAtUtc,
    this.occurrenceStartAtUtc,
  });
  final String id, lessonScheduleId, studentId, reason, status;
  final LessonChangeRequestKind kind;
  final DateTime? proposedStartAtUtc, proposedEndAtUtc, occurrenceStartAtUtc;
}

abstract interface class SchedulingRepository {
  Future<List<LessonChangeRequest>> listStudentChangeRequests(String studentId);
  Future<LessonChangeRequest> createChangeRequest({required String studentId,required String lessonScheduleId,required DateTime occurrenceStartAtUtc,required LessonChangeRequestKind kind,required String reason,DateTime? proposedStartAtUtc,DateTime? proposedEndAtUtc});
  Future<LessonSchedule> rescheduleLesson({
    required LessonSchedule lesson,
    required OccurrenceScope scope,
    required DateTime newStartAtUtc,
    required DateTime newEndAtUtc,
    String? note,
    bool allowTimeOffOverride = false,
  });
  Future<List<TimeOffBlock>> listTimeOff(
    String teacherUserId,
    DateTime startAtUtc,
    DateTime endAtUtc,
  );
  Future<CreatedTimeOff> createTimeOff(
    String teacherUserId,
    TimeOffBlock block,
  );
  Future<void> deleteTimeOff(String teacherUserId, String id);
  Future<List<LessonChangeRequest>> listTeacherChangeRequests(
    String teacherUserId, {
    bool onlyPending = true,
  });
  Future<void> acceptChangeRequest(String id, {bool isChargeable = false});
  Future<void> rejectChangeRequest(String id);

  Future<LessonSchedule> createLesson(LessonSchedule lessonSchedule);
  Future<LessonSchedule> updateLesson(LessonSchedule lessonSchedule);
  Future<LessonSchedule> getLesson(String lessonId);

  /// Tekrarlı derste [scope] zorunlu anlamlıdır ([LessonSchedule.occurrenceKeyUtc] ile
  /// gönderilir); tekil derste yok sayılır.
  Future<LessonSchedule> cancelLesson({
    required LessonSchedule lesson,
    required OccurrenceScope scope,
    LessonCancellationReason reason = LessonCancellationReason.teacherCancelled,
    bool isChargeable = true,
    String? cancellationNote,
  });
  Future<List<LessonSchedule>> listTeacherLessons({
    required String teacherUserId,
    DateTime? startAtUtc,
    DateTime? endAtUtc,
  });

  /// Öğrencinin kendi ders planları. Backend sahipliği `IStudentDirectory` ile
  /// doğrular (öğrenci yalnızca kendi StudentId'sini görebilir).
  Future<List<LessonSchedule>> listStudentLessons({
    required String studentId,
    DateTime? startAtUtc,
    DateTime? endAtUtc,
  });

  /// Öğrencinin birleşik takvimi: öğretmen dersleri + kendi programı, tekrarlar backend'de
  /// [startAtUtc, endAtUtc] aralığına genişletilmiş olarak döner. Sahiplik `IStudentDirectory`
  /// ile doğrulanır (IDOR koruması).
  Future<List<CalendarOccurrence>> getStudentCalendar({
    required String studentId,
    required DateTime startAtUtc,
    required DateTime endAtUtc,
  });

  /// Öğrencinin kendi program girdisini oluşturur. Öğretmen dersiyle saat çakışması backend'de
  /// reddedilir (409, `scheduling.teacher_conflict`).
  Future<StudyScheduleEntry> createStudyEntry({
    required String studentId,
    required StudyScheduleEntry entry,
  });

  /// Öğrencinin kendi program girdisini günceller.
  Future<StudyScheduleEntry> updateStudyEntry(StudyScheduleEntry entry);

  /// Öğrencinin kendi program girdisini siler (soft-cancel).
  Future<void> deleteStudyEntry(String entryId);
}
