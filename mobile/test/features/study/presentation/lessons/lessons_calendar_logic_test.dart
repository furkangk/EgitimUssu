import 'package:egitim_ussu_mobile/features/scheduling/domain/scheduling_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/lessons/lessons_calendar_logic.dart';
import 'package:flutter_test/flutter_test.dart';

CalendarOccurrence occ({
  String source = 'Self',
  required DateTime start,
  Duration length = const Duration(hours: 1),
  bool completed = false,
  bool conflict = false,
}) => CalendarOccurrence(
  entryId: 'e',
  source: source,
  subject: 'Matematik',
  startAtUtc: start.toUtc(),
  endAtUtc: start.add(length).toUtc(),
  isEditable: source == 'Self',
  completed: completed,
  conflictsWithLesson: conflict,
);

void main() {
  group('monthGrid', () {
    test('Kasım 2026 6 satır, Pazartesi başlangıçlı', () {
      final g = monthGrid(DateTime(2026, 11));
      expect(g.length, 6);
      expect(g[0][0], DateTime(2026, 10, 26));
      expect(g[5][6], DateTime(2026, 12, 6));
    });

    test('Şubat 2026 4 ya da 5 satır, her satır 7 gün', () {
      final g = monthGrid(DateTime(2026, 2));
      expect(g.length, inInclusiveRange(4, 5));
      for (final w in g) {
        expect(w.length, 7);
      }
    });
  });

  test('weekIndexOf', () {
    final g = monthGrid(DateTime(2026, 11));
    expect(weekIndexOf(g, DateTime(2026, 11, 26)), 4);
    expect(weekIndexOf(g, DateTime(2030, 1, 1)), 0);
  });

  test('weekdayDative', () {
    expect(weekdayDative(DateTime(2026, 11, 26)), "Perşembe'ye");
    expect(weekdayDative(DateTime(2026, 11, 29)), "Pazar'a");
    expect(weekdayDative(DateTime(2026, 11, 23)), "Pazartesi'ye");
  });

  group('lessonStatusOf', () {
    final now = DateTime(2026, 11, 26, 12).toUtc();
    final past = DateTime(2026, 11, 25, 10);
    final future = DateTime(2026, 11, 27, 10);

    test('done önceliklidir', () {
      expect(
        lessonStatusOf(occ(start: past, completed: true, conflict: true), now),
        LessonStatus.done,
      );
    });
    test('conflict', () {
      expect(
        lessonStatusOf(occ(start: future, conflict: true), now),
        LessonStatus.conflict,
      );
    });
    test('geçmiş kendi ders skipped', () {
      expect(lessonStatusOf(occ(start: past), now), LessonStatus.skipped);
    });
    test('gelecek ders none', () {
      expect(lessonStatusOf(occ(start: future), now), LessonStatus.none);
    });
    test('öğretmen geçmiş dersi none, tamamlandıysa done', () {
      expect(
        lessonStatusOf(occ(source: 'Teacher', start: past), now),
        LessonStatus.none,
      );
      expect(
        lessonStatusOf(
          occ(source: 'Teacher', start: past, completed: true),
          now,
        ),
        LessonStatus.done,
      );
    });
  });

  test('occurrencesOn yerel güne göre ve sıralı', () {
    final all = [
      occ(start: DateTime(2026, 11, 26, 15)),
      occ(start: DateTime(2026, 11, 26, 9)),
      occ(start: DateTime(2026, 11, 27, 9)),
    ];
    final r = occurrencesOn(all, DateTime(2026, 11, 26));
    expect(r.length, 2);
    expect(r[0].startAtUtc.isBefore(r[1].startAtUtc), isTrue);
  });

  test('agendaDays ilk 7 gün her zaman, sonrası yalnız dolu günler', () {
    final from = DateTime(2026, 11, 1);
    final until = DateTime(2026, 11, 10);
    final all = [
      occ(start: DateTime(2026, 11, 2, 10)),
      occ(start: DateTime(2026, 11, 9, 10)),
    ];
    final r = agendaDays(all, from: from, until: until);
    expect(r.length, 8);
    expect(r.last.day, DateTime(2026, 11, 9));
    expect(r.last.items.length, 1);
    expect(r[1].items.length, 1);
  });
}
