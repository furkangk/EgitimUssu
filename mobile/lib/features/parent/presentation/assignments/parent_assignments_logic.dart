import 'package:egitim_ussu_mobile/features/parent/domain/child_assignment_item.dart';

/// Veli Ödevler VÖ1 (2026-12-03) saf mantığı. Widget'tan bağımsızdır; sabit bir
/// yerel `now` ile birim test edilir. Metinler burada üretilmez (yerelleştirme UI'da).
///
/// Öğrencinin ÖD2 mantığından (`assignment_logic.dart`) farkı: "Bu hafta" bugünden
/// itibaren 0–3 gündür (ÖD2'de Pazar'a kadar), düzeltme ayrı fazdır ve iptal gelmez.

/// Ödevin yapacak tarafında mı (yapacak ya da düzeltme istenmiş)?
bool _isTodo(ChildAssignmentItem item) =>
    item.phase == ChildAssignmentPhase.todo ||
    item.phase == ChildAssignmentPhase.revision;

DateTime _day(DateTime d) => DateTime.utc(d.year, d.month, d.day);

/// Son günün yerel tarihi (saat atılır); tarihsizse `null`.
DateTime? childDueLocalDay(ChildAssignmentItem item) {
  final due = item.dueDateUtc?.toLocal();
  return due == null ? null : DateTime(due.year, due.month, due.day);
}

/// Bugünden son güne kalan yerel takvim günü (geçmişse negatif); tarihsizse `null`.
int? childDaysUntilDue(ChildAssignmentItem item, DateTime now) {
  final due = childDueLocalDay(item);
  if (due == null) return null;
  return _day(due).difference(_day(now)).inDays;
}

/// Onaylı ödevin sıralama anı: puanlanma → son teslim → veriliş (onay anı saklanmaz).
DateTime childApprovedAt(ChildAssignmentItem item) =>
    item.gradedOnUtc ?? item.submittedOnUtc ?? item.createdOnUtc;

/// Liste grupları, ekrandaki sırayla (Onaylananlar ayrı, katlı bölümdür).
enum ParentAssignmentGroup { overdue, thisWeek, later, undated, withTeacher }

class ParentAssignmentSections {
  const ParentAssignmentSections({
    required this.groups,
    required this.approved,
  });

  /// Boş olmayan gruplar, sabit sırada.
  final List<MapEntry<ParentAssignmentGroup, List<ChildAssignmentItem>>> groups;

  /// Onaylananlar, en yeni önce.
  final List<ChildAssignmentItem> approved;

  bool get isEmpty => groups.isEmpty && approved.isEmpty;
}

/// "Bu hafta" sınırı: bugünden itibaren en çok bu kadar gün (dahil).
const int kThisWeekDays = 3;

ParentAssignmentGroup? _groupOf(ChildAssignmentItem item, DateTime now) {
  if (item.phase == ChildAssignmentPhase.approved) return null;
  if (item.phase == ChildAssignmentPhase.withTeacher) {
    return ParentAssignmentGroup.withTeacher;
  }
  final d = childDaysUntilDue(item, now);
  if (d == null) return ParentAssignmentGroup.undated;
  if (d < 0) return ParentAssignmentGroup.overdue;
  if (d <= kThisWeekDays) return ParentAssignmentGroup.thisWeek;
  return ParentAssignmentGroup.later;
}

int _newestFirst(DateTime a, DateTime b) => b.compareTo(a);

ParentAssignmentSections groupChildAssignments(
  List<ChildAssignmentItem> items,
  DateTime now,
) {
  final buckets = <ParentAssignmentGroup, List<ChildAssignmentItem>>{
    for (final g in ParentAssignmentGroup.values) g: <ChildAssignmentItem>[],
  };
  final approved = <ChildAssignmentItem>[];
  for (final item in items) {
    final group = _groupOf(item, now);
    if (group == null) {
      approved.add(item);
    } else {
      buckets[group]!.add(item);
    }
  }
  int tie(ChildAssignmentItem a, ChildAssignmentItem b) {
    final c = a.title.compareTo(b.title);
    return c != 0 ? c : a.id.compareTo(b.id);
  }

  int byDue(ChildAssignmentItem a, ChildAssignmentItem b) {
    final c = a.dueDateUtc!.compareTo(b.dueDateUtc!);
    return c != 0 ? c : tie(a, b);
  }

  for (final g in const <ParentAssignmentGroup>[
    ParentAssignmentGroup.overdue,
    ParentAssignmentGroup.thisWeek,
    ParentAssignmentGroup.later,
  ]) {
    buckets[g]!.sort(byDue);
  }
  buckets[ParentAssignmentGroup.undated]!.sort((a, b) {
    final c = _newestFirst(a.createdOnUtc, b.createdOnUtc);
    return c != 0 ? c : tie(a, b);
  });
  buckets[ParentAssignmentGroup.withTeacher]!.sort((a, b) {
    final c = _newestFirst(
      a.submittedOnUtc ?? a.createdOnUtc,
      b.submittedOnUtc ?? b.createdOnUtc,
    );
    return c != 0 ? c : tie(a, b);
  });
  approved.sort((a, b) {
    final c = _newestFirst(childApprovedAt(a), childApprovedAt(b));
    return c != 0 ? c : tie(a, b);
  });
  return ParentAssignmentSections(
    groups: <MapEntry<ParentAssignmentGroup, List<ChildAssignmentItem>>>[
      for (final g in ParentAssignmentGroup.values)
        if (buckets[g]!.isNotEmpty) MapEntry(g, buckets[g]!),
    ],
    approved: approved,
  );
}

