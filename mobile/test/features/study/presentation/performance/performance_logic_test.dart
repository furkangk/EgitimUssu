import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/performance/performance_logic.dart';
import 'package:flutter_test/flutter_test.dart';

/// "Şimdi": 26 Kasım 2026 Perşembe 15:00 (yerel). Zamanlar yerel kurulup
/// UTC'ye çevrilerek verilir; böylece testler saat diliminden bağımsızdır.
final DateTime now = DateTime(2026, 11, 26, 15);

int _id = 0;

StudySession session(
  String subject,
  DateTime startLocal,
  int minutes, {
  String? topic,
  String status = 'Completed',
  DateTime? endLocal,
}) => StudySession(
  id: 's${_id++}',
  studentId: 'student',
  subject: subject,
  topic: topic,
  status: status,
  source: 'Stopwatch',
  effectiveMinutes: minutes,
  breakMinutes: 0,
  startedAtUtc: startLocal.toUtc(),
  endedAtUtc: endLocal?.toUtc(),
);

TestResult result(
  String subject,
  String type,
  DateTime takenLocal,
  double net, {
  int total = 40,
  int correct = 0,
  int wrong = 0,
  int blank = 0,
  String? topic,
}) => TestResult(
  id: 't${_id++}',
  subject: subject,
  testType: type,
  totalQuestions: total,
  correct: correct,
  wrong: wrong,
  blank: blank,
  net: net,
  takenOnUtc: takenLocal.toUtc(),
  topic: topic,
);

PerfData build({
  List<StudySession> sessions = const <StudySession>[],
  List<TestResult> tests = const <TestResult>[],
  PerfPeriod period = PerfPeriod.month,
}) => buildPerformance(
  sessions: sessions,
  tests: tests,
  period: period,
  now: now,
);

