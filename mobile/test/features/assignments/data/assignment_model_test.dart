import 'package:egitim_ussu_mobile/features/assignments/data/models/assignment_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final entry in {
    'Private': 1,
    'Student': 2,
    'StudentAndParent': 3,
  }.entries) {
    test('preserves ${entry.key} note visibility when saving', () {
      final model = FollowUpAssignmentModel.fromJson({
        'lessonSessionId': 'session-id',
        'note': {'summary': 'Not', 'visibility': entry.key},
        'assignments': <dynamic>[],
      });
      expect(model.visibility, entry.key);
      expect(model.toCreatePayload()['visibility'], entry.value);
    });
  }

  test(
    'ÖD2: ödev yanıtındaki öğretmen, teslim ve sürüm alanlarını ayrıştırır',
    () {
      final item = AssignmentItemModel.fromJson(<String, dynamic>{
        'id': 'a2',
        'studentId': 's1',
        'teacherUserId': 't1',
        'lessonSessionId': 'ls1',
        'title': 'Limit konu tekrarı',
        'description': 'Föydeki 15 soru',
        'dueDateUtc': '2026-11-28T20:59:59Z',
        'status': 'ReturnedForRevision',
        'createdOnUtc': '2026-11-21T09:00:00Z',
        'completedOnUtc': null,
        'teacherFeedback': null,
        'submittedOnUtc': '2026-11-24T18:10:00Z',
        'isLate': false,
        'submissionVersions': <Map<String, dynamic>>[
          <String, dynamic>{
            'number': 1,
            'submittedOnUtc': '2026-11-24T18:10:00Z',
            'isLate': true,
            'attachmentUrl': '/api/assignments/a2/attachment',
            'fileName': 'limit_cozum.pdf',
            'contentType': 'application/pdf',
            'sizeBytes': 1153434,
            'score': 70,
            'gradedOnUtc': '2026-11-25T07:20:00Z',
            'teacherFeedback': '3. ve 7. soruların adımlarını ekle.',
          },
        ],
      });

      expect(item.teacherUserId, 't1');
      expect(item.lessonSessionId, 'ls1');
      expect(item.submittedOnUtc, DateTime.utc(2026, 11, 24, 18, 10));
      expect(item.isLate, isFalse);
      final v = item.submissionVersions.single;
      expect(v.number, 1);
      expect(v.isLate, isTrue);
      expect(v.fileName, 'limit_cozum.pdf');
      expect(v.sizeBytes, 1153434);
      expect(v.score, 70);
      expect(v.gradedOnUtc, DateTime.utc(2026, 11, 25, 7, 20));
      expect(v.teacherFeedback, '3. ve 7. soruların adımlarını ekle.');
      expect(v.hasFile, isTrue);
    },
  );

  test(
    'ÖD2: eski yanıtta sürüm listesi ve bayraklar yoksa boş/false kalır',
    () {
      final item = AssignmentItemModel.fromJson(<String, dynamic>{
        'id': 'a1',
        'title': 'Türev',
        'status': 'Pending',
      });
      expect(item.teacherUserId, isNull);
      expect(item.isLate, isFalse);
      expect(item.submissionVersions, isEmpty);
    },
  );

  test('maps follow-up response and create payload', () {
    final model = FollowUpAssignmentModel.fromJson(<String, dynamic>{
      'lessonSessionId': 'session-id',
      'note': <String, dynamic>{
        'summary': 'Ders ozeti',
        'coveredTopics': 'Problemler',
        'recommendations': 'Tekrar onerisi',
      },
      'assignments': <Map<String, dynamic>>[
        <String, dynamic>{
          'title': '20 soru',
          'description': 'Problemler testi',
          'status': 'Pending',
        },
      ],
    });

    expect(model.summary, 'Ders ozeti');
    expect(model.assignments.single.status, 'Pending');
    expect(model.toCreatePayload()['assignments'], isA<List<dynamic>>());
  });
}
