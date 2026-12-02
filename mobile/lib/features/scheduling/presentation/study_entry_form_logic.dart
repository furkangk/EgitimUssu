import '../domain/scheduling_contracts.dart';
import 'scheduling_format.dart';

/// Ders formunun tekrar alanı taslağı. `weekdays`: 1=Pzt … 7=Paz.
class RecurrenceDraft {
  const RecurrenceDraft({
    required this.weekly,
    required this.weekdays,
    this.until,
    this.preservedRule,
  });

  final bool weekly;
  final Set<int> weekdays;
  final DateTime? until;

  /// Formun düzenleyemediği kural (ör. FREQ=MONTHLY); aynen geri gönderilir.
  final String? preservedRule;
}

const _codes = ['MO', 'TU', 'WE', 'TH', 'FR', 'SA', 'SU'];

RecurrenceDraft parseRecurrence(String? rule, {required DateTime anchor}) {
  if (rule == null || rule.trim().isEmpty) {
    return RecurrenceDraft(weekly: false, weekdays: {anchor.weekday});
  }
  final parts = <String, String>{};
  for (final p in rule.split(';')) {
    final i = p.indexOf('=');
    if (i > 0) parts[p.substring(0, i).toUpperCase()] = p.substring(i + 1);
  }
  DateTime? until;
  final u = parts['UNTIL'];
  if (u != null) {
    final m = RegExp(r'^(\d{4})(\d{2})(\d{2})T(\d{2})(\d{2})(\d{2})Z$')
        .firstMatch(u);
    if (m != null) {
      final utc = DateTime.utc(
        int.parse(m[1]!),
        int.parse(m[2]!),
        int.parse(m[3]!),
        int.parse(m[4]!),
        int.parse(m[5]!),
        int.parse(m[6]!),
      ).toLocal();
      until = DateTime(utc.year, utc.month, utc.day);
    }
  }
  // Formun ifade edemediği parçalar varsa kural aynen korunur.
  final interval = int.tryParse(parts['INTERVAL'] ?? '') ?? 1;
  final unsupported = interval != 1 ||
      parts.containsKey('COUNT') ||
      parts.containsKey('BYSETPOS');
  final keep = unsupported ? rule : null;
  switch (parts['FREQ']?.toUpperCase()) {
    case 'DAILY':
      return RecurrenceDraft(
        weekly: true,
        weekdays: {1, 2, 3, 4, 5, 6, 7},
        until: until,
        preservedRule: keep,
      );
    case 'WEEKLY':
      final days = <int>{};
      for (final c in (parts['BYDAY'] ?? '').split(',')) {
        final idx = _codes.indexOf(c.trim().toUpperCase());
        if (idx >= 0) days.add(idx + 1);
      }
      if (days.isEmpty) days.add(anchor.weekday);
      return RecurrenceDraft(
        weekly: true,
        weekdays: days,
        until: until,
        preservedRule: keep,
      );
    default:
      return RecurrenceDraft(
        weekly: true,
        weekdays: {anchor.weekday},
        until: until,
        preservedRule: rule,
      );
  }
}

String? buildRecurrence({
  required bool weekly,
  required Set<int> weekdays,
  required DateTime? until,
}) {
  if (!weekly) return null;
  final days = (weekdays.toList()..sort()).map((d) => _codes[d - 1]).join(',');
  final u = until == null ? '' : ';UNTIL=${_untilStamp(until)}';
  return 'FREQ=WEEKLY;BYDAY=$days$u';
}

String _untilStamp(DateTime date) {
  final utc = DateTime(date.year, date.month, date.day, 23, 59).toUtc();
  final s = utc.toIso8601String().replaceAll('-', '').replaceAll(':', '');
  return '${s.split('.').first}Z';
}

String durationLabel(int minutes) {
  final h = minutes ~/ 60;
  final m = minutes % 60;
  if (h == 0) return '$m dk';
  if (m == 0) return '$h sa';
  return '$h sa $m dk';
}

String? formError({
  required String subject,
  required int startMinutes,
  required int endMinutes,
  required bool weekly,
  required Set<int> weekdays,
  DateTime? startDate,
  DateTime? endDate,
}) {
  if (subject.trim().isEmpty) return 'Ders adını yaz.';
  if (endMinutes <= startMinutes) {
    return 'Bitiş saati başlangıçtan sonra olmalı.';
  }
  if (weekly) {
    if (weekdays.isEmpty) return 'En az bir gün seç.';
    if (endDate == null) return 'Bitiş tarihini seç.';
  }
  if (startDate != null && endDate != null) {
    final s = DateTime(startDate.year, startDate.month, startDate.day);
    final e = DateTime(endDate.year, endDate.month, endDate.day);
    if (e.isBefore(s)) return 'Bitiş tarihi başlangıç tarihinden önce olamaz.';
  }
  return null;
}

/// Önkoşul: haftalıkta `until` dolu olmalıdır; null ise yalnız `date` günü
/// denetlenir.
List<CalendarOccurrence> teacherConflicts(
  List<CalendarOccurrence> teacher, {
  required bool weekly,
  required DateTime date,
  required Set<int> weekdays,
  DateTime? until,
  required int startMinutes,
  required int endMinutes,
}) {
  final from = DateTime(date.year, date.month, date.day);
  final to = until == null
      ? from
      : DateTime(until.year, until.month, until.day);
  return [
    for (final o in teacher)
      if (_hits(o, weekly, from, to, weekdays, startMinutes, endMinutes)) o,
  ];
}

bool _hits(CalendarOccurrence o, bool weekly, DateTime from, DateTime to,
    Set<int> weekdays, int startMinutes, int endMinutes) {
  final s = o.startAtUtc.toLocal();
  final e = o.endAtUtc.toLocal();
  final day = DateTime(s.year, s.month, s.day);
  if (weekly) {
    if (day.isBefore(from) || day.isAfter(to)) return false;
    if (!weekdays.contains(day.weekday)) return false;
  } else if (day != from) {
    return false;
  }
  final os = s.hour * 60 + s.minute;
  final oe = e.hour * 60 + e.minute;
  return os < endMinutes && oe > startMinutes;
}

String conflictText(List<CalendarOccurrence> conflicts) {
  final seen = <String>{};
  for (final o in conflicts) {
    final s = o.startAtUtc.toLocal();
    seen.add('${o.subject} dersinle çakışıyor: '
        '${SchedulingFormat.weekdayLong(s)} '
        '${SchedulingFormat.hm(o.startAtUtc)}–${SchedulingFormat.hm(o.endAtUtc)}');
  }
  if (seen.isEmpty) return '';
  return '${seen.join(', ')}.';
}
