import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:egitim_ussu_mobile/features/reporting/domain/reporting_contracts.dart';
import 'package:egitim_ussu_mobile/features/reporting/presentation/analysis/analysis_logic.dart';

// Veli Çocuk detayı ÇD1 (2026-12-03): sayfanın saf mantığı. Hafta kovaları ve
// ders yüzdeleri AN3 (`analysis_logic.dart`) ile aynı tanımı kullanır.

/// "Ortalamayla aynı" eşiği (dakika): mutlak fark bundan küçükse aynı sayılır.
const int kStudySameThreshold = 5;

/// Son 7 gün eksi biten haftaların ortalaması (dakika, yuvarlanmış).
///
/// Son kova (süren hafta) ortalamaya girmez; ortalama ilk çalışmalı biten
/// haftadan başlar, aradaki boş haftalar 0 sayılır. Biten çalışmalı hafta yoksa
/// kıyas yapılmaz (`null`).
int? studyAverageDiff(List<AnalysisBucket> buckets, int last7Minutes) {
  if (buckets.length < 2) return null;
  final done = buckets.take(buckets.length - 1).toList();
  final first = done.indexWhere((b) => b.minutes > 0);
  if (first < 0) return null;
  final counted = done.skip(first);
  final sum = counted.fold<int>(0, (a, b) => a + b.minutes);
  final average = (sum / counted.length).round();
  return last7Minutes - average;
}

/// Deneme sonuçları kartının bir satırı.
class ChildTestRow {
  const ChildTestRow({required this.item, this.delta});

  final ChildTestItem item;

  /// Aynı başlıklı bir önceki denemeye göre net farkı; yoksa `null`.
  final double? delta;
}

String _titleKey(String title) => title.trim().toLowerCase();

/// Yeniden eskiye en çok [limit] deneme. Fark yalnız aynı başlıklı (büyük/küçük
/// harf ve kenar boşluğu yok sayılır) daha eski denemeyle hesaplanır; farklı
/// türler (ör. TYT ile LGS) karşılaştırılmaz.
List<ChildTestRow> childTestRows(List<ChildTestItem> items, {int limit = 5}) {
  final sorted = [...items]
    ..sort((a, b) => b.takenOnUtc.compareTo(a.takenOnUtc));
  return <ChildTestRow>[
    for (var i = 0; i < sorted.length && i < limit; i++)
      ChildTestRow(item: sorted[i], delta: _deltaFromOlder(sorted, i)),
  ];
}

double? _deltaFromOlder(List<ChildTestItem> sorted, int index) {
  final key = _titleKey(sorted[index].title);
  for (var j = index + 1; j < sorted.length; j++) {
    if (_titleKey(sorted[j].title) == key) {
      return sorted[index].net - sorted[j].net;
    }
  }
  return null;
}

/// Derslere göre başarı kartının bir satırı.
class ChildSubjectRow {
  const ChildSubjectRow({
    required this.subject,
    required this.month,
    this.deltaPoints,
  });

  final String subject;

  /// Gösterilen ay: son üç ay içinde sonucu olan en yeni ay.
  final SubjectMonth month;

  /// Gösterilen ay ile hemen önceki ay arasındaki yüzde puan farkı.
  final int? deltaPoints;
}

/// Her ders için son üç ay içindeki en yeni ayın net oranı (yüzde) ve bir
/// önceki aya göre fark. Yanıttaki `delta` hâkimiyet farkıdır, kullanılmaz.
///
/// Sıra: bu ay sonucu olanlar önce, sonra yüzde büyükten küçüğe, sonra ad.
List<ChildSubjectRow> childSubjectRows(
  List<StudentPerformanceMonth> performance,
  DateTime now,
) {
  final rows = <(ChildSubjectRow, bool)>[];
  for (final trend in subjectTrends(performance, now)) {
    final index = trend.months.lastIndexWhere((m) => m != null);
    if (index < 0) continue;
    final shown = trend.months[index]!;
    final before = index > 0 ? trend.months[index - 1] : null;
    rows.add((
      ChildSubjectRow(
        subject: trend.subject,
        month: shown,
        deltaPoints: before == null ? null : shown.percent - before.percent,
      ),
      index == trend.months.length - 1,
    ));
  }
  rows.sort((a, b) {
    final current = (b.$2 ? 1 : 0) - (a.$2 ? 1 : 0);
    if (current != 0) return current;
    final percent = b.$1.month.percent - a.$1.month.percent;
    if (percent != 0) return percent;
    return a.$1.subject.compareTo(b.$1.subject);
  });
  return [for (final r in rows) r.$1];
}

/// Henüz bitmemiş (süren ya da gelecek) en erken ders; yoksa `null`.
ChildUpcomingLesson? nextChildLesson(
  List<ChildUpcomingLesson> lessons,
  DateTime nowUtc,
) {
  ChildUpcomingLesson? next;
  for (final lesson in lessons) {
    if (!lesson.endAtUtc.isAfter(nowUtc)) continue;
    if (next == null || lesson.startAtUtc.isBefore(next.startAtUtc)) {
      next = lesson;
    }
  }
  return next;
}
