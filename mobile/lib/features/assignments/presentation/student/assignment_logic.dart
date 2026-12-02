import 'package:egitim_ussu_mobile/features/assignments/domain/assignment_contracts.dart';

/// ÖD2 (2026-11-29): Öğrenci Ödevlerim ekranının saf mantığı. Widget'tan bağımsızdır;
/// sabit bir `now` ile birim test edilir. Metinler burada üretilmez (yerelleştirme UI'da).

/// En büyük teslim dosyası (backend `FileValidation` ile aynı: 10 MB).
const int kMaxSubmissionBytes = 10 * 1024 * 1024;

/// Ödevde topun kimde olduğu.
enum AssignmentPhase { todo, withTeacher, done }

/// Liste grupları (Biten ayrı, katlanır bölümdür).
enum AssignmentGroup { overdue, thisWeek, later, undated, withTeacher }

AssignmentPhase assignmentPhase(String? status) => switch (status) {
  'InProgress' || 'Completed' => AssignmentPhase.withTeacher,
  'Approved' || 'Cancelled' => AssignmentPhase.done,
  _ => AssignmentPhase.todo,
};

bool isRevision(AssignmentItem item) => item.status == 'ReturnedForRevision';

DateTime _day(DateTime d) => DateTime.utc(d.year, d.month, d.day);

/// Son teslim gününün yerel tarihi (saat kısmı atılır); tarihsizse `null`.
DateTime? dueLocalDay(AssignmentItem item) {
  final due = item.dueDateUtc;
  if (due == null) return null;
  final local = due.toLocal();
  return DateTime(local.year, local.month, local.day);
}

/// Bugünden son güne kalan takvim günü (geçmişse negatif); tarihsizse `null`.
/// [now] yerel saattir.
int? daysUntilDue(AssignmentItem item, DateTime now) {
  final due = dueLocalDay(item);
  if (due == null) return null;
  return _day(due).difference(_day(now)).inDays;
}

/// Son teslimin anı: son sürüm → `submittedOnUtc` → `completedOnUtc`.
DateTime? lastSubmittedOnUtc(AssignmentItem item) {
  if (item.submissionVersions.isNotEmpty) {
    return item.submissionVersions.last.submittedOnUtc;
  }
  return item.submittedOnUtc ?? item.completedOnUtc;
}

/// Teslim sürümleri; eski kayıtta sürüm yok ama teslim anı varsa tek sürüm türetilir.
List<AssignmentSubmissionVersion> effectiveVersions(AssignmentItem item) {
  if (item.submissionVersions.isNotEmpty) return item.submissionVersions;
  final at = item.submittedOnUtc ?? item.completedOnUtc;
  if (at == null || assignmentPhase(item.status) == AssignmentPhase.todo) {
    return const <AssignmentSubmissionVersion>[];
  }
  return <AssignmentSubmissionVersion>[
    AssignmentSubmissionVersion(
      number: 1,
      submittedOnUtc: at,
      isLate: item.isLate,
      attachmentUrl: item.status == 'Completed' ? null : item.attachmentUrl,
    ),
  ];
}

bool _lastLate(AssignmentItem item) {
  final versions = effectiveVersions(item);
  return versions.isNotEmpty ? versions.last.isLate : item.isLate;
}

class AssignmentSections {
  const AssignmentSections({required this.groups, required this.done});

  /// Boş olmayan gruplar, sabit sırada.
  final List<MapEntry<AssignmentGroup, List<AssignmentItem>>> groups;

  /// Biten (Onaylandı / İptal), en yeni önce.
  final List<AssignmentItem> done;

  bool get isEmpty => groups.isEmpty && done.isEmpty;
}

