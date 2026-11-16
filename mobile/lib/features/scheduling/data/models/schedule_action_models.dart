import '../../domain/scheduling_contracts.dart';
import 'lesson_schedule_model.dart';

TimeOffBlock timeOffFromJson(Map<String, dynamic> j) => TimeOffBlock(
  id: j['id'] as String,
  title: j['title'] as String,
  type: j['type'] as String? ?? 'Holiday',
  startAtUtc: DateTime.parse(j['startAtUtc'] as String).toUtc(),
  endAtUtc: DateTime.parse(j['endAtUtc'] as String).toUtc(),
  isAllDay: j['isAllDay'] as bool? ?? false,
);
CreatedTimeOff createdTimeOffFromJson(Map<String, dynamic> j) => CreatedTimeOff(
  timeOffFromJson(j['block'] as Map<String, dynamic>),
  (j['conflictingLessons'] as List? ?? [])
      .map((e) => LessonScheduleModel.fromJson(e as Map<String, dynamic>))
      .toList(),
);
LessonChangeRequest changeRequestFromJson(Map<String, dynamic> j) {
  DateTime? date(String key) =>
      j[key] == null ? null : DateTime.parse(j[key] as String).toUtc();
  return LessonChangeRequest(
    id: j['id'] as String,
    lessonScheduleId: j['lessonScheduleId'] as String,
    studentId: j['studentId'] as String,
    reason: j['reason'] as String,
    status: j['status'] as String,
    kind: j['kind']=='Cancel'?LessonChangeRequestKind.cancel:LessonChangeRequestKind.reschedule,
    proposedStartAtUtc: date('proposedStartAtUtc'),
    proposedEndAtUtc: date('proposedEndAtUtc'),
    occurrenceStartAtUtc: date('occurrenceStartAtUtc'),
  );
}
