import 'package:egitim_ussu_mobile/features/scheduling/domain/scheduling_contracts.dart';
import 'package:egitim_ussu_mobile/features/scheduling/presentation/study_entry_form_logic.dart';
import 'package:flutter_test/flutter_test.dart';

CalendarOccurrence occ(String subject, DateTime startLocal, DateTime endLocal) =>
    CalendarOccurrence(
      entryId: 'e',
      source: 'Teacher',
      subject: subject,
      startAtUtc: startLocal.toUtc(),
      endAtUtc: endLocal.toUtc(),
      isEditable: false,
    );

void main() {
  final anchor = DateTime(2026, 11, 26); // Persembe

  group('parseRecurrence / buildRecurrence', () {
    test('empty rule -> single, anchor weekday', () {
      final d = parseRecurrence(null, anchor: anchor);
      expect(d.weekly, isFalse);
      expect(d.weekdays, {4});
      expect(d.until, isNull);
      expect(d.preservedRule, isNull);
    });

    test('weekly round-trip', () {
      const rule = 'FREQ=WEEKLY;BYDAY=TU,TH;UNTIL=20270131T205900Z';
      final d = parseRecurrence(rule, anchor: anchor);
      expect(d.weekly, isTrue);
      expect(d.weekdays, {2, 4});
      expect(d.until, DateTime(2027, 1, 31));
      expect(d.preservedRule, isNull);
      expect(
        buildRecurrence(weekly: d.weekly, weekdays: d.weekdays, until: d.until),
        rule,
      );
    });

    test('daily -> all 7 days', () {
      final d = parseRecurrence('FREQ=DAILY', anchor: anchor);
      expect(d.weekly, isTrue);
      expect(d.weekdays, {1, 2, 3, 4, 5, 6, 7});
    });

    test('monthly preserved', () {
      final d = parseRecurrence('FREQ=MONTHLY;UNTIL=20270131T205900Z',
          anchor: anchor);
      expect(d.weekly, isTrue);
      expect(d.weekdays, {4});
      expect(d.preservedRule, 'FREQ=MONTHLY;UNTIL=20270131T205900Z');
    });

    test('INTERVAL/COUNT preserved', () {
      for (final rule in [
        'FREQ=WEEKLY;INTERVAL=2;BYDAY=TU',
        'FREQ=DAILY;COUNT=5',
      ]) {
        expect(parseRecurrence(rule, anchor: anchor).preservedRule, rule);
      }
      expect(
        parseRecurrence('FREQ=WEEKLY;INTERVAL=2;BYDAY=TU', anchor: anchor)
            .weekdays,
        {2},
      );
    });

    test('single -> null; weekday order Mon..Sun', () {
      expect(buildRecurrence(weekly: false, weekdays: {1}, until: null), isNull);
      expect(
        buildRecurrence(
            weekly: true, weekdays: {7, 1, 4}, until: DateTime(2027, 1, 31)),
        'FREQ=WEEKLY;BYDAY=MO,TH,SU;UNTIL=20270131T205900Z',
      );
    });
  });

  test('durationLabel', () {
    expect(durationLabel(45), '45 dk');
    expect(durationLabel(60), '1 sa');
    expect(durationLabel(90), '1 sa 30 dk');
  });

  group('formError', () {
    String? err({
      String subject = 'Mat',
      int s = 600,
      int e = 660,
      bool weekly = false,
      Set<int> days = const {4},
      DateTime? sd,
      DateTime? ed,
    }) =>
        formError(
          subject: subject,
          startMinutes: s,
          endMinutes: e,
          weekly: weekly,
          weekdays: days,
          startDate: sd,
          endDate: ed,
        );

    test('branches', () {
      expect(err(subject: '  '), 'Ders adını yaz.');
      expect(err(s: 660, e: 660), 'Bitiş saati başlangıçtan sonra olmalı.');
      expect(err(weekly: true, days: {}), 'En az bir gün seç.');
      expect(err(weekly: true), 'Bitiş tarihini seç.');
      expect(
        err(weekly: true, sd: DateTime(2026, 11, 26), ed: DateTime(2026, 11, 20)),
        'Bitiş tarihi başlangıç tarihinden önce olamaz.',
      );
      expect(
        err(weekly: true, sd: DateTime(2026, 11, 26), ed: DateTime(2026, 12, 20)),
        isNull,
      );
      expect(err(), isNull);
    });

    test('overnight 23:00 -> 00:30 is an error', () {
      expect(err(s: 23 * 60, e: 30), 'Bitiş saati başlangıçtan sonra olmalı.');
    });
  });

  group('teacherConflicts', () {
    final thu = occ('Matematik', DateTime(2026, 11, 26, 17), DateTime(2026, 11, 26, 18));
    final nextThu = occ('Matematik', DateTime(2026, 12, 3, 17), DateTime(2026, 12, 3, 18));
    final fri = occ('Fizik', DateTime(2026, 11, 27, 17), DateTime(2026, 11, 27, 18));

    test('single overlap / no overlap', () {
      expect(
        teacherConflicts([thu, fri],
            weekly: false,
            date: DateTime(2026, 11, 26),
            weekdays: {4},
            startMinutes: 17 * 60 + 30,
            endMinutes: 18 * 60 + 30),
        [thu],
      );
      expect(
        teacherConflicts([thu],
            weekly: false,
            date: DateTime(2026, 11, 26),
            weekdays: {4},
            startMinutes: 18 * 60,
            endMinutes: 19 * 60),
        isEmpty,
      );
    });

    test('weekly with null until checks only start date', () {
      final r = teacherConflicts([thu, nextThu, fri],
          weekly: true,
          date: DateTime(2026, 11, 26),
          weekdays: {4, 5},
          startMinutes: 17 * 60,
          endMinutes: 18 * 60);
      expect(r, [thu]);
    });

    test('weekly range', () {
      final r = teacherConflicts([thu, nextThu, fri],
          weekly: true,
          date: DateTime(2026, 11, 26),
          until: DateTime(2026, 11, 30),
          weekdays: {4, 5},
          startMinutes: 17 * 60,
          endMinutes: 18 * 60);
      expect(r, [thu, fri]); // nextThu aralık dışı
    });
  });

  test('conflictText dedupes', () {
    final a = occ('Matematik', DateTime(2026, 11, 26, 17), DateTime(2026, 11, 26, 18));
    expect(conflictText([a, a]),
        'Matematik dersinle çakışıyor: Perşembe 17:00–18:00.');
  });
}
