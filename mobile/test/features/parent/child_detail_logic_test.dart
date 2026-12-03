import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/child_detail/child_detail_logic.dart';
import 'package:egitim_ussu_mobile/features/reporting/domain/reporting_contracts.dart';
import 'package:egitim_ussu_mobile/features/reporting/presentation/analysis/analysis_logic.dart';
import 'package:flutter_test/flutter_test.dart';

/// Veli Çocuk detayı ÇD1 (2026-12-03): sayfanın saf mantığı.
void main() {
  AnalysisBucket b(int minutes, {bool current = false}) => AnalysisBucket(
    start: DateTime(2026, 11, 2),
    minutes: minutes,
    sessions: 0,
    tests: 0,
    isCurrent: current,
  );

  ChildTestItem item(String title, double net, int day) => ChildTestItem(
    title: title,
    net: net,
    takenOnUtc: DateTime.utc(2026, 11, day, 12),
  );

  StudentPerformanceMonth perf(
    String subject,
    int year,
    int month,
    double averageNet,
    int testCount,
  ) => StudentPerformanceMonth(
    subject: subject,
    year: year,
    month: month,
    masteryScore: 0,
    averageNet: averageNet,
    testCount: testCount,
    delta: 0,
  );

  ChildUpcomingLesson lesson(String id, DateTime start) => ChildUpcomingLesson(
    id: id,
    subject: 'Matematik',
    startAtUtc: start,
    endAtUtc: start.add(const Duration(hours: 1)),
  );

  group('studyAverageDiff', () {
    test('ortalama ilk çalışmalı biten haftadan, süren hafta hariç', () {
      // biten: 0, 0, 100, 200 → ortalama 150; süren: 999 sayılmaz
      expect(
        studyAverageDiff(<AnalysisBucket>[
          b(0),
          b(0),
          b(100),
          b(200),
          b(999, current: true),
        ], 245),
        95,
      );
    });

    test('biten çalışmalı hafta yoksa null', () {
      expect(
        studyAverageDiff(<AnalysisBucket>[
          b(0),
          b(0),
          b(300, current: true),
        ], 300),
        isNull,
      );
    });

    test('tek biten hafta: ortalama o hafta (aradaki boş hafta 0 sayılır)', () {
      expect(
        studyAverageDiff(<AnalysisBucket>[
          b(0),
          b(120),
          b(0, current: true),
        ], 60),
        -60,
      );
      expect(
        studyAverageDiff(<AnalysisBucket>[
          b(120),
          b(0),
          b(0, current: true),
        ], 60),
        0,
      );
    });

    test('kova yoksa null', () {
      expect(studyAverageDiff(const <AnalysisBucket>[], 60), isNull);
    });
  });

  group('childTestRows', () {
    test('deneme farkı yalnız aynı başlıkla, 5 satır sınırı', () {
      final rows = childTestRows(<ChildTestItem>[
        item('Matematik · Konu testi', 17.5, 22),
        item('TYT · Genel deneme', 78.5, 24),
        item('tyt · genel deneme ', 74, 17),
        item('LGS · Genel deneme', 70, 16),
        item('A', 1, 15),
        item('B', 1, 14),
      ]);

      expect(rows.length, 5);
      expect(rows.first.item.title, 'TYT · Genel deneme');
      expect(rows.first.delta, 4.5);
      expect(rows[1].delta, isNull);
      expect(
        rows.firstWhere((r) => r.item.title.startsWith('LGS')).delta,
        isNull,
      );
    });

    test(
      'önceki aynı başlıklı deneme gösterilmeyen satırda olsa da fark hesaplanır',
      () {
        final rows = childTestRows(<ChildTestItem>[
          item('TYT · Genel deneme', 80, 24),
          item('TYT · Genel deneme', 75, 1),
          item('A', 1, 20),
          item('B', 1, 19),
          item('C', 1, 18),
          item('D', 1, 17),
        ]);

        expect(rows.length, 5);
        expect(rows.first.delta, 5);
      },
    );
  });

  group('childSubjectRows', () {
    test('ders satırı: en son ay, önceki aya göre puan', () {
      final rows = childSubjectRows(<StudentPerformanceMonth>[
        perf('Matematik', 2026, 11, 0.82, 4),
        perf('Matematik', 2026, 10, 0.77, 3),
        perf('Kimya', 2026, 10, 0.55, 2),
      ], DateTime(2026, 11, 26));

      expect(rows.map((r) => r.subject), <String>['Matematik', 'Kimya']);
      expect(rows.first.month.percent, 82);
      expect(rows.first.month.testCount, 4);
      expect(rows.first.deltaPoints, 5);
      expect(rows.last.month.month, 10);
      expect(rows.last.deltaPoints, isNull);
    });

    test('sıra: bu ay olanlar önce, sonra yüzde', () {
      final rows = childSubjectRows(<StudentPerformanceMonth>[
        perf('Türkçe', 2026, 11, 0.77, 1),
        perf('Fen', 2026, 11, 0.71, 2),
        perf('Matematik', 2026, 11, 0.64, 2),
        perf('Tarih', 2026, 10, 0.95, 1),
      ], DateTime(2026, 11, 26));

      expect(rows.map((r) => r.subject), <String>[
        'Türkçe',
        'Fen',
        'Matematik',
        'Tarih',
      ]);
    });

    test('bu ay yoksa gösterilen önceki ay, ondan önceki aya göre fark', () {
      final rows = childSubjectRows(<StudentPerformanceMonth>[
        perf('Fizik', 2026, 10, 0.60, 2),
        perf('Fizik', 2026, 9, 0.50, 1),
      ], DateTime(2026, 11, 26));

      expect(rows.single.month.month, 10);
      expect(rows.single.deltaPoints, 10);
    });
  });

  group('nextChildLesson', () {
    test('bitmemiş en erken ders', () {
      final now = DateTime.utc(2026, 11, 26, 12);
      expect(
        nextChildLesson(<ChildUpcomingLesson>[
          lesson('b', DateTime.utc(2026, 11, 27, 14)),
          lesson('a', DateTime.utc(2026, 11, 26, 14)),
          lesson('old', DateTime.utc(2026, 11, 26, 9)),
        ], now)!.id,
        'a',
      );
      expect(nextChildLesson(const <ChildUpcomingLesson>[], now), isNull);
    });

    test('süren ders sıradaki sayılır', () {
      final now = DateTime.utc(2026, 11, 26, 14, 30);
      expect(
        nextChildLesson(<ChildUpcomingLesson>[
          lesson('later', DateTime.utc(2026, 11, 27, 14)),
          lesson('now', DateTime.utc(2026, 11, 26, 14)),
        ], now)!.id,
        'now',
      );
    });
  });
}
