import 'package:egitim_ussu_mobile/features/parent/data/models/parent_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('pano yaklaşan dersleri, son dersi ve öğretmen notlarını okur', () {
    final result = ParentMappers.dashboard({
      'studentId': 's',
      'upcomingLessons': [
        {
          'lessonScheduleId': 'l1',
          'subject': 'Matematik',
          'startAtUtc': '2026-11-26T14:00:00Z',
          'endAtUtc': '2026-11-26T15:00:00Z',
        },
      ],
      'lastLesson': {
        'lessonSessionId': 'ls',
        'topicTitle': 'Türev: zincir kuralı',
        'teacherNotes': null,
        'completedOnUtc': '2026-11-24T15:00:00Z',
      },
      'teacherNotes': [
        {
          'id': 'n1',
          'content': 'Ödevleri düzenli yapıyor.',
          'createdOnUtc': '2026-11-24T16:00:00Z',
        },
      ],
    });

    expect(result.upcomingLessons, hasLength(1));
    final next = result.upcomingLessons.single;
    expect(next.id, 'l1');
    expect(next.subject, 'Matematik');
    expect(next.startAtUtc, DateTime.utc(2026, 11, 26, 14));
    expect(next.endAtUtc, DateTime.utc(2026, 11, 26, 15));
    expect(result.lastLesson?.topicTitle, 'Türev: zincir kuralı');
    expect(result.lastLesson?.completedOnUtc, DateTime.utc(2026, 11, 24, 15));
    expect(result.teacherNotes.single.content, 'Ödevleri düzenli yapıyor.');
    expect(
      result.teacherNotes.single.createdOnUtc,
      DateTime.utc(2026, 11, 24, 16),
    );
  });

  test('alanlar yoksa boş liste ve null döner', () {
    final result = ParentMappers.dashboard({'studentId': 's'});

    expect(result.upcomingLessons, isEmpty);
    expect(result.lastLesson, isNull);
    expect(result.teacherNotes, isEmpty);
  });

  test('tarihi okunamayan ders atlanır', () {
    final result = ParentMappers.dashboard({
      'studentId': 's',
      'upcomingLessons': [
        {'lessonScheduleId': 'x', 'subject': 'Fizik', 'startAtUtc': 'bozuk'},
      ],
    });

    expect(result.upcomingLessons, isEmpty);
  });
}
