import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';

/// Haftalık çubuğun günün konumuna göre türü.
enum WeekBarKind { past, today, future }

/// Hafta kartındaki bir gün çubuğu (Pazartesi = 0).
class WeekBar {
  const WeekBar({
    required this.weekdayIndex,
    required this.minutes,
    required this.kind,
    required this.heightFraction,
  });

  final int weekdayIndex;
  final int minutes;
  final WeekBarKind kind;

  /// 0..1: günün dakikası / haftanın (gelecek hariç) en yüksek dakikası.
  final double heightFraction;
}

/// Pazartesi başlangıçlı 7 çubuk üretir. [weekly] yoksa bugünün haftası ve sıfır dakika.
List<WeekBar> buildWeekBars(WeeklySummary? weekly, DateTime today) {
  final DateTime todayDate = DateTime(today.year, today.month, today.day);
  // Sunucu DateOnly'si parser'da UTC'ye çevrilir; gün için yerel takvime döneriz.
  final DateTime start = weekly != null
      ? DateTime(
          weekly.weekStartDate.toLocal().year,
          weekly.weekStartDate.toLocal().month,
          weekly.weekStartDate.toLocal().day,
        )
      : DateTime(
          todayDate.year,
          todayDate.month,
          todayDate.day - (todayDate.weekday - 1),
        );

  final List<DateTime> dates = <DateTime>[
    for (var i = 0; i < 7; i++)
      DateTime(start.year, start.month, start.day + i),
  ];
  final List<int> minutes = <int>[
    for (final DateTime d in dates)
      weekly?.perDay
              .where(
                (DayMinutes m) =>
                    m.date.toLocal().year == d.year &&
                    m.date.toLocal().month == d.month &&
                    m.date.toLocal().day == d.day,
              )
              .fold<int>(0, (int s, DayMinutes m) => s + m.effectiveMinutes) ??
          0,
  ];
  final List<WeekBarKind> kinds = <WeekBarKind>[
    for (final DateTime d in dates)
      d.isAfter(todayDate)
          ? WeekBarKind.future
          : (d == todayDate ? WeekBarKind.today : WeekBarKind.past),
  ];
  var max = 0;
  for (var i = 0; i < 7; i++) {
    if (kinds[i] != WeekBarKind.future && minutes[i] > max) max = minutes[i];
  }
  return <WeekBar>[
    for (var i = 0; i < 7; i++)
      WeekBar(
        weekdayIndex: i,
        minutes: minutes[i],
        kind: kinds[i],
        heightFraction: kinds[i] == WeekBarKind.future || max == 0
            ? 0
            : minutes[i] / max,
      ),
  ];
}
