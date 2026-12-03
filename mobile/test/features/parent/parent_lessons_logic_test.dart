import 'package:egitim_ussu_mobile/features/parent/presentation/lessons/parent_lessons_logic.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 11, 26, 14, 0);

  group('lessonCountdown', () {
    test('ders sürüyorsa şimdi döner', () {
      final c = lessonCountdown(
        start: DateTime(2026, 11, 26, 13, 30),
        now: now,
      );
      expect(c.kind, LessonCountdownKind.now);
    });

    test('bir saatten azsa dakika döner', () {
      final c = lessonCountdown(
        start: DateTime(2026, 11, 26, 14, 40),
        now: now,
      );
      expect(c.kind, LessonCountdownKind.minutes);
      expect(c.value, 40);
    });

    test('aynı gün daha sonraysa saat döner', () {
      final c = lessonCountdown(start: DateTime(2026, 11, 26, 17, 0), now: now);
      expect(c.kind, LessonCountdownKind.hours);
      expect(c.value, 3);
    });

    test('ertesi gün yarın döner', () {
      final c = lessonCountdown(start: DateTime(2026, 11, 27, 9, 0), now: now);
      expect(c.kind, LessonCountdownKind.tomorrow);
    });

    test('daha ilerideyse takvim günü sayar', () {
      final c = lessonCountdown(start: DateTime(2026, 11, 29, 9, 0), now: now);
      expect(c.kind, LessonCountdownKind.days);
      expect(c.value, 3);
    });
  });

  test('lessonDuration saat ve dakikaya böler', () {
    final d = lessonDuration(
      DateTime(2026, 11, 26, 17, 0),
      DateTime(2026, 11, 26, 18, 30),
    );
    expect(d.hours, 1);
    expect(d.minutes, 30);
    final none = lessonDuration(
      DateTime(2026, 11, 26, 17, 0),
      DateTime(2026, 11, 26, 16, 0),
    );
    expect(none.hours, 0);
    expect(none.minutes, 0);
  });

  test('dayRelation bugün, yarın ve diğerlerini ayırır', () {
    expect(dayRelation(DateTime(2026, 11, 26, 23, 0), now), DayRelation.today);
    expect(
      dayRelation(DateTime(2026, 11, 27, 0, 30), now),
      DayRelation.tomorrow,
    );
    expect(dayRelation(DateTime(2026, 11, 28, 9, 0), now), DayRelation.other);
  });

  test('subjectTileIndex aynı derse hep aynı rengi verir', () {
    expect(subjectTileIndex('Matematik'), subjectTileIndex(' matematik '));
    expect(subjectTileIndex('Fizik'), inInclusiveRange(0, 3));
  });
}