/// Ödevleri gruplar. "Bu hafta" bugün ile bu Pazar arasıdır (Pazartesi başlangıçlı hafta).
AssignmentSections groupAssignments(List<AssignmentItem> items, DateTime now) {
  final daysToSunday = DateTime.sunday - now.weekday;
  final buckets = <AssignmentGroup, List<AssignmentItem>>{
    for (final g in AssignmentGroup.values) g: <AssignmentItem>[],
  };
  final done = <AssignmentItem>[];
  for (final item in items) {
    switch (assignmentPhase(item.status)) {
      case AssignmentPhase.withTeacher:
        buckets[AssignmentGroup.withTeacher]!.add(item);
      case AssignmentPhase.done:
        done.add(item);
      case AssignmentPhase.todo:
        final d = daysUntilDue(item, now);
        final group = d == null
            ? AssignmentGroup.undated
            : d < 0
            ? AssignmentGroup.overdue
            : d <= daysToSunday
            ? AssignmentGroup.thisWeek
            : AssignmentGroup.later;
        buckets[group]!.add(item);
    }
  }
  int byDue(AssignmentItem a, AssignmentItem b) {
    final c = a.dueDateUtc!.compareTo(b.dueDateUtc!);
    return c != 0 ? c : a.title.compareTo(b.title);
  }

  int byLatest(AssignmentItem a, AssignmentItem b) {
    final ta = lastSubmittedOnUtc(a) ?? a.createdOnUtc;
    final tb = lastSubmittedOnUtc(b) ?? b.createdOnUtc;
    if (ta == null && tb == null) return 0;
    if (ta == null) return 1;
    if (tb == null) return -1;
    return tb.compareTo(ta);
  }

  for (final g in <AssignmentGroup>[
    AssignmentGroup.overdue,
    AssignmentGroup.thisWeek,
    AssignmentGroup.later,
  ]) {
    buckets[g]!.sort(byDue);
  }
  buckets[AssignmentGroup.undated]!.sort(byLatest);
  buckets[AssignmentGroup.withTeacher]!.sort(byLatest);
  done.sort(byLatest);
  return AssignmentSections(
    groups: <MapEntry<AssignmentGroup, List<AssignmentItem>>>[
      for (final g in AssignmentGroup.values)
        if (buckets[g]!.isNotEmpty) MapEntry(g, buckets[g]!),
    ],
    done: done,
  );
}

/// Tarih karosunun tonu.
enum DueTileTone { overdue, soon, upcoming, neutral, undated }

DueTileTone dueTileTone(AssignmentItem item, DateTime now) {
  final d = daysUntilDue(item, now);
  if (d == null) return DueTileTone.undated;
  if (assignmentPhase(item.status) != AssignmentPhase.todo) {
    return DueTileTone.neutral;
  }
  if (d < 0) return DueTileTone.overdue;
  if (d <= 1) return DueTileTone.soon;
  return DueTileTone.upcoming;
}

/// Satırın sağındaki göreli metin türü.
enum RelativeDueKind {
  none,
  daysPast,
  today,
  tomorrow,
  weekday,
  daysLeft,
  submittedOn,
}

class RelativeDue {
  const RelativeDue(this.kind, {this.days = 0, this.day});

  final RelativeDueKind kind;
  final int days;

  /// `weekday` için son günün yerel tarihi; `submittedOn` için teslim anı (UTC).
  final DateTime? day;
}

RelativeDue relativeDue(AssignmentItem item, DateTime now) {
  final phase = assignmentPhase(item.status);
  if (phase == AssignmentPhase.withTeacher) {
    final at = lastSubmittedOnUtc(item);
    return at == null
        ? const RelativeDue(RelativeDueKind.none)
        : RelativeDue(RelativeDueKind.submittedOn, day: at);
  }
  if (phase == AssignmentPhase.done) {
    return const RelativeDue(RelativeDueKind.none);
  }
  final d = daysUntilDue(item, now);
  if (d == null) return const RelativeDue(RelativeDueKind.none);
  if (d < 0) return RelativeDue(RelativeDueKind.daysPast, days: -d);
  if (d == 0) return const RelativeDue(RelativeDueKind.today);
  if (d == 1) return const RelativeDue(RelativeDueKind.tomorrow);
  if (d <= DateTime.sunday - now.weekday) {
    return RelativeDue(RelativeDueKind.weekday, day: dueLocalDay(item));
  }
  return RelativeDue(RelativeDueKind.daysLeft, days: d);
}

