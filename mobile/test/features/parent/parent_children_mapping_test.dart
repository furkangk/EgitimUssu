import 'package:egitim_ussu_mobile/features/parent/data/models/parent_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ParentMappers.progress isStudyShared (Çocuklarım ÇK1)', () {
    test('reads isStudyShared and the progress counts', () {
      final progress = ParentMappers.progress(<String, dynamic>{
        'completedLessonCount': 12,
        'openAssignmentCount': 2,
        'weeklyStudyMinutes': 245,
        'isStudyShared': true,
        'lastLessonCompletedAtUtc': '2026-11-28T10:00:00Z',
      })!;
      expect(progress.isStudyShared, isTrue);
      expect(progress.weeklyStudyMinutes, 245);
      expect(progress.completedLessonCount, 12);
      expect(progress.openAssignmentCount, 2);
      expect(progress.lastLessonCompletedAtUtc, DateTime.utc(2026, 11, 28, 10));
    });

    test('missing isStudyShared is treated as not shared (fail-closed)', () {
      final progress = ParentMappers.progress(<String, dynamic>{
        'completedLessonCount': 1,
        'openAssignmentCount': 0,
        'weeklyStudyMinutes': 90,
      })!;
      expect(progress.isStudyShared, isFalse);
    });
  });
}
