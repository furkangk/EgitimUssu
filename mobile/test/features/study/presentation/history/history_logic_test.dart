import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/history/history_logic.dart';
import 'package:flutter_test/flutter_test.dart';

StudySession _s(String id, DateTime startedAtUtc, int minutes) => StudySession(
  id: id,
  studentId: 'st',
  subject: 'Matematik',
  status: 'Completed',
  source: 'Stopwatch',
  effectiveMinutes: minutes,
  breakMinutes: 0,
  startedAtUtc: startedAtUtc,
);

TestResult _t(
  String id,
  DateTime takenOnUtc, {
  String subject = 'Matematik',
  String type = 'Topic',
  String? topic = 'Türev',
}) => TestResult(
  id: id,
  subject: subject,
  topic: topic,
  testType: type,
  totalQuestions: 20,
  correct: 10,
  wrong: 2,
  blank: 8,
  net: 9.5,
  takenOnUtc: takenOnUtc,
);

void main() {
  test('heatLevelFor eşikleri', () {
    expect(heatLevelFor(0), HeatLevel.none);
    expect(heatLevelFor(1), HeatLevel.low);
    expect(heatLevelFor(29), HeatLevel.low);
    expect(heatLevelFor(30), HeatLevel.mid);
    expect(heatLevelFor(59), HeatLevel.mid);
    expect(heatLevelFor(60), HeatLevel.high);
  });

  test('monthCells Kasım 2026: Pazartesi başlar, 1 Kasım Pazar', () {
    final List<DateTime?> cells = monthCells(DateTime(2026, 11));
    expect(cells.length % 7, 0);
    expect(cells.length, 42);
    expect(cells.take(6).every((DateTime? d) => d == null), isTrue);
    expect(cells[6], DateTime(2026, 11, 1));
    final List<DateTime> real = cells.whereType<DateTime>().toList();
    expect(real.length, 30);
    expect(real.last, DateTime(2026, 11, 30));
  });

  test('monthCells Mart 2026 (yaz saati ayı) 31 gün, sıralı ve tekrarsız', () {
    final List<DateTime> real = monthCells(
      DateTime(2026, 3),
    ).whereType<DateTime>().toList();
    expect(real.length, 31);
    for (int i = 0; i < real.length; i++) {
      expect(real[i], DateTime(2026, 3, i + 1));
    }
  });

  test('weekRowOf seçili günün haftasını verir', () {
    final List<DateTime?> row = weekRowOf(
      monthCells(DateTime(2026, 11)),
      DateTime(2026, 11, 26),
    );
    expect(row, <DateTime>[
      for (int d = 23; d <= 29; d++) DateTime(2026, 11, d),
    ]);
  });

  test('minutesByDay ve sessionsOn yerel güne göre gruplar', () {
    final DateTime lateUtc = DateTime.utc(2026, 11, 30, 20, 30);
    final List<StudySession> sessions = <StudySession>[
      _s('a', DateTime.utc(2026, 11, 26, 11), 45),
      _s('b', DateTime.utc(2026, 11, 26, 16), 25),
      _s('c', lateUtc, 30),
    ];
    final Map<DateTime, int> byDay = minutesByDay(sessions);
    final DateTime d26 = dayOf(DateTime.utc(2026, 11, 26, 11));
    expect(byDay[d26], 70);
    expect(byDay[dayOf(lateUtc)], 30);
    expect(
      dayOf(lateUtc),
      DateTime(
        lateUtc.toLocal().year,
        lateUtc.toLocal().month,
        lateUtc.toLocal().day,
      ),
    );

    final List<StudySession> on26 = sessionsOn(sessions, d26);
    expect(on26.map((StudySession s) => s.id), <String>['b', 'a']);
  });

  test('previousComparable aynı ders + tür + konudaki önceki sonuç', () {
    final TestResult t9 = _t('t9', DateTime.utc(2026, 11, 9, 17));
    final TestResult t24 = _t(
      't24',
      DateTime.utc(2026, 11, 24, 18),
      topic: ' Türev ',
    );
    final TestResult t16 = _t(
      't16',
      DateTime.utc(2026, 11, 16, 17),
      type: 'Branch',
      topic: null,
    );
    final TestResult kimya = _t(
      'k',
      DateTime.utc(2026, 11, 20),
      subject: 'Kimya',
    );
    final List<TestResult> all = <TestResult>[t24, kimya, t16, t9];

    expect(previousComparable(all, t24)?.id, 't9');
    expect(previousComparable(all, t9), isNull);
    expect(previousComparable(all, t16), isNull);
    expect(previousComparable(all, kimya), isNull);
  });

  test('monthNeedsFreeNote: 30 günlük pencereden eski ay', () {
    final DateTime now = DateTime(2026, 11, 26, 15, 40);
    expect(monthNeedsFreeNote(DateTime(2026, 10), now), isTrue);
    expect(monthNeedsFreeNote(DateTime(2026, 11), now), isFalse);
    expect(
      monthNeedsFreeNote(DateTime(2026, 11), DateTime(2026, 11, 30)),
      isFalse,
    );
    expect(
      monthNeedsFreeNote(DateTime(2026, 11), DateTime(2026, 12, 2)),
      isTrue,
    );
  });
}