/// Satır/özet hapları.
enum AssignmentChip { revision, noFile, approved, score, late, cancelled }

List<AssignmentChip> assignmentChips(AssignmentItem item) {
  final phase = assignmentPhase(item.status);
  final chips = <AssignmentChip>[];
  if (isRevision(item)) chips.add(AssignmentChip.revision);
  if (item.status == 'Completed') chips.add(AssignmentChip.noFile);
  if (item.status == 'Approved') {
    chips.add(AssignmentChip.approved);
    if (item.score != null) chips.add(AssignmentChip.score);
  }
  if (item.status == 'Cancelled') chips.add(AssignmentChip.cancelled);
  if (phase != AssignmentPhase.todo && _lastLate(item)) {
    chips.add(AssignmentChip.late);
  }
  return chips;
}

/// Detaydaki durum bandının türü.
enum StatusBandKind {
  revision,
  noDue,
  overdue,
  dueToday,
  dueTomorrow,
  dueLater,
  submitted,
  completedNoFile,
  approved,
  cancelled,
}

class StatusBand {
  const StatusBand(this.kind, {this.days = 0, this.dueDay, this.at});

  final StatusBandKind kind;

  /// `overdue`: geçen gün; `dueLater`: kalan gün.
  final int days;

  /// Son günün yerel tarihi (varsa).
  final DateTime? dueDay;

  /// `submitted`/`completedNoFile`: son teslim; `approved`: puanlanma anı (UTC, varsa).
  final DateTime? at;
}

StatusBand statusBand(AssignmentItem item, DateTime now) {
  final dueDay = dueLocalDay(item);
  final d = daysUntilDue(item, now);
  switch (item.status) {
    case 'ReturnedForRevision':
      return StatusBand(StatusBandKind.revision, dueDay: dueDay);
    case 'InProgress':
      return StatusBand(StatusBandKind.submitted, at: lastSubmittedOnUtc(item));
    case 'Completed':
      return StatusBand(
        StatusBandKind.completedNoFile,
        at: lastSubmittedOnUtc(item),
      );
    case 'Approved':
      return StatusBand(StatusBandKind.approved, at: item.gradedOnUtc);
    case 'Cancelled':
      return const StatusBand(StatusBandKind.cancelled);
  }
  if (d == null) return const StatusBand(StatusBandKind.noDue);
  if (d < 0) {
    return StatusBand(StatusBandKind.overdue, days: -d, dueDay: dueDay);
  }
  if (d == 0) return StatusBand(StatusBandKind.dueToday, dueDay: dueDay);
  if (d == 1) return StatusBand(StatusBandKind.dueTomorrow, dueDay: dueDay);
  return StatusBand(StatusBandKind.dueLater, days: d, dueDay: dueDay);
}

/// ÖDD1 adım yolunun bir adımı.
enum AssignmentStepState { done, current, upcoming }

/// "Şimdi" adımının rengi.
enum AssignmentStepTone { primary, urgent, revision, reviewing, approved }

/// ÖDD1 (2026-12-02): Teslim et → Öğretmen bakıyor → Onaylandı.
class AssignmentStepTrack {
  const AssignmentStepTrack({
    required this.states,
    required this.tone,
    required this.firstIsRevision,
  });

  /// Her zaman 3 öğe.
  final List<AssignmentStepState> states;
  final AssignmentStepTone tone;

  /// İlk adım "Düzeltme" olarak adlanır.
  final bool firstIsRevision;
}

