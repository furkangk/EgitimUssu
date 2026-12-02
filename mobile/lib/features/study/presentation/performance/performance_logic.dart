import 'dart:math' as math;

import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';

/// Performans sekmesinin (PF1-B) saf hesapları. Saat dışarıdan verilir;
/// tüm gün sınırları cihazın yerel saatine göredir.

/// Dönem düğmesi: yalnız çalışma süresini ve genel özeti etkiler.
enum PerfPeriod { week, month }

/// API `testType` sözleşme değerleri (backend `TestType` enum adları).
const String kPerfTypeGeneral = 'General';
const String kPerfTypeBranch = 'Branch';
const String kPerfTypeSubject = 'Subject';
const String kPerfTypeTopic = 'Topic';

/// Grafikte gösterilen en fazla sonuç sayısı (telefonda okunur kalsın diye).
const int kPerfChartPoints = 6;

/// Dönemin yerel başlangıcı: hafta = Pazartesi 00:00, ay = ayın 1'i 00:00.
DateTime perfPeriodStart(PerfPeriod period, DateTime nowLocal) {
  if (period == PerfPeriod.month) {
    return DateTime(nowLocal.year, nowLocal.month);
  }
  // Takvim aritmetiği: süre çıkarmak yaz saati geçişinde saati kaydırır.
  return DateTime(
    nowLocal.year,
    nowLocal.month,
    nowLocal.day - (nowLocal.weekday - DateTime.monday),
  );
}

/// Dönemin genel özeti (üstteki kart).
class PerfSummary {
  const PerfSummary({
    required this.minutes,
    required this.days,
    required this.sessionCount,
    required this.questions,
    required this.correct,
    required this.wrong,
    required this.blank,
    required this.netRatioPercent,
  });

  final int minutes;
  final int days;
  final int sessionCount;
  final int questions;
  final int correct;
  final int wrong;
  final int blank;

  /// Dönemdeki testlerin net/soru oranlarının ortalaması (0–100).
  /// Sayılabilir test yoksa null.
  final int? netRatioPercent;
}

/// Bir dersin dönemdeki konu süresi. Konusu girilmemiş seanslar boş adla toplanır.
class PerfTopic {
  const PerfTopic(this.name, this.minutes);

  final String name;
  final int minutes;
}

/// Aynı dersin, aynı türde ve aynı konudaki test sonuçları (eski → yeni).
class PerfSeries {
  const PerfSeries({
    required this.key,
    required this.subject,
    required this.testType,
    required this.topic,
    required this.points,
  });

  final String key;
  final String subject;
  final String testType;
  final String? topic;
  final List<TestResult> points;

  int get maxQuestions => points.fold<int>(
    0,
    (int max, TestResult t) => math.max(max, t.totalQuestions),
  );

  /// Grafikte çizilen sonuçlar: en yeni [kPerfChartPoints] kayıt.
  List<TestResult> get chartPoints => points.length <= kPerfChartPoints
      ? points
      : points.sublist(points.length - kPerfChartPoints);
}

/// Bir dersin kartı: süre ve konular döneme göre, seriler dönemden bağımsız.
class PerfSubject {
  const PerfSubject({
    required this.name,
    required this.minutes,
    required this.sessionCount,
    required this.topics,
    required this.series,
    required this.lastTest,
    required this.lastDiff,
  });

  final String name;
  final int minutes;
  final int sessionCount;
  final List<PerfTopic> topics;
  final List<PerfSeries> series;

  /// Dersin en yeni test sonucu ve aynı serideki bir öncekine göre net farkı.
  final TestResult? lastTest;
  final double? lastDiff;
}

class PerfData {
  const PerfData({
    required this.summary,
    required this.subjects,
    required this.idleSubjects,
    required this.isEmpty,
  });

  final PerfSummary summary;

  /// Dönemde süresi olan ya da herhangi bir test sonucu olan dersler.
  final List<PerfSubject> subjects;

  /// Daha önce çalışılmış ama bu dönemde süresi ve hiç testi olmayan dersler.
  final List<String> idleSubjects;

  /// Hiç tamamlanmış seans ve test yok.
  final bool isEmpty;
}

DateTime _sessionMoment(StudySession s) =>
    (s.endedAtUtc ?? s.startedAtUtc).toLocal();

