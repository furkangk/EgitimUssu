import 'package:egitim_ussu_mobile/features/scheduling/domain/scheduling_contracts.dart';

/// Ders kartı/noktası durumu. Öğretmen dersi yalnız [done] alabilir.
enum LessonStatus { none, done, skipped, conflict }

LessonStatus lessonStatusOf(CalendarOccurrence occ, DateTime nowUtc) {
  if (occ.completed) return LessonStatus.done;
  if (occ.conflictsWithLesson) return LessonStatus.conflict;
  if (occ.isSelf && occ.endAtUtc.isBefore(nowUtc)) return LessonStatus.skipped;
  return LessonStatus.none;
}

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Pazartesi başlangıçlı, ayı kapsayan 5 ya da 6 haftalık yerel gün listesi.
List<List<DateTime>> monthGrid(DateTime month) {
  final first = DateTime(month.year, month.month);
  final last = DateTime(month.year, month.month + 1, 0);
  final start = DateTime(
    first.year,
    first.month,
    first.day - (first.weekday - 1),
  );
  final end = DateTime(last.year, last.month, last.day + (7 - last.weekday));
  final weeks = (end.difference(start).inHours / 24 / 7).round();
  return [
    for (var w = 0; w < weeks; w++)
      [
        for (var d = 0; d < 7; d++)
          DateTime(start.year, start.month, start.day + w * 7 + d),
      ],
  ];
}

/// [day]'in bulunduğu hafta satırı; yoksa 0.
int weekIndexOf(List<List<DateTime>> grid, DateTime day) {
  final target = _dateOnly(day);
  for (var i = 0; i < grid.length; i++) {
    if (grid[i].any((d) => d == target)) return i;
  }
  return 0;
}

/// Yerel güne göre, başlangıca göre sıralı.
List<CalendarOccurrence> occurrencesOn(
  List<CalendarOccurrence> all,
  DateTime day,
) {
  final target = _dateOnly(day);
  final list =
      all.where((o) => _dateOnly(o.startAtUtc.toLocal()) == target).toList()
        ..sort((a, b) => a.startAtUtc.compareTo(b.startAtUtc));
  return list;
}

const _dative = <String>[
  "Pazartesi'ye",
  "Salı'ya",
  "Çarşamba'ya",
  "Perşembe'ye",
  "Cuma'ya",
  "Cumartesi'ye",
  "Pazar'a",
];

String weekdayDative(DateTime day) => _dative[day.weekday - 1];

class AgendaDay {
  const AgendaDay({required this.day, required this.items});
  final DateTime day;
  final List<CalendarOccurrence> items;
}

/// [from]'dan [until]'e (dahil) günler; ilk [alwaysShowDays] gün boş olsa da
/// yer alır, sonrası yalnız dersi olan günler.
List<AgendaDay> agendaDays(
  List<CalendarOccurrence> all, {
  required DateTime from,
  required DateTime until,
  int alwaysShowDays = 7,
}) {
  final start = _dateOnly(from);
  final end = _dateOnly(until);
  final result = <AgendaDay>[];
  var i = 0;
  for (
    var d = start;
    !d.isAfter(end);
    d = DateTime(d.year, d.month, d.day + 1), i++
  ) {
    final items = occurrencesOn(all, d);
    if (i < alwaysShowDays || items.isNotEmpty) {
      result.add(AgendaDay(day: d, items: items));
    }
  }
  return result;
}
