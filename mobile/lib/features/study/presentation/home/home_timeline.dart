import 'package:egitim_ussu_mobile/features/assignments/domain/assignment_contracts.dart';
import 'package:egitim_ussu_mobile/features/scheduling/domain/scheduling_contracts.dart';

enum HomeTimelineKind { lesson, assignment }

enum HomeDayLabel { today, tomorrow, date, none }

/// Çalışma sekmesi zaman çizelgesinin bir satırı.
///
/// [subtitle] yerelleştirilmemiş ham ayrıntıdır (ders için konum etiketi,
/// ödev için boş); görünüm katmanı l10n ile alt satırı kurar.
class HomeTimelineEntry {
  const HomeTimelineEntry({
    required this.at,
    required this.kind,
    required this.title,
    required this.subtitle,
    required this.dayLabel,
    required this.route,
    this.lessonFormat,
  });

  /// Yerel saat; ödev teslimi yoksa `null`.
  final DateTime? at;
  final HomeTimelineKind kind;
  final String title;
  final String subtitle;
  final HomeDayLabel dayLabel;
  final String route;

  /// Ham ders biçimi ('Online' vb.); ödevde `null`.
  final String? lessonFormat;
}

HomeDayLabel _dayLabel(DateTime? at, DateTime now) {
  if (at == null) return HomeDayLabel.none;
  final DateTime d = DateTime(at.year, at.month, at.day);
  final DateTime t = DateTime(now.year, now.month, now.day);
  if (d == t) return HomeDayLabel.today;
  if (d == DateTime(t.year, t.month, t.day + 1)) return HomeDayLabel.tomorrow;
  return HomeDayLabel.date;
}

/// Yaklaşan dersleri (en yakın 2) ve ödevleri (en fazla 3) zamana göre birleştirir.
List<HomeTimelineEntry> buildHomeTimeline({
  required List<LessonSchedule> lessons,
  required List<AssignmentItem> assignments,
  required DateTime now,
  String studentId = '',
}) {
  final DateTime nowUtc = now.toUtc();
  final List<LessonSchedule> upcomingLessons =
      lessons
          .where(
            (LessonSchedule l) =>
                l.status != 'Cancelled' && l.startAtUtc.isAfter(nowUtc),
          )
          .toList()
        ..sort(
          (LessonSchedule a, LessonSchedule b) =>
              a.startAtUtc.compareTo(b.startAtUtc),
        );
  final List<AssignmentItem> upcomingAssignments =
      assignments
          .where(
            (AssignmentItem a) =>
                a.status != 'Completed' &&
                a.status != 'Cancelled' &&
                (a.dueDateUtc == null || a.dueDateUtc!.isAfter(nowUtc)),
          )
          .toList()
        ..sort((AssignmentItem a, AssignmentItem b) {
          final DateTime? ad = a.dueDateUtc;
          final DateTime? bd = b.dueDateUtc;
          if (ad == null && bd == null) return 0;
          if (ad == null) return 1;
          if (bd == null) return -1;
          return ad.compareTo(bd);
        });

  final List<HomeTimelineEntry> entries = <HomeTimelineEntry>[
    for (final LessonSchedule l in upcomingLessons.take(2))
      HomeTimelineEntry(
        at: l.startAtUtc.toLocal(),
        kind: HomeTimelineKind.lesson,
        title: l.subject,
        subtitle: l.locationLabel ?? '',
        lessonFormat: l.lessonFormat,
        dayLabel: _dayLabel(l.startAtUtc.toLocal(), now),
        route: '/student/lessons',
      ),
    for (final AssignmentItem a in upcomingAssignments.take(3))
      HomeTimelineEntry(
        at: a.dueDateUtc?.toLocal(),
        kind: HomeTimelineKind.assignment,
        title: a.title,
        subtitle: '',
        dayLabel: _dayLabel(a.dueDateUtc?.toLocal(), now),
        // ÖD2: satır doğrudan o ödevin tam sayfa detayını açar.
        route: a.id == null
            ? '/student/assignments?studentId=$studentId'
            : '/student/assignments/${a.id}',
      ),
  ];
  entries.sort((HomeTimelineEntry a, HomeTimelineEntry b) {
    if (a.at == null && b.at == null) return 0;
    if (a.at == null) return 1;
    if (b.at == null) return -1;
    return a.at!.compareTo(b.at!);
  });
  return entries;
}