PerfData buildPerformance({
  required List<StudySession> sessions,
  required List<TestResult> tests,
  required PerfPeriod period,
  required DateTime now,
}) {
  final DateTime start = perfPeriodStart(period, now);
  final DateTime end = DateTime(now.year, now.month, now.day + 1);
  bool inPeriod(DateTime local) =>
      !local.isBefore(start) && local.isBefore(end);

  final List<StudySession> completed = sessions
      .where((StudySession s) => s.status == 'Completed')
      .toList();
  final List<StudySession> periodSessions = completed
      .where((StudySession s) => inPeriod(_sessionMoment(s)))
      .toList();
  final List<TestResult> periodTests = tests
      .where((TestResult t) => inPeriod(t.takenOnUtc.toLocal()))
      .toList();

  // ---- Genel özet ----
  final Set<int> days = <int>{};
  int minutes = 0;
  for (final StudySession s in periodSessions) {
    final DateTime d = _sessionMoment(s);
    days.add(d.year * 10000 + d.month * 100 + d.day);
    minutes += s.effectiveMinutes;
  }
  final List<double> ratios = <double>[
    for (final TestResult t in periodTests)
      if (t.totalQuestions > 0)
        (t.net / t.totalQuestions).clamp(0, 1).toDouble(),
  ];
  int sum(int Function(TestResult t) pick) =>
      periodTests.fold<int>(0, (int total, TestResult t) => total + pick(t));
  final PerfSummary summary = PerfSummary(
    minutes: minutes,
    days: days.length,
    sessionCount: periodSessions.length,
    questions: sum((TestResult t) => t.totalQuestions),
    correct: sum((TestResult t) => t.correct),
    wrong: sum((TestResult t) => t.wrong),
    blank: sum((TestResult t) => t.blank),
    netRatioPercent: ratios.isEmpty
        ? null
        : (ratios.reduce((double a, double b) => a + b) / ratios.length * 100)
              .round(),
  );

  // ---- Dersler ----
  final Set<String> known = <String>{
    for (final StudySession s in completed) s.subject.trim(),
  };
  final Map<String, int> subjectMinutes = <String, int>{};
  final Map<String, int> subjectSessions = <String, int>{};
  final Map<String, Map<String, int>> topicMinutes =
      <String, Map<String, int>>{};
  for (final StudySession s in periodSessions) {
    final String subject = s.subject.trim();
    subjectMinutes[subject] =
        (subjectMinutes[subject] ?? 0) + s.effectiveMinutes;
    subjectSessions[subject] = (subjectSessions[subject] ?? 0) + 1;
    final Map<String, int> topics = topicMinutes.putIfAbsent(
      subject,
      () => <String, int>{},
    );
    final String topic = (s.topic ?? '').trim();
    topics[topic] = (topics[topic] ?? 0) + s.effectiveMinutes;
  }

  final Map<String, Map<String, List<TestResult>>> seriesBySubject =
      <String, Map<String, List<TestResult>>>{};
  for (final TestResult t in tests) {
    final String subject = t.subject.trim();
    final String topic = (t.topic ?? '').trim();
    seriesBySubject
        .putIfAbsent(subject, () => <String, List<TestResult>>{})
        .putIfAbsent('$subject|${t.testType}|$topic', () => <TestResult>[])
        .add(t);
  }

  final List<PerfSubject> subjects = <PerfSubject>[];
  for (final String name in <String>{
    ...subjectMinutes.keys,
    ...seriesBySubject.keys,
  }) {
    final List<PerfSeries> series =
        <PerfSeries>[
          for (final MapEntry<String, List<TestResult>> e
              in (seriesBySubject[name] ?? const <String, List<TestResult>>{})
                  .entries)
            _series(e.key, name, e.value),
        ]..sort(
          (PerfSeries a, PerfSeries b) =>
              b.points.last.takenOnUtc.compareTo(a.points.last.takenOnUtc),
        );
    final List<PerfTopic> topics =
        <PerfTopic>[
          for (final MapEntry<String, int> e
              in (topicMinutes[name] ?? const <String, int>{}).entries)
            PerfTopic(e.key, e.value),
        ]..sort(
          (PerfTopic a, PerfTopic b) => b.minutes != a.minutes
              ? b.minutes.compareTo(a.minutes)
              : a.name.compareTo(b.name),
        );
    final PerfSeries? newest = series.isEmpty ? null : series.first;
    final int count = newest?.points.length ?? 0;
    subjects.add(
      PerfSubject(
        name: name,
        minutes: subjectMinutes[name] ?? 0,
        sessionCount: subjectSessions[name] ?? 0,
        topics: topics,
        series: series,
        lastTest: newest?.points.last,
        lastDiff: count > 1
            ? newest!.points[count - 1].net - newest.points[count - 2].net
            : null,
      ),
    );
  }
  subjects.sort(
    (PerfSubject a, PerfSubject b) => b.minutes != a.minutes
        ? b.minutes.compareTo(a.minutes)
        : a.name.compareTo(b.name),
  );

  final Set<String> shown = <String>{
    for (final PerfSubject s in subjects) s.name,
  };
  final List<String> idle =
      known.where((String name) => !shown.contains(name)).toList()..sort();

  return PerfData(
    summary: summary,
    subjects: subjects,
    idleSubjects: idle,
    isEmpty: completed.isEmpty && tests.isEmpty,
  );
}

PerfSeries _series(String key, String subject, List<TestResult> results) {
  final List<TestResult> points = List<TestResult>.of(
    results,
  )..sort((TestResult a, TestResult b) => a.takenOnUtc.compareTo(b.takenOnUtc));
  final String topic = (points.first.topic ?? '').trim();
  return PerfSeries(
    key: key,
    subject: subject,
    testType: points.first.testType,
    topic: topic.isEmpty ? null : topic,
    points: points,
  );
}

/// Grafiğe çizilecek hedef net. Yalnız konu testi olmayan seride, hedefin dersi
/// boş ya da serinin dersi ise ve hedef serinin soru sayısını aşmıyorsa döner.
double? perfTargetFor(PerfSeries series, StudyGoal? goal) {
  final double? target = goal?.targetNet;
  if (target == null || target <= 0) return null;
  if (series.topic != null || series.testType == kPerfTypeTopic) return null;
  final String goalSubject = (goal?.subject ?? '').trim().toLowerCase();
  if (goalSubject.isNotEmpty && goalSubject != series.subject.toLowerCase()) {
    return null;
  }
  return target <= series.maxQuestions ? target : null;
}

/// Ders kısaltma karosu: adın ilk iki harfi, ilki büyük ("Matematik" → "Ma").
String perfAbbreviation(String subject) {
  final List<int> runes = subject.trim().runes.take(2).toList();
  if (runes.isEmpty) return '?';
  final String first = String.fromCharCode(runes.first).toUpperCase();
  return runes.length == 1 ? first : '$first${String.fromCharCode(runes[1])}';
}