/// Özet çubuğunun sayıları.
class ParentAssignmentCounts {
  const ParentAssignmentCounts({
    required this.overdue,
    required this.todo,
    required this.withTeacher,
    required this.approved,
  });

  /// Son günü geçmiş, hâlâ yapacak (düzeltme dahil).
  final int overdue;

  /// Yapacak (düzeltme dahil), gecikenler hariç.
  final int todo;
  final int withTeacher;
  final int approved;

  int get total => overdue + todo + withTeacher + approved;
}

ParentAssignmentCounts countChildAssignments(
  List<ChildAssignmentItem> items,
  DateTime now,
) {
  var overdue = 0, todo = 0, withTeacher = 0, approved = 0;
  for (final item in items) {
    switch (item.phase) {
      case ChildAssignmentPhase.withTeacher:
        withTeacher++;
      case ChildAssignmentPhase.approved:
        approved++;
      case ChildAssignmentPhase.todo || ChildAssignmentPhase.revision:
        final d = childDaysUntilDue(item, now);
        if (d != null && d < 0) {
          overdue++;
        } else {
          todo++;
        }
    }
  }
  return ParentAssignmentCounts(
    overdue: overdue,
    todo: todo,
    withTeacher: withTeacher,
    approved: approved,
  );
}

/// Tarih karosunun tonu.
enum ChildDueTone { overdue, soon, upcoming, neutral, undated }

ChildDueTone childDueTone(ChildAssignmentItem item, DateTime now) {
  final d = childDaysUntilDue(item, now);
  if (d == null) return ChildDueTone.undated;
  if (!_isTodo(item)) return ChildDueTone.neutral;
  if (d < 0) return ChildDueTone.overdue;
  if (d <= 1) return ChildDueTone.soon;
  return ChildDueTone.upcoming;
}

/// Satırın sağındaki göreli metnin türü.
enum ChildRelativeKind {
  none,
  daysPast,
  today,
  tomorrow,
  weekday,
  daysLeft,
  submittedOn,
}

class ChildRowRelative {
  const ChildRowRelative(this.kind, {this.days = 0, this.day});

  final ChildRelativeKind kind;
  final int days;

  /// `weekday`: son günün yerel tarihi; `submittedOn`: teslim anı (UTC).
  final DateTime? day;
}

ChildRowRelative childRowRelative(ChildAssignmentItem item, DateTime now) {
  if (item.phase == ChildAssignmentPhase.withTeacher) {
    final at = item.submittedOnUtc;
    return at == null
        ? const ChildRowRelative(ChildRelativeKind.none)
        : ChildRowRelative(ChildRelativeKind.submittedOn, day: at);
  }
  if (!_isTodo(item)) return const ChildRowRelative(ChildRelativeKind.none);
  final d = childDaysUntilDue(item, now);
  if (d == null) return const ChildRowRelative(ChildRelativeKind.none);
  if (d < 0) return ChildRowRelative(ChildRelativeKind.daysPast, days: -d);
  if (d == 0) return const ChildRowRelative(ChildRelativeKind.today);
  if (d == 1) return const ChildRowRelative(ChildRelativeKind.tomorrow);
  if (d <= kThisWeekDays) {
    return ChildRowRelative(
      ChildRelativeKind.weekday,
      day: childDueLocalDay(item),
    );
  }
  return ChildRowRelative(ChildRelativeKind.daysLeft, days: d);
}

/// Açılan satırdaki durum bandının türü.
enum ChildBandKind {
  revision,
  noDue,
  overdue,
  dueToday,
  dueTomorrow,
  dueLater,
  submitted,
  completedNoFile,
  approved,
}

