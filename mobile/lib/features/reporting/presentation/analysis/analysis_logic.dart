import 'package:egitim_ussu_mobile/features/reporting/domain/reporting_contracts.dart';

/// AN3 · Çalışma analizi: grafiğin ölçüsü.
enum AnalysisMetric { minutes, sessions, tests }

/// AN3 · Çalışma analizi: grafiğin dönemi (8 hafta / 6 ay).
enum AnalysisRange { weeks, months }

/// Grafikte bir sütun: bir ISO haftası ya da bir ay.
class AnalysisBucket {
  const AnalysisBucket({
    required this.start,
    required this.minutes,
    required this.sessions,
    required this.tests,
    this.isCurrent = false,
  });

  /// Haftada Pazartesi, ayda ayın 1'i (yerel tarih, saat yok).
  final DateTime start;
  final int minutes;
  final int sessions;
  final int tests;

  /// Süren hafta/ay: ortalamaya katılmaz, hapı "sürüyor" der.
  final bool isCurrent;

  int valueOf(AnalysisMetric metric) => switch (metric) {
    AnalysisMetric.minutes => minutes,
    AnalysisMetric.sessions => sessions,
    AnalysisMetric.tests => tests,
  };
}

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

DateTime _monday(DateTime d) =>
    _day(d).subtract(Duration(days: d.weekday - DateTime.monday));

String _dayKey(DateTime d) => '${d.year}-${d.month}-${d.day}';

/// Sayfanın yükleyeceği en eski tarih: 6 aylık grafik + 8 hafta + 3 aylık ders
/// penceresi için bu ayın 5 ay öncesinin 1'i. Tüm geçmiş çekilmez.
DateTime analysisFrom(DateTime now) => DateTime(now.year, now.month - 5, 1);

/// Son [count] ISO haftası, eskiden yeniye; son kova bu haftadır.
/// Sunucu çalışmasız haftayı hiç döndürmez; o haftalar 0 ile doldurulur.
List<AnalysisBucket> weeklyBuckets(
  List<StudentStudyWeek> weeks,
  DateTime now, {
  int count = 8,
}) {
  final Map<String, StudentStudyWeek> byStart = <String, StudentStudyWeek>{
    for (final StudentStudyWeek w in weeks) _dayKey(_day(w.weekStart)): w,
  };
  final DateTime current = _monday(now);
  return List<AnalysisBucket>.generate(count, (int i) {
    final DateTime start = DateTime(
      current.year,
      current.month,
      current.day - 7 * (count - 1 - i),
    );
    final StudentStudyWeek? w = byStart[_dayKey(start)];
    return AnalysisBucket(
      start: start,
      minutes: w?.studyMinutes ?? 0,
      sessions: w?.sessionCount ?? 0,
      tests: w?.testCount ?? 0,
      isCurrent: i == count - 1,
    );
  });
}

/// Son [count] ay, eskiden yeniye; son kova bu aydır. Ay toplamı o ay
/// *başlayan* haftaların toplamıdır (sunucu gün kırılımı vermez).
List<AnalysisBucket> monthlyBuckets(
  List<StudentStudyWeek> weeks,
  DateTime now, {
  int count = 6,
}) {
  return List<AnalysisBucket>.generate(count, (int i) {
    final DateTime start = DateTime(now.year, now.month - (count - 1 - i), 1);
    int minutes = 0, sessions = 0, tests = 0;
    for (final StudentStudyWeek w in weeks) {
      if (w.weekStart.year == start.year && w.weekStart.month == start.month) {
        minutes += w.studyMinutes;
        sessions += w.sessionCount;
        tests += w.testCount;
      }
    }
    return AnalysisBucket(
      start: start,
      minutes: minutes,
      sessions: sessions,
      tests: tests,
      isCurrent: i == count - 1,
    );
  });
}

