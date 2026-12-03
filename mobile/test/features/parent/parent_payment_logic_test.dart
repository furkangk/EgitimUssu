import 'package:egitim_ussu_mobile/features/parent/data/models/parent_models.dart';
import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/payments/parent_payment_logic.dart';
import 'package:flutter_test/flutter_test.dart';

final _now = DateTime(2026, 12, 2, 15, 30);

ParentPaymentLine _line(
  String id, {
  DateTime? due,
  int expected = 75000,
  int collected = 0,
  String status = 'Pending',
  String currency = 'TRY',
  String? declaration,
}) => ParentPaymentLine(
  id: id,
  description: 'Matematik dersi',
  currency: currency,
  expectedAmount: expected,
  collectedAmount: collected,
  status: status,
  dueDate: due,
  declarationStatus: declaration,
);

ChildDashboard _dashboard({
  List<ParentPaymentLine> lines = const [],
  List<PaymentSummary> summaries = const [],
}) => ChildDashboard(
  studentId: 's',
  linkStatus: 'Approved',
  study: const StudySummary(
    weeklyStudyMinutes: 0,
    streakDays: 0,
    hasData: false,
  ),
  lessons: const LessonSummary(completedLessonCount: 0, plannedLessonCount: 0),
  assignments: const AssignmentSummary(
    totalCount: 0,
    openCount: 0,
    completedCount: 0,
  ),
  payments: const PaymentSummary(
    currency: 'TRY',
    expectedTotal: 0,
    collectedTotal: 0,
    outstandingTotal: 0,
  ),
  paymentSummaries: summaries,
  paymentLines: lines,
);

