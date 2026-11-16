import 'lesson_session_contracts.dart';

/// A schedule ID never substitutes for a session ID. Legacy one-off sessions may use plannedStartAtUtc.
LessonSession? findOccurrenceSession(
  Iterable<LessonSession> sessions, {
  required String studentId,
  required String lessonScheduleId,
  required String teacherUserId,
  required DateTime occurrenceStartAtUtc,
}) => sessions
    .where(
      (s) =>
          s.studentId == studentId &&
          s.teacherUserId == teacherUserId &&
          s.lessonScheduleId == lessonScheduleId &&
          (s.occurrenceStartAtUtc ?? s.plannedStartAtUtc)?.isAtSameMomentAs(
                occurrenceStartAtUtc,
              ) ==
              true,
    )
    .firstOrNull;