/// İptal edilen ödevde yol yoktur (`null`).
AssignmentStepTrack? assignmentSteps(AssignmentItem item, DateTime now) {
  const done = AssignmentStepState.done;
  const current = AssignmentStepState.current;
  const upcoming = AssignmentStepState.upcoming;
  if (item.status == 'Cancelled') return null;
  if (item.status == 'Approved') {
    return const AssignmentStepTrack(
      states: <AssignmentStepState>[done, done, done],
      tone: AssignmentStepTone.approved,
      firstIsRevision: false,
    );
  }
  if (assignmentPhase(item.status) == AssignmentPhase.withTeacher) {
    return const AssignmentStepTrack(
      states: <AssignmentStepState>[done, current, upcoming],
      tone: AssignmentStepTone.reviewing,
      firstIsRevision: false,
    );
  }
  final revision = isRevision(item);
  final d = daysUntilDue(item, now);
  return AssignmentStepTrack(
    states: const <AssignmentStepState>[current, upcoming, upcoming],
    tone: revision
        ? AssignmentStepTone.revision
        : (d != null && d <= 1)
        ? AssignmentStepTone.urgent
        : AssignmentStepTone.primary,
    firstIsRevision: revision,
  );
}

String? _text(String? s) => (s == null || s.trim().isEmpty) ? null : s.trim();

enum TeacherNoteKind { revision, approved }

/// Durum kartındaki öğretmen notu.
class TeacherNote {
  const TeacherNote(this.kind, this.text);

  final TeacherNoteKind kind;
  final String text;
}

/// Düzeltmede ödevin notu (yoksa son sürümün notu); onayda ödevin notu. Diğer
/// durumlarda ve not boşsa `null`.
TeacherNote? teacherNote(AssignmentItem item) {
  if (isRevision(item)) {
    final versions = effectiveVersions(item);
    final text =
        _text(item.teacherFeedback) ??
        (versions.isEmpty ? null : _text(versions.last.teacherFeedback));
    return text == null ? null : TeacherNote(TeacherNoteKind.revision, text);
  }
  if (item.status == 'Approved') {
    final text = _text(item.teacherFeedback);
    return text == null ? null : TeacherNote(TeacherNoteKind.approved, text);
  }
  return null;
}

/// "Teslimlerin" satırındaki "Düzeltme istedi" notu: yalnız son olmayan sürümün
/// geri bildirimi (son sürümün notu durum kartında gösterilir).
String? versionFeedback(List<AssignmentSubmissionVersion> versions, int index) {
  if (index >= versions.length - 1) return null;
  return _text(versions[index].teacherFeedback);
}

/// Detayın durum kartındaki izinli işlemler (backend geçiş tablosuyla aynı).
class AssignmentActions {
  const AssignmentActions({
    required this.canUpload,
    required this.isRevisionUpload,
    required this.canComplete,
    required this.canResend,
    required this.resendAddsFile,
  });

  /// Yapılacak ödev: "Çözüm yükle" / "Yeni çözüm yükle".
  final bool canUpload;
  final bool isRevisionUpload;

  /// Yalnız `Pending`: dosyasız "Bitirdim" (Returned'da backend reddeder).
  final bool canComplete;

  /// Öğretmende: "Yeni dosya gönder" (yeni sürüm).
  final bool canResend;

  /// Dosyasız bitirilmiş ödevde yeni sürüm düğmesi "Dosya ekle" olarak adlanır.
  final bool resendAddsFile;
}

AssignmentActions assignmentActions(AssignmentItem item) {
  final phase = assignmentPhase(item.status);
  return AssignmentActions(
    canUpload: phase == AssignmentPhase.todo,
    isRevisionUpload: isRevision(item),
    canComplete: phase == AssignmentPhase.todo && !isRevision(item),
    canResend: phase == AssignmentPhase.withTeacher,
    resendAddsFile: item.status == 'Completed',
  );
}

/// Yükleme sırasında "geç teslim olarak görünür" uyarısı gösterilsin mi.
bool uploadWillBeLate(AssignmentItem item, DateTime now) {
  final d = daysUntilDue(item, now);
  return d != null &&
      d < 0 &&
      assignmentPhase(item.status) != AssignmentPhase.done;
}

/// "2,4 MB" / "860 KB" (Türkçe ondalık virgül).
String formatFileSize(int bytes) {
  if (bytes >= 1024 * 1024) {
    final mb = bytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1).replaceAll('.', ',')} MB';
  }
  final kb = (bytes / 1024).ceil();
  return '$kb KB';
}
