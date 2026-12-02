import 'package:egitim_ussu_mobile/features/reporting/domain/reporting_contracts.dart';
import 'package:egitim_ussu_mobile/features/reporting/presentation/analysis/analysis_logic.dart';
import 'package:flutter_test/flutter_test.dart';

StudentStudyWeek _week(
  DateTime start,
  int minutes, {
  int sessions = 1,
  int tests = 0,
}) => StudentStudyWeek(
  year: start.year,
  weekOfYear: 1,
  weekStart: start,
  studyMinutes: minutes,
  sessionCount: sessions,
  testCount: tests,
);

StudentPerformanceMonth _perf(
  String subject,
  int month,
  double net,
  int tests, {
  int year = 2026,
}) => StudentPerformanceMonth(
  subject: subject,
  year: year,
  month: month,
  masteryScore: 50,
  averageNet: net,
  testCount: tests,
  delta: 99,
);

void main() {
  final DateTime now = DateTime(2026, 11, 26, 15);

  group('weeklyBuckets', () {
    test('8 hafta, son kova 23 Kas ve isCurrent, eksik hafta 0', () {
      final List<StudentStudyWeek> weeks = <StudentStudyWeek>[
        _week(DateTime(2026, 10, 5), 225, sessions: 5, tests: 1),
        _week(DateTime(2026, 10, 12), 210),
        // 19 Eki haftası sunucudan gelmez (çalışma yok).
        _week(DateTime(2026, 10, 26), 230),
        _week(DateTime(2026, 11, 2), 255),
        _week(DateTime(2026, 11, 9), 235),
        _week(DateTime(2026, 11, 16), 245),
        _week(DateTime(2026, 11, 23), 200, sessions: 6, tests: 2),
        // Pencerenin dışındaki eski hafta sayılmaz.
        _week(DateTime(2026, 9, 28), 999),
      ];

      final List<AnalysisBucket> buckets = weeklyBuckets(weeks, now);

      expect(buckets, hasLength(8));
      expect(buckets.first.start, DateTime(2026, 10, 5));
      expect(buckets.last.start, DateTime(2026, 11, 23));
      expect(buckets.last.isCurrent, isTrue);
      expect(buckets.where((b) => b.isCurrent), hasLength(1));
      expect(buckets[2].start, DateTime(2026, 10, 19));
      expect(buckets[2].minutes, 0);
      expect(buckets.first.valueOf(AnalysisMetric.tests), 1);
      expect(buckets.last.valueOf(AnalysisMetric.sessions), 6);
      expect(buckets.last.valueOf(AnalysisMetric.minutes), 200);
    });

    test('yıl sınırını aşan pencere', () {
      final List<AnalysisBucket> buckets = weeklyBuckets(<StudentStudyWeek>[
        _week(DateTime(2026, 12, 28), 40),
      ], DateTime(2027, 1, 3, 9));
      expect(buckets.last.start, DateTime(2026, 12, 28));
      expect(buckets.last.minutes, 40);
      expect(buckets.first.start, DateTime(2026, 11, 9));
    });
  });

  group('monthlyBuckets', () {
    test('6 ay Haz–Kas, ay = hafta başlangıcının ayı', () {
      final List<AnalysisBucket> buckets = monthlyBuckets(<StudentStudyWeek>[
        _week(DateTime(2026, 10, 26), 230, sessions: 6),
        _week(DateTime(2026, 11, 2), 255, sessions: 6, tests: 1),
        _week(DateTime(2026, 6, 1), 100),
        _week(DateTime(2026, 5, 25), 999),
      ], now);

      expect(buckets.map((b) => b.start).toList(), <DateTime>[
        DateTime(2026, 6),
        DateTime(2026, 7),
        DateTime(2026, 8),
        DateTime(2026, 9),
        DateTime(2026, 10),
        DateTime(2026, 11),
      ]);
      expect(buckets[0].minutes, 100);
      expect(buckets[4].minutes, 230);
      expect(buckets[5].minutes, 255);
      expect(buckets[5].tests, 1);
      expect(buckets[5].isCurrent, isTrue);
      expect(buckets[1].minutes, 0);
    });

    test('yıl sınırı: Ağu 2026 – Oca 2027', () {
      final List<AnalysisBucket> buckets = monthlyBuckets(
        const <StudentStudyWeek>[],
        DateTime(2027, 1, 3),
      );
      expect(buckets.first.start, DateTime(2026, 8));
      expect(buckets.last.start, DateTime(2027, 1));
    });
  });

  test('completedAverage son kovayı saymaz', () {
    final List<AnalysisBucket> buckets = <AnalysisBucket>[
      AnalysisBucket(
        start: DateTime(2026, 11, 9),
        minutes: 10,
        sessions: 0,
        tests: 0,
      ),
      AnalysisBucket(
        start: DateTime(2026, 11, 16),
        minutes: 20,
        sessions: 0,
        tests: 0,
      ),
      AnalysisBucket(
        start: DateTime(2026, 11, 23),
        minutes: 99,
        sessions: 0,
        tests: 0,
        isCurrent: true,
      ),
    ];
    expect(completedAverage(buckets, AnalysisMetric.minutes), 15);
    expect(completedAverage(buckets.sublist(2), AnalysisMetric.minutes), 0);
  });

  test('availableMetrics paylaşıma göre', () {
    expect(
      availableMetrics(studyShared: true, testsShared: true),
      AnalysisMetric.values,
    );
    expect(
      availableMetrics(studyShared: false, testsShared: true),
      <AnalysisMetric>[AnalysisMetric.tests],
    );
    expect(
      availableMetrics(studyShared: true, testsShared: false),
      <AnalysisMetric>[AnalysisMetric.minutes, AnalysisMetric.sessions],
    );
    expect(availableMetrics(studyShared: false, testsShared: false), isEmpty);
  });

  test('analysisFrom: 5 ay öncesinin 1i', () {
    expect(analysisFrom(DateTime(2026, 11, 26)), DateTime(2026, 6));
    expect(analysisFrom(DateTime(2027, 2, 1)), DateTime(2026, 9));
  });

  test('subjectTrends: üç aylık pencere, oran farkı, sıra', () {
    final List<SubjectTrend> trends = subjectTrends(<StudentPerformanceMonth>[
      _perf('Fizik', 9, 0.44, 1),
      _perf('Matematik', 9, 0.38, 2),
      _perf('Matematik', 10, 0.47, 2),
      _perf('Matematik', 11, 0.61, 5),
      _perf('Kimya', 11, 0.62, 1),
      _perf('Biyoloji', 6, 0.5, 1),
    ], now);

    expect(trends.map((t) => t.subject).toList(), <String>[
      'Matematik',
      'Kimya',
      'Fizik',
    ]);

    final SubjectTrend mat = trends[0];
    expect(mat.current!.percent, 61);
    expect(mat.previous!.percent, 47);
    expect(mat.deltaPoints, 14);
    expect(mat.months.map((m) => m?.percent).toList(), <int?>[38, 47, 61]);

    final SubjectTrend kim = trends[1];
    expect(kim.current!.testCount, 1);
    expect(kim.previous, isNull);
    expect(kim.deltaPoints, isNull);

    final SubjectTrend fiz = trends[2];
    expect(fiz.current, isNull);
    expect(fiz.lastEarlier!.month, 9);
    expect(fiz.lastEarlier!.percent, 44);
    expect(fiz.months, <SubjectMonth?>[fiz.lastEarlier, null, null]);
  });

  test('UTC gelen hafta başlangıcı da aynı güne eşlenir', () {
    final List<AnalysisBucket> buckets = weeklyBuckets(<StudentStudyWeek>[
      StudentStudyWeek(
        year: 2026,
        weekOfYear: 48,
        weekStart: DateTime.utc(2026, 11, 23),
        studyMinutes: 200,
        sessionCount: 6,
        testCount: 2,
      ),
    ], now);
    expect(buckets.last.minutes, 200);
    expect(
      monthlyBuckets(<StudentStudyWeek>[
        StudentStudyWeek(
          year: 2026,
          weekOfYear: 48,
          weekStart: DateTime.utc(2026, 11, 23),
          studyMinutes: 200,
          sessionCount: 6,
          testCount: 2,
        ),
      ], now).last.minutes,
      200,
    );
  });
}
