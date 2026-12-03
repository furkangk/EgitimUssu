import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/widgets/parent_home_overview_logic.dart';
import 'package:flutter_test/flutter_test.dart';

ParentPaymentLine _line(
  String id, {
  String status = 'Pending',
  int expected = 75000,
  int collected = 0,
  DateTime? due,
  String? declaration,
}) => ParentPaymentLine(
  id: id,
  description: id,
  currency: 'TRY',
  expectedAmount: expected,
  collectedAmount: collected,
  status: status,
  dueDate: due,
  declarationStatus: declaration,
);

void main() {
  final today = DateTime(2026, 11, 26, 9, 30);

  group('digestPayments', () {
    test('counts overdue, pending and awaiting open lines only', () {
      final d = digestPayments([
        _line('late', due: DateTime(2026, 11, 25)),
        _line('soon', due: DateTime(2026, 12, 1)),
        _line('declared', due: DateTime(2026, 11, 20), declaration: 'Declared'),
        _line('paid', status: 'Paid', collected: 75000),
        _line('cancelled', status: 'Cancelled'),
        _line('zero', expected: 0),
      ], today);
      expect(d.overdueCount, 1);
      expect(d.pendingCount, 1);
      expect(d.awaitingCount, 1);
      expect(d.hasOpen, true);
    });

    test('server Overdue status counts as overdue without a due date', () {
      final d = digestPayments([_line('x', status: 'Overdue')], today);
      expect(d.overdueCount, 1);
      expect(d.actionLine?.id, 'x');
      expect(d.actionOverdueDays, isNull);
    });

    test('due today is not overdue yet', () {
      final d = digestPayments([
        _line('today', due: DateTime(2026, 11, 26, 23)),
      ], today);
      expect(d.overdueCount, 0);
      expect(d.pendingCount, 1);
      expect(d.actionOverdue, false);
    });

    test('action line is the oldest overdue, then the nearest pending', () {
      final d = digestPayments([
        _line('newer-late', due: DateTime(2026, 11, 24)),
        _line('older-late', due: DateTime(2026, 11, 18)),
        _line('pending', due: DateTime(2026, 11, 30)),
      ], today);
      expect(d.actionLine?.id, 'older-late');
      expect(d.actionOverdue, true);
      expect(d.actionOverdueDays, 8);

      final p = digestPayments([
        _line('later', due: DateTime(2026, 12, 9)),
        _line('no-due'),
        _line('nearer', due: DateTime(2026, 12, 1)),
      ], today);
      expect(p.actionLine?.id, 'nearer');
      expect(p.actionOverdue, false);
    });

    test('a line awaiting approval never becomes the action line', () {
      final d = digestPayments([
        _line('declared', due: DateTime(2026, 11, 1), declaration: 'Declared'),
      ], today);
      expect(d.actionLine, isNull);
      expect(d.awaitingCount, 1);
    });

    test('no open lines means nothing to show', () {
      final d = digestPayments([
        _line('paid', status: 'Paid', collected: 75000),
      ], today);
      expect(d.hasOpen, false);
      expect(d.actionLine, isNull);
    });
  });

  group('subjectSlices', () {
    test('sorts by minutes and keeps up to four subjects', () {
      final s = subjectSlices(const [
        ChildSubjectMinutes(subject: 'Fizik', minutes: 70),
        ChildSubjectMinutes(subject: 'Matematik', minutes: 95),
        ChildSubjectMinutes(subject: 'Boş', minutes: 0),
      ], otherLabel: 'Diğer');
      expect(s.map((e) => (e.label, e.minutes)), [
        ('Matematik', 95),
        ('Fizik', 70),
      ]);
    });

    test('more than four subjects collapse into top three plus other', () {
      final s = subjectSlices(const [
        ChildSubjectMinutes(subject: 'A', minutes: 50),
        ChildSubjectMinutes(subject: 'B', minutes: 40),
        ChildSubjectMinutes(subject: 'C', minutes: 30),
        ChildSubjectMinutes(subject: 'D', minutes: 20),
        ChildSubjectMinutes(subject: 'E', minutes: 10),
      ], otherLabel: 'Diğer');
      expect(s.map((e) => (e.label, e.minutes)), [
        ('A', 50),
        ('B', 40),
        ('C', 30),
        ('Diğer', 30),
      ]);
    });
  });

  group('latestTestDelta', () {
    test('compares only with an earlier test of the same title', () {
      final items = [
        ChildTestItem(
          title: 'TYT Genel',
          net: 78.5,
          takenOnUtc: DateTime.utc(2026, 11, 22),
        ),
        ChildTestItem(
          title: 'LGS',
          net: 60,
          takenOnUtc: DateTime.utc(2026, 11, 15),
        ),
        ChildTestItem(
          title: 'TYT Genel',
          net: 74,
          takenOnUtc: DateTime.utc(2026, 11, 8),
        ),
      ];
      expect(latestTestDelta(items), closeTo(4.5, 0.001));
    });

    test('no same-title earlier test gives no delta', () {
      final items = [
        ChildTestItem(
          title: 'TYT Genel',
          net: 78.5,
          takenOnUtc: DateTime.utc(2026, 11, 22),
        ),
        ChildTestItem(
          title: 'AYT',
          net: 40,
          takenOnUtc: DateTime.utc(2026, 11, 8),
        ),
      ];
      expect(latestTestDelta(items), isNull);
      expect(latestTestDelta(const []), isNull);
    });
  });
}
