import 'package:egitim_ussu_mobile/features/assignments/domain/assignment_contracts.dart';
import 'package:egitim_ussu_mobile/features/scheduling/domain/scheduling_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/home/home_timeline.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final DateTime now = DateTime(2026, 11, 26, 10);

  LessonSchedule lesson(DateTime local, {String status = 'Planned'}) =>
      LessonSchedule(
        id: 'l${local.millisecondsSinceEpoch}',
        teacherUserId: 't',
        studentId: 's',
        subject: 'Matematik',
        lessonFormat: 'Online',
        startAtUtc: local.toUtc(),
        endAtUtc: local.add(const Duration(hours: 1)).toUtc(),
        timeZone: 'Europe/Istanbul',
        status: status,
      );

  AssignmentItem assignment(String title, DateTime? dueLocal) => AssignmentItem(
    title: title,
    description: '',
    dueDateUtc: dueLocal?.toUtc(),
    status: 'Assigned',
  );

  test('sıra ve gün etiketleri', () {
    final entries = buildHomeTimeline(
      lessons: <LessonSchedule>[lesson(DateTime(2026, 11, 26, 16))],
      assignments: <AssignmentItem>[
        assignment('Süresiz', null),
        assignment('29 Kas', DateTime(2026, 11, 29, 12)),
        assignment('Yarın', DateTime(2026, 11, 27, 23, 59)),
      ],
      now: now,
    );
    expect(entries.map((e) => e.kind), <HomeTimelineKind>[
      HomeTimelineKind.lesson,
      HomeTimelineKind.assignment,
      HomeTimelineKind.assignment,
      HomeTimelineKind.assignment,
    ]);
    expect(entries.map((e) => e.title), <String>[
      'Matematik',
      'Yarın',
      '29 Kas',
      'Süresiz',
    ]);
    expect(entries.map((e) => e.dayLabel), <HomeDayLabel>[
      HomeDayLabel.today,
      HomeDayLabel.tomorrow,
      HomeDayLabel.date,
      HomeDayLabel.none,
    ]);
    expect(entries.last.at, isNull);
  });

  test('ÖD2: ödev satırı o ödevin detayını açar; kimliksizse listeyi', () {
    final entries = buildHomeTimeline(
      lessons: const <LessonSchedule>[],
      assignments: <AssignmentItem>[
        AssignmentItem(
          id: 'a1',
          title: 'Türev',
          description: '',
          dueDateUtc: DateTime(2026, 11, 27, 23, 59).toUtc(),
          status: 'Pending',
        ),
        assignment('Kimliksiz', DateTime(2026, 11, 28, 23, 59)),
      ],
      now: now,
      studentId: 's1',
    );
    expect(entries.map((e) => e.route), <String>[
      '/student/assignments/a1',
      '/student/assignments?studentId=s1',
    ]);
  });

  test('en fazla 3 ödev ve 2 ders; iptal/geçmiş elenir', () {
    final entries = buildHomeTimeline(
      lessons: <LessonSchedule>[
        lesson(DateTime(2026, 11, 26, 16)),
        lesson(DateTime(2026, 11, 27, 16)),
        lesson(DateTime(2026, 11, 28, 16)),
        lesson(DateTime(2026, 11, 26, 12), status: 'Cancelled'),
        lesson(DateTime(2026, 11, 26, 8)),
      ],
      assignments: <AssignmentItem>[
        for (var i = 1; i <= 4; i++)
          assignment('o$i', DateTime(2026, 11, 29 + i)),
      ],
      now: now,
    );
    expect(
      entries.where((e) => e.kind == HomeTimelineKind.assignment),
      hasLength(3),
    );
    expect(
      entries.where((e) => e.kind == HomeTimelineKind.lesson),
      hasLength(2),
    );
  });
}
