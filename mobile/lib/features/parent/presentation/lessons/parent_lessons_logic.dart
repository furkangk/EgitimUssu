// Veli Dersler sayfası (VD1) saf mantığı: geri sayım, süre, gün ilişkisi.
// Tüm hesaplar yerel saatte yapılır; çağıran UTC'yi `.toLocal()` ile verir.

enum LessonCountdownKind { now, minutes, hours, tomorrow, days }

class LessonCountdown {
  const LessonCountdown(this.kind, [this.value = 0]);

  final LessonCountdownKind kind;
  final int value;
}

/// "Sıradaki ders" hapındaki geri sayım.
/// Başlamış (sunucu listesinde kalan) ders "şimdi" sayılır.
LessonCountdown lessonCountdown({
  required DateTime start,
  required DateTime now,
}) {
  if (!start.isAfter(now)) {
    return const LessonCountdown(LessonCountdownKind.now);
  }
  final diff = start.difference(now);
  switch (dayRelation(start, now)) {
    case DayRelation.today:
      if (diff.inMinutes < 60) {
        final minutes = diff.inMinutes < 1 ? 1 : diff.inMinutes;
        return LessonCountdown(LessonCountdownKind.minutes, minutes);
      }
      return LessonCountdown(LessonCountdownKind.hours, diff.inHours);
    case DayRelation.tomorrow:
      return const LessonCountdown(LessonCountdownKind.tomorrow);
    case DayRelation.other:
      return LessonCountdown(LessonCountdownKind.days, _dayGap(start, now));
  }
}

enum DayRelation { today, tomorrow, other }

DayRelation dayRelation(DateTime when, DateTime now) {
  final gap = _dayGap(when, now);
  if (gap == 0) return DayRelation.today;
  if (gap == 1) return DayRelation.tomorrow;
  return DayRelation.other;
}

int _dayGap(DateTime a, DateTime b) {
  final da = DateTime.utc(a.year, a.month, a.day);
  final db = DateTime.utc(b.year, b.month, b.day);
  return da.difference(db).inDays;
}

/// Ders süresi; bitiş başlangıçtan önceyse 0.
({int hours, int minutes}) lessonDuration(DateTime start, DateTime end) {
  final total = end.isAfter(start) ? end.difference(start).inMinutes : 0;
  return (hours: total ~/ 60, minutes: total % 60);
}

/// Tarih karosunun ders rengi (0–3); aynı ders her yerde aynı renkte.
int subjectTileIndex(String subject) {
  var sum = 0;
  for (final unit in subject.trim().toLowerCase().codeUnits) {
    sum += unit;
  }
  return sum % 4;
}