void main() {
  group('panel eşlemesi', () {
    test('son gün, beyan durumu ve zamanı yerel saate çevrilerek okunur', () {
      final d = ParentMappers.dashboard(<String, dynamic>{
        'studentId': 's',
        'paymentLines': <dynamic>[
          <String, dynamic>{
            'id': 'p1',
            'description': 'Matematik dersi',
            'currency': 'TRY',
            'expectedAmount': 750,
            'collectedAmount': 0,
            'dueDateUtc': '2026-12-01T21:00:00Z',
            'status': 'Pending',
            'declarationStatus': 'Declared',
            'declaredOnUtc': '2026-12-01T09:00:00Z',
          },
          <String, dynamic>{
            'id': 'p2',
            'description': 'Eski sunucu',
            'currency': 'TRY',
            'expectedAmount': 750,
            'collectedAmount': 0,
            'status': 'Pending',
          },
        ],
      });
      final line = d.paymentLines.first;
      expect(line.dueDate, DateTime.utc(2026, 12, 1, 21).toLocal());
      expect(line.dueDate!.isUtc, isFalse);
      expect(line.declarationStatus, 'Declared');
      expect(line.declaredOn, DateTime.utc(2026, 12, 1, 9).toLocal());
      expect(line.isAwaitingApproval, isTrue);
      expect(line.canDeclare, isFalse);
      final old = d.paymentLines.last;
      expect(old.dueDate, isNull);
      expect(old.declarationStatus, isNull);
      expect(old.canDeclare, isTrue);
    });
  });

  group('daysUntilDue', () {
    test('saatten bağımsız takvim günü farkı verir', () {
      expect(daysUntilDue(DateTime(2026, 12, 2, 0, 1), _now), 0);
      expect(daysUntilDue(DateTime(2026, 12, 3, 23, 59), _now), 1);
      expect(daysUntilDue(DateTime(2026, 12, 1, 23, 59), _now), -1);
      expect(daysUntilDue(DateTime(2027, 1, 1), _now), 30);
    });
  });

  group('parentPaymentKind', () {
    ParentPaymentKind kind(ParentPaymentLine l) => parentPaymentKind(l, _now);

    test('iptal ve ödenmiş kayıt tarihten önce gelir', () {
      expect(
        kind(_line('a', due: DateTime(2026, 11, 1), status: 'Cancelled')),
        ParentPaymentKind.cancelled,
      );
      expect(
        kind(
          _line(
            'b',
            due: DateTime(2026, 11, 1),
            collected: 75000,
            status: 'Paid',
          ),
        ),
        ParentPaymentKind.paid,
      );
    });

    test('beyan bekleyen kayıt gecikmiş sayılmaz', () {
      expect(
        kind(
          _line(
            'a',
            due: DateTime(2026, 11, 20),
            status: 'Overdue',
            declaration: 'Declared',
          ),
        ),
        ParentPaymentKind.awaitingApproval,
      );
    });

    test('reddedilen beyan yeniden bildirilebilir', () {
      final l = _line(
        'a',
        due: DateTime(2026, 11, 29),
        declaration: 'Rejected',
      );
      expect(kind(l), ParentPaymentKind.rejected);
      expect(l.canDeclare, isTrue);
    });

    test('dün geçen gecikmiş, bugün ve yarın yaklaştı, sonrası bekliyor', () {
      expect(
        kind(_line('a', due: DateTime(2026, 12, 1, 23))),
        ParentPaymentKind.overdue,
      );
      expect(
        kind(_line('b', due: DateTime(2026, 12, 2, 8))),
        ParentPaymentKind.dueSoon,
      );
      expect(
        kind(_line('c', due: DateTime(2026, 12, 3, 8))),
        ParentPaymentKind.dueSoon,
      );
      expect(
        kind(_line('d', due: DateTime(2026, 12, 4, 8))),
        ParentPaymentKind.waiting,
      );
    });

    test('sunucu Overdue diyorsa tarih ne olursa olsun gecikmiş', () {
      expect(
        kind(_line('a', due: DateTime(2026, 12, 2), status: 'Overdue')),
        ParentPaymentKind.overdue,
      );
      expect(kind(_line('b', status: 'Overdue')), ParentPaymentKind.overdue);
      expect(kind(_line('c')), ParentPaymentKind.waiting);
    });
  });

  group('groupPaymentsByMonth', () {
    test('yeniden eskiye ay ay gruplar, tarihsizler sonda', () {
      final months = groupPaymentsByMonth(<ParentPaymentLine>[
        _line('kasim', due: DateTime(2026, 11, 25)),
        _line('tarihsiz'),
        _line('aralik2', due: DateTime(2026, 12, 2)),
        _line('aralik9', due: DateTime(2026, 12, 9)),
        _line('ekim', due: DateTime(2026, 10, 20)),
      ]);
      expect(months.map((m) => m.lines.map((l) => l.id).toList()).toList(), [
        ['aralik9', 'aralik2'],
        ['kasim'],
        ['ekim'],
        ['tarihsiz'],
      ]);
      expect(months.first.month, DateTime(2026, 12));
      expect(months.last.month, isNull);
    });
  });

  group('parentPaymentOverview', () {
    test(
      'toplamlar sunucu özetinden, TRY ana para birimi; haplar satırlardan',
      () {
        final o = parentPaymentOverview(
          _dashboard(
            summaries: const [
              PaymentSummary(
                currency: 'USD',
                expectedTotal: 4000,
                collectedTotal: 0,
                outstandingTotal: 4000,
              ),
              PaymentSummary(
                currency: 'TRY',
                expectedTotal: 775000,
                collectedTotal: 450000,
                outstandingTotal: 325000,
              ),
              PaymentSummary(
                currency: 'EUR',
                expectedTotal: 1000,
                collectedTotal: 1000,
                outstandingTotal: 0,
              ),
            ],
            lines: [
              _line('late', due: DateTime(2026, 11, 25), status: 'Overdue'),
              _line(
                'late2',
                due: DateTime(2026, 11, 30),
                expected: 200000,
                collected: 100000,
                status: 'PartiallyPaid',
              ),
              _line(
                'wait',
                due: DateTime(2026, 12, 2),
                declaration: 'Declared',
              ),
              _line(
                'waitUsd',
                due: DateTime(2026, 11, 2),
                currency: 'USD',
                expected: 4000,
                declaration: 'Declared',
              ),
              _line(
                'paid',
                due: DateTime(2026, 11, 2),
                collected: 75000,
                status: 'Paid',
              ),
            ],
          ),
          _now,
        );
        expect(o.main!.currency, 'TRY');
        expect(o.main!.outstandingTotal, 325000);
        expect(o.others.map((s) => s.currency), ['USD']);
        expect(o.lateCount, 2);
        expect(o.awaitingAmount, 75000);
        expect(o.paidRatio, closeTo(450000 / 775000, 1e-9));
        expect(o.allPaid, isFalse);
      },
    );

    test('özet yoksa (eski sunucu) iptal dışı satırlardan hesaplanır', () {
      final o = parentPaymentOverview(
        _dashboard(
          lines: [
            _line('a', due: DateTime(2026, 12, 9), expected: 60000),
            _line(
              'b',
              due: DateTime(2026, 11, 9),
              expected: 60000,
              collected: 60000,
              status: 'Paid',
            ),
            _line(
              'c',
              due: DateTime(2026, 11, 2),
              expected: 99900,
              status: 'Cancelled',
            ),
          ],
        ),
        _now,
      );
      expect(o.main!.expectedTotal, 120000);
      expect(o.main!.collectedTotal, 60000);
      expect(o.main!.outstandingTotal, 60000);
    });

    test('hiç kayıt yoksa ana özet yok', () {
      final o = parentPaymentOverview(_dashboard(), _now);
      expect(o.main, isNull);
      expect(o.allPaid, isTrue);
    });
  });

  group('parentPaymentSteps', () {
    test('durumlara göre üç adım', () {
      expect(parentPaymentSteps(ParentPaymentKind.waiting)!.states, [
        PaymentStepState.current,
        PaymentStepState.upcoming,
        PaymentStepState.upcoming,
      ]);
      expect(parentPaymentSteps(ParentPaymentKind.awaitingApproval)!.states, [
        PaymentStepState.done,
        PaymentStepState.current,
        PaymentStepState.upcoming,
      ]);
      final rejected = parentPaymentSteps(ParentPaymentKind.rejected)!;
      expect(rejected.states, [
        PaymentStepState.done,
        PaymentStepState.current,
        PaymentStepState.upcoming,
      ]);
      expect(rejected.rejected, isTrue);
      expect(parentPaymentSteps(ParentPaymentKind.paid)!.states, [
        PaymentStepState.done,
        PaymentStepState.done,
        PaymentStepState.done,
      ]);
      expect(parentPaymentSteps(ParentPaymentKind.cancelled), isNull);
    });
  });

  group('formatParentMoney', () {
    test('TRY simgeyle, küsurat yalnız varsa', () {
      expect(formatParentMoney(75000, 'TRY'), '750 ₺');
      expect(formatParentMoney(775000, 'TRY'), '7.750 ₺');
      expect(formatParentMoney(100050, 'TRY'), '1.000,50 ₺');
      expect(formatParentMoney(4000, 'USD'), '40 USD');
    });
  });
}
