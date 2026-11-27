import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/home/week_bars.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // 2026-11-09 Pazartesi; bugün Çarşamba (11 Kas).
  final DateTime monday = DateTime(2026, 11, 9);
  final DateTime wednesday = DateTime(2026, 11, 11, 14);

  WeeklySummary summary(Map<int, int> perDay) => WeeklySummary(
    weekStartDate: monday,
    totalEffectiveMinutes: 0,
    totalBreakMinutes: 0,
    sessionCount: 0,
    perSubject: const <SubjectMinutes>[],
    perDay: <DayMinutes>[
      for (final e in perDay.entries)
        DayMinutes(
          date: monday.add(Duration(days: e.key)),
          effectiveMinutes: e.value,
          sessionCount: 1,
        ),
    ],
  );

  test('geçmiş/bugün/gelecek ve oranlar', () {
    final bars = buildWeekBars(
      summary(<int, int>{0: 30, 1: 60, 2: 45, 3: 90}),
      wednesday,
    );
    expect(bars, hasLength(7));
    expect(bars[0].kind, WeekBarKind.past);
    expect(bars[0].heightFraction, closeTo(0.5, 1e-9));
    expect(bars[1].kind, WeekBarKind.past);
    expect(bars[1].heightFraction, closeTo(1.0, 1e-9));
    expect(bars[2].kind, WeekBarKind.today);
    expect(bars[2].heightFraction, closeTo(0.75, 1e-9));
    expect(bars[3].kind, WeekBarKind.future);
    expect(bars[4].kind, WeekBarKind.future);
    expect(bars[5].kind, WeekBarKind.future);
    expect(bars[6].kind, WeekBarKind.future);
    expect(bars.map((b) => b.weekdayIndex), <int>[0, 1, 2, 3, 4, 5, 6]);
  });

  test('özet yoksa 7 sıfır çubuk, bugün işaretli', () {
    final bars = buildWeekBars(null, wednesday);
    expect(bars, hasLength(7));
    expect(bars.every((b) => b.minutes == 0 && b.heightFraction == 0), isTrue);
    expect(bars[2].kind, WeekBarKind.today);
  });

  test('UTC olarak ayrışmış DateOnly (yerel gece yarısı) doğru güne düşer', () {
    final WeeklySummary w = WeeklySummary(
      weekStartDate: DateTime(2026, 11, 9).toUtc(),
      totalEffectiveMinutes: 0,
      totalBreakMinutes: 0,
      sessionCount: 0,
      perSubject: const <SubjectMinutes>[],
      perDay: <DayMinutes>[
        DayMinutes(
          date: DateTime(2026, 11, 9).toUtc(),
          effectiveMinutes: 30,
          sessionCount: 1,
        ),
        DayMinutes(
          date: DateTime(2026, 11, 11).toUtc(),
          effectiveMinutes: 60,
          sessionCount: 1,
        ),
      ],
    );
    final bars = buildWeekBars(w, wednesday);
    expect(bars[0].minutes, 30);
    expect(bars[1].minutes, 0);
    expect(bars[2].minutes, 60);
    expect(bars[2].kind, WeekBarKind.today);
    expect(bars[0].kind, WeekBarKind.past);
    expect(bars[3].kind, WeekBarKind.future);
  });

  test('bugün Pazar: indeks 6 bugün, öncekiler geçmiş', () {
    final bars = buildWeekBars(
      summary(<int, int>{}),
      DateTime(2026, 11, 15, 9),
    );
    expect(bars[6].kind, WeekBarKind.today);
    expect(bars.take(6).every((b) => b.kind == WeekBarKind.past), isTrue);
  });

  test('bugün Pazartesi: indeks 0 bugün, geri kalan gelecek', () {
    final bars = buildWeekBars(summary(<int, int>{}), DateTime(2026, 11, 9, 9));
    expect(bars[0].kind, WeekBarKind.today);
    expect(bars.skip(1).every((b) => b.kind == WeekBarKind.future), isTrue);
  });
}