/// Tamamlanan kovaların (son, süren kova hariç) ortalaması; kova yoksa 0.
double completedAverage(List<AnalysisBucket> buckets, AnalysisMetric metric) {
  if (buckets.length < 2) return 0;
  final Iterable<AnalysisBucket> done = buckets.take(buckets.length - 1);
  final int sum = done.fold(
    0,
    (int a, AnalysisBucket b) => a + b.valueOf(metric),
  );
  return sum / done.length;
}

/// Paylaşılmayan türün ölçüsü hiç gösterilmez: süre ve çalışma sayısı çalışma
/// verisidir, test sayısı deneme verisidir.
List<AnalysisMetric> availableMetrics({
  required bool studyShared,
  required bool testsShared,
}) => <AnalysisMetric>[
  if (studyShared) ...<AnalysisMetric>[
    AnalysisMetric.minutes,
    AnalysisMetric.sessions,
  ],
  if (testsShared) AnalysisMetric.tests,
];

/// Bir dersin bir aydaki net oranı (yüzde, yuvarlanmış) ve test sayısı.
class SubjectMonth {
  const SubjectMonth({
    required this.year,
    required this.month,
    required this.percent,
    required this.testCount,
  });

  final int year;
  final int month;
  final int percent;
  final int testCount;
}

/// Derslerde net oranı kartının bir satırı: son üç ay.
class SubjectTrend {
  const SubjectTrend({required this.subject, required this.months});

  final String subject;

  /// Üç eleman, eskiden yeniye: önce-önceki ay, önceki ay, bu ay. Testi
  /// olmayan ay `null`.
  final List<SubjectMonth?> months;

  SubjectMonth? get current => months[2];
  SubjectMonth? get previous => months[1];

  /// Bu ay ile önceki ay arasındaki oran farkı (puan). Yanıttaki `delta`
  /// hâkimiyet puanı farkıdır ve burada kullanılmaz.
  int? get deltaPoints {
    final SubjectMonth? c = current, p = previous;
    return c != null && p != null ? c.percent - p.percent : null;
  }

  /// Bu ay sonucu yokken gösterilecek en son önceki ay.
  SubjectMonth? get lastEarlier => previous ?? months[0];
}

/// Bu ay ve önceki iki ayda testi olan dersler. Sıra: bu ay sonucu olanlar
/// önce, sonra bu ayın test sayısı çok olan, sonra ad.
List<SubjectTrend> subjectTrends(
  List<StudentPerformanceMonth> performance,
  DateTime now,
) {
  final List<DateTime> window = <DateTime>[
    for (int i = 2; i >= 0; i--) DateTime(now.year, now.month - i, 1),
  ];
  final Map<String, List<SubjectMonth?>> bySubject =
      <String, List<SubjectMonth?>>{};
  for (final StudentPerformanceMonth p in performance) {
    final int index = window.indexWhere(
      (DateTime m) => m.year == p.year && m.month == p.month,
    );
    if (index < 0) continue;
    final List<SubjectMonth?> months = bySubject.putIfAbsent(
      p.subject,
      () => List<SubjectMonth?>.filled(3, null),
    );
    months[index] = SubjectMonth(
      year: p.year,
      month: p.month,
      percent: (p.averageNet * 100).round(),
      testCount: p.testCount,
    );
  }
  final List<SubjectTrend> trends = bySubject.entries
      .map(
        (MapEntry<String, List<SubjectMonth?>> e) =>
            SubjectTrend(subject: e.key, months: e.value),
      )
      .toList();
  trends.sort((SubjectTrend a, SubjectTrend b) {
    final int hasCurrent =
        (b.current != null ? 1 : 0) - (a.current != null ? 1 : 0);
    if (hasCurrent != 0) return hasCurrent;
    final int tests = (b.current?.testCount ?? 0) - (a.current?.testCount ?? 0);
    if (tests != 0) return tests;
    return a.subject.compareTo(b.subject);
  });
  return trends;
}
