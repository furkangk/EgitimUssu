import 'package:egitim_ussu_mobile/features/parent/data/models/parent_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parent money maps source summaries and lines to exact minor units', () {
    final result = ParentMappers.dashboard({
      'studentId': 's',
      'payments': {'currency': 'TRY', 'expectedTotal': 999999},
      'paymentSummaries': [
        {
          'currency': 'EUR',
          'expectedTotal': 1500.25,
          'collectedTotal': 0,
          'outstandingTotal': 1500.25,
        },
        {
          'currency': 'TRY',
          'expectedTotal': 10.25,
          'collectedTotal': 10.25,
          'outstandingTotal': 0,
        },
      ],
      'paymentLines': [
        {
          'id': 'r',
          'description': 'Fee',
          'currency': 'EUR',
          'expectedAmount': 1500.25,
          'collectedAmount': 0,
          'status': 'Pending',
        },
        {
          'id': 'c',
          'description': 'Cancelled',
          'currency': 'TRY',
          'expectedAmount': 20,
          'collectedAmount': 0,
          'status': 'Cancelled',
        },
      ],
    });
    expect(result.paymentSummaries.map((s) => s.outstandingTotal), [150025, 0]);
    expect(result.paymentLines.first.outstandingAmount, 150025);
    expect(result.paymentLines.first.canDeclare, true);
    expect(result.paymentLines.last.canDeclare, false);
  });
  test(
    'missing live summaries are not reconstructed from legacy snapshot or last lines',
    () {
      final result = ParentMappers.dashboard({
        'studentId': 's',
        'payments': {'currency': 'TRY', 'expectedTotal': 10000},
        'paymentLines': [
          {
            'id': 'r',
            'description': 'Fee',
            'currency': 'TRY',
            'expectedAmount': 5,
            'collectedAmount': 0,
            'status': 'Pending',
          },
        ],
      });
      expect(result.paymentSummaries, isEmpty);
      expect(result.paymentLines.single.expectedAmount, 500);
    },
  );
}
