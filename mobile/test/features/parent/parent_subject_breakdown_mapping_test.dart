import 'package:egitim_ussu_mobile/features/parent/data/models/parent_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('dashboard maps study.subjectBreakdown to subject minutes', () {
    final result = ParentMappers.dashboard({
      'studentId': 's',
      'study': {
        'weeklyStudyMinutes': 245,
        'streakDays': 6,
        'hasData': true,
        'isShared': true,
        'subjectBreakdown': [
          {'subject': 'Matematik', 'minutes': 95},
          {'subject': 'Fizik', 'minutes': 70},
        ],
      },
    });
    expect(result.study.subjectBreakdown.map((s) => (s.subject, s.minutes)), [
      ('Matematik', 95),
      ('Fizik', 70),
    ]);
  });

  test('missing subjectBreakdown maps to an empty list', () {
    final result = ParentMappers.dashboard({
      'studentId': 's',
      'study': {'isShared': false},
    });
    expect(result.study.subjectBreakdown, isEmpty);
  });
}