class ChildStatusBand {
  const ChildStatusBand(this.kind, {this.days = 0, this.dueDay, this.at});

  final ChildBandKind kind;

  /// `overdue`: geçen gün; `dueLater`/`revision`: kalan gün (geçmişse negatif).
  final int days;

  /// Son günün yerel tarihi (varsa).
  final DateTime? dueDay;

  /// `submitted`/`completedNoFile`: son teslim; `approved`: puanlanma anı (varsa).
  final DateTime? at;
}

ChildStatusBand childStatusBand(ChildAssignmentItem item, DateTime now) {
  final dueDay = childDueLocalDay(item);
  final d = childDaysUntilDue(item, now);
  switch (item.status) {
    case 'ReturnedForRevision':
      return ChildStatusBand(
        ChildBandKind.revision,
        days: d ?? 0,
        dueDay: dueDay,
      );
    case 'InProgress':
      return ChildStatusBand(ChildBandKind.submitted, at: item.submittedOnUtc);
    case 'Completed':
      return ChildStatusBand(
        ChildBandKind.completedNoFile,
        at: item.submittedOnUtc,
      );
    case 'Approved':
      return ChildStatusBand(ChildBandKind.approved, at: item.gradedOnUtc);
  }
  if (d == null) return const ChildStatusBand(ChildBandKind.noDue);
  if (d < 0) {
    return ChildStatusBand(ChildBandKind.overdue, days: -d, dueDay: dueDay);
  }
  if (d == 0) return ChildStatusBand(ChildBandKind.dueToday, dueDay: dueDay);
  if (d == 1) {
    return ChildStatusBand(ChildBandKind.dueTomorrow, dueDay: dueDay);
  }
  return ChildStatusBand(ChildBandKind.dueLater, days: d, dueDay: dueDay);
}

/// Satır hapları.
enum ChildAssignmentChip { revision, noFile, approved, score, late }

List<ChildAssignmentChip> childAssignmentChips(ChildAssignmentItem item) {
  final chips = <ChildAssignmentChip>[];
  if (item.phase == ChildAssignmentPhase.revision) {
    chips.add(ChildAssignmentChip.revision);
  }
  if (item.status == 'Completed') chips.add(ChildAssignmentChip.noFile);
  if (item.phase == ChildAssignmentPhase.approved) {
    chips.add(ChildAssignmentChip.approved);
    if (item.score != null) chips.add(ChildAssignmentChip.score);
  }
  if (!_isTodo(item) && item.isLate) chips.add(ChildAssignmentChip.late);
  return chips;
}

/// Ekranda kullanılan ilk ad ("Elif Yılmaz" → "Elif"); boşsa `null`.
String? childFirstName(String? displayName) {
  final trimmed = displayName?.trim() ?? '';
  if (trimmed.isEmpty) return null;
  return trimmed.split(RegExp(r'\s+')).first;
}

const String _backUnrounded = 'aı';
const String _frontUnrounded = 'ei';
const String _backRounded = 'ou';
const String _frontRounded = 'öü';

/// Türkçe ilgi (iyelik) eki, kesme işareti olmadan: "Elif" → "in",
/// "Can" → "ın", "Ali" → "nin", "Duru" → "nun". Son ünlüye göre büyük ünlü
/// uyumu; ad ünlüyle bitiyorsa kaynaştırma "n". Ünlüsüz adda "in".
String turkishGenitiveSuffix(String name) {
  final lower = name
      .trim()
      .replaceAll('I', 'ı')
      .replaceAll('İ', 'i')
      .toLowerCase();
  String? lastVowel;
  for (final ch in lower.split('').reversed) {
    if ('$_backUnrounded$_frontUnrounded$_backRounded$_frontRounded'.contains(
      ch,
    )) {
      lastVowel = ch;
      break;
    }
  }
  if (lastVowel == null) return 'in';
  final vowel = _backUnrounded.contains(lastVowel)
      ? 'ı'
      : _frontUnrounded.contains(lastVowel)
      ? 'i'
      : _backRounded.contains(lastVowel)
      ? 'u'
      : 'ü';
  final glide = lower.endsWith(lastVowel) ? 'n' : '';
  return '$glide${vowel}n';
}

/// Yerele uygun büyük harf: Türkçede "i" → "İ" ("Nis" → "NİS").
String localeUpper(String s, String locale) => locale.startsWith('tr')
    ? s.replaceAll('i', 'İ').replaceAll('ı', 'I').toUpperCase()
    : s.toUpperCase();