void main() {
  group('perfPeriodStart', () {
    test('hafta Pazartesi 00:00, ay ayın 1\'i 00:00', () {
      expect(perfPeriodStart(PerfPeriod.week, now), DateTime(2026, 11, 23));
      expect(perfPeriodStart(PerfPeriod.month, now), DateTime(2026, 11, 1));
    });

    test('Pazartesi günü haftanın başı aynı gündür', () {
      expect(
        perfPeriodStart(PerfPeriod.week, DateTime(2026, 11, 23, 9, 30)),
        DateTime(2026, 11, 23),
      );
    });
  });

  group('özet', () {
    final sessions = <StudySession>[
      session('Türkçe', DateTime(2026, 11, 23, 18), 30),
      session('Fizik', DateTime(2026, 11, 24, 20), 30),
      session('Kimya', DateTime(2026, 11, 24, 21), 25),
      session('Matematik', DateTime(2026, 11, 22, 19), 80),
      session('Matematik', DateTime(2026, 11, 25, 19), 99, status: 'Discarded'),
    ];

    test('yalnız dönemdeki tamamlanmış seansları sayar', () {
      final week = build(sessions: sessions, period: PerfPeriod.week).summary;
      expect(week.minutes, 85);
      expect(week.days, 2);
      expect(week.sessionCount, 3);

      final month = build(sessions: sessions).summary;
      expect(month.minutes, 165);
      expect(month.days, 3);
      expect(month.sessionCount, 4);
    });

    test('gece yarısını geçen seans bittiği güne yazılır', () {
      final data = build(
        sessions: <StudySession>[
          session(
            'Matematik',
            DateTime(2026, 11, 22, 23, 40),
            40,
            endLocal: DateTime(2026, 11, 23, 0, 20),
          ),
        ],
        period: PerfPeriod.week,
      );
      expect(data.summary.minutes, 40);
      expect(data.summary.days, 1);
    });

    test('net oranı test oranlarının ortalamasıdır', () {
      final summary = build(
        tests: <TestResult>[
          result(
            'Matematik',
            'Branch',
            DateTime(2026, 11, 25, 17),
            26,
            correct: 28,
            wrong: 8,
            blank: 4,
          ),
          result(
            'Matematik',
            'Topic',
            DateTime(2026, 11, 24, 21),
            14,
            total: 20,
            correct: 15,
            wrong: 4,
            blank: 1,
            topic: 'Türev',
          ),
        ],
        period: PerfPeriod.week,
      ).summary;
      // (26/40 + 14/20) / 2 = 0,675 → %68
      expect(summary.netRatioPercent, 68);
      expect(summary.questions, 60);
      expect(summary.correct, 43);
      expect(summary.wrong, 12);
      expect(summary.blank, 5);
    });

    test('dönem dışındaki test özete girmez', () {
      final summary = build(
        tests: <TestResult>[
          result('Matematik', 'Branch', DateTime(2026, 11, 2, 19), 21),
        ],
        period: PerfPeriod.week,
      ).summary;
      expect(summary.questions, 0);
      expect(summary.netRatioPercent, isNull);
    });

    test('soru sayısı 0 olan test orana girmez, negatif net 0\'a kırpılır', () {
      final summary = build(
        tests: <TestResult>[
          result('Fizik', 'Topic', DateTime(2026, 11, 20, 10), 5, total: 0),
          result('Fizik', 'Topic', DateTime(2026, 11, 21, 10), -3, total: 20),
        ],
      ).summary;
      expect(summary.netRatioPercent, 0);
      expect(summary.questions, 20);
    });

    test('net soru sayısını aşarsa oran 100\'ü geçmez', () {
      final summary = build(
        tests: <TestResult>[
          result('Fizik', 'Topic', DateTime(2026, 11, 21, 10), 30, total: 20),
        ],
      ).summary;
      expect(summary.netRatioPercent, 100);
    });
  });

  group('dersler ve seriler', () {
    final tests = <TestResult>[
      result('Matematik', 'Branch', DateTime(2026, 11, 16, 20), 22.5),
      result('Matematik', 'Branch', DateTime(2026, 11, 25, 17), 26),
      result('Matematik', 'Branch', DateTime(2026, 11, 2, 19), 21),
      result(
        'Matematik',
        'Topic',
        DateTime(2026, 11, 9, 20),
        11.75,
        total: 20,
        topic: 'Türev',
      ),
      result(
        'Matematik',
        'Topic',
        DateTime(2026, 11, 24, 21),
        14,
        total: 20,
        topic: 'Türev',
      ),
      result(
        'Kimya',
        'Topic',
        DateTime(2026, 11, 21, 17),
        9.25,
        total: 15,
        topic: 'Mol kavramı',
      ),
    ];
    final sessions = <StudySession>[
      session('Matematik', DateTime(2026, 11, 25, 19), 45, topic: 'Türev'),
      session('Matematik', DateTime(2026, 11, 25, 20), 25, topic: 'İntegral'),
      session('Matematik', DateTime(2026, 11, 26, 14), 45, topic: 'Türev'),
      session('Matematik', DateTime(2026, 11, 3, 17), 65),
      session('Edebiyat', DateTime(2026, 11, 1, 10), 40, topic: 'Şiir bilgisi'),
      session('Fizik', DateTime(2026, 11, 24, 20), 30, topic: ' Newton '),
    ];

    test('seriler ders + tür + konuya göre ayrılır, eski→yeni sıralanır', () {
      final math = build(
        tests: tests,
      ).subjects.firstWhere((PerfSubject s) => s.name == 'Matematik');
      expect(math.series, hasLength(2));
      expect(math.series.first.testType, 'Branch');
      expect(math.series.first.topic, isNull);
      expect(math.series.first.points.map((TestResult t) => t.net), <double>[
        21,
        22.5,
        26,
      ]);
      expect(math.series.last.topic, 'Türev');
      expect(math.series.last.maxQuestions, 20);
    });

    test('son test ve aynı serideki öncekine göre fark', () {
      final subjects = build(tests: tests).subjects;
      final math = subjects.firstWhere(
        (PerfSubject s) => s.name == 'Matematik',
      );
      final chem = subjects.firstWhere((PerfSubject s) => s.name == 'Kimya');
      expect(math.lastTest!.net, 26);
      expect(math.lastDiff, 3.5);
      expect(chem.lastTest!.net, 9.25);
      expect(chem.lastDiff, isNull);
    });

    test('seri dönemden bağımsızdır', () {
      final math = build(
        tests: tests,
        sessions: sessions,
        period: PerfPeriod.week,
      ).subjects.firstWhere((PerfSubject s) => s.name == 'Matematik');
      expect(math.series.first.points, hasLength(3));
    });

    test('grafik son 6 sonucu alır', () {
      final many = <TestResult>[
        for (int day = 1; day <= 8; day++)
          result(
            'Fizik',
            'Branch',
            DateTime(2026, 11, day, 10),
            day.toDouble(),
          ),
      ];
      final series = build(tests: many).subjects.single.series.single;
      expect(series.points, hasLength(8));
      expect(series.chartPoints, hasLength(6));
      expect(series.chartPoints.first.net, 3);
      expect(series.chartPoints.last.net, 8);
    });

    test(
      'süreye göre sıralanır; testi olan süresiz ders kalır, gerisi idle',
      () {
        final week = build(
          tests: tests,
          sessions: sessions,
          period: PerfPeriod.week,
        );
        expect(week.subjects.map((PerfSubject s) => s.name), <String>[
          'Matematik',
          'Fizik',
          'Kimya',
        ]);
        expect(week.subjects.first.minutes, 115);
        expect(week.subjects.first.sessionCount, 3);
        expect(week.subjects.last.minutes, 0);
        expect(week.idleSubjects, <String>['Edebiyat']);
      },
    );

    test('ay seçiliyken o ay çalışılan her ders listededir', () {
      final month = build(tests: tests, sessions: sessions);
      expect(month.subjects.map((PerfSubject s) => s.name), <String>[
        'Matematik',
        'Edebiyat',
        'Fizik',
        'Kimya',
      ]);
      expect(month.idleSubjects, isEmpty);
    });

    test('konular süreye göre sıralanır, konusuz seans boş adla toplanır', () {
      final month = build(sessions: sessions);
      final math = month.subjects.first;
      expect(
        math.topics.map((PerfTopic t) => '${t.name}:${t.minutes}'),
        <String>['Türev:90', ':65', 'İntegral:25'],
      );
      final physics = month.subjects.firstWhere(
        (PerfSubject s) => s.name == 'Fizik',
      );
      expect(physics.topics.single.name, 'Newton');
    });

    test('isEmpty yalnız hiç seans ve test yokken doğrudur', () {
      expect(build().isEmpty, isTrue);
      expect(build(tests: tests).isEmpty, isFalse);
      expect(
        build(
          sessions: <StudySession>[
            session('Matematik', DateTime(2026, 10, 2, 10), 30),
          ],
          period: PerfPeriod.week,
        ).isEmpty,
        isFalse,
      );
    });
  });

  group('perfTargetFor', () {
    PerfSeries branch({String subject = 'Matematik', int total = 40}) => build(
      tests: <TestResult>[
        result(subject, 'Branch', DateTime(2026, 11, 2, 19), 21, total: total),
      ],
    ).subjects.single.series.single;

    test('dersi boş hedef, soru sayısını aşmıyorsa çizilir', () {
      expect(
        perfTargetFor(
          branch(),
          const StudyGoal(dailyGoalMinutes: 60, targetNet: 30),
        ),
        30,
      );
    });

    test('hedef soru sayısından büyükse çizilmez', () {
      expect(
        perfTargetFor(
          branch(),
          const StudyGoal(dailyGoalMinutes: 60, targetNet: 70),
        ),
        isNull,
      );
    });

    test('başka dersin hedefi çizilmez, aynı dersinki çizilir', () {
      const physics = StudyGoal(
        dailyGoalMinutes: 60,
        targetNet: 30,
        subject: 'Fizik',
      );
      expect(perfTargetFor(branch(), physics), isNull);
      expect(perfTargetFor(branch(subject: 'Fizik'), physics), 30);
    });

    test('konu testinde ve hedef yokken çizilmez', () {
      final topic = build(
        tests: <TestResult>[
          result(
            'Matematik',
            'Topic',
            DateTime(2026, 11, 9, 20),
            11.75,
            topic: 'Türev',
          ),
        ],
      ).subjects.single.series.single;
      const goal = StudyGoal(dailyGoalMinutes: 60, targetNet: 30);
      expect(perfTargetFor(topic, goal), isNull);
      expect(perfTargetFor(branch(), null), isNull);
      expect(
        perfTargetFor(branch(), const StudyGoal(dailyGoalMinutes: 60)),
        isNull,
      );
    });
  });

  test('perfAbbreviation ilk iki harfi verir', () {
    expect(perfAbbreviation('Matematik'), 'Ma');
    expect(perfAbbreviation('türkçe'), 'Tü');
    expect(perfAbbreviation('F'), 'F');
    expect(perfAbbreviation('  '), '?');
  });
}
