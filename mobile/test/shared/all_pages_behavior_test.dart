import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/theme/app_theme.dart';
import 'package:egitim_ussu_mobile/features/assignments/domain/assignment_contracts.dart';
import 'package:egitim_ussu_mobile/features/assignments/presentation/pages/assignment_follow_up_page.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/pages/welcome_page.dart';
import 'package:egitim_ussu_mobile/features/lesson_sessions/data/models/lesson_session_model.dart';
import 'package:egitim_ussu_mobile/features/lesson_sessions/domain/lesson_session_contracts.dart';
import 'package:egitim_ussu_mobile/features/lesson_sessions/presentation/pages/lesson_detail_page.dart';
import 'package:egitim_ussu_mobile/features/lesson_sessions/presentation/pages/lesson_note_view_page.dart';
import 'package:egitim_ussu_mobile/features/scheduling/domain/scheduling_contracts.dart';
import 'package:egitim_ussu_mobile/features/students/presentation/pages/student_detail_page.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../helpers/screen_audit_fixture.dart';

void main() {
  tearDown(injector.reset);
  test('floating action labels contrast with the primary background', () {
    final theme = AppTheme.lightTheme;
    expect(
      theme.floatingActionButtonTheme.foregroundColor,
      theme.colorScheme.onPrimary,
    );
  });
  testWidgets('welcome fallback does not overlay a second caption', (
    tester,
  ) async {
    await pumpPage(tester, const WelcomePage());
    final context = tester.element(find.byType(WelcomePage));
    expect(
      find.text(AppLocalizations.of(context).auth_welcomeBadge),
      findsNothing,
    );
  });
  testWidgets('lesson detail reads the real occurrence note and payment', (
    tester,
  ) async {
    await pumpPage(
      tester,
      LessonDetailPage(
        payload: LessonDetailPayload(
          studentName: auditName,
          subject: auditSubject,
          dateLabel: '16 Kasım',
          timeLabel: '10:00',
          modeLabel: 'Online',
          accent: Colors.blue,
          lessonId: 'lesson',
          lessonStatus: 'Completed',
          lesson: auditLesson,
        ),
      ),
    );
    expect(find.textContaining('Polinomlar'), findsNothing);
    expect(
      find.textContaining('Üçgenlerde benzerlik çalışıldı.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Ödeme'));
    await tester.pumpAndSettle();
    expect(find.text('Kasım ayı matematik dersleri'), findsOneWidget);
    expect(find.textContaining('1.000,00 TRY'), findsOneWidget);
  });
  testWidgets(
    'missing lesson and note payloads never fabricate example records',
    (tester) async {
      await pumpPage(tester, const LessonDetailPage());
      expect(find.text('Zeynep Demir'), findsNothing);
      expect(find.textContaining('Polinomlar'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await pumpPage(tester, const LessonNoteViewPage(), register: false);
      expect(find.textContaining('Polinomlar'), findsNothing);
    },
  );
  testWidgets('new assignment requires a real completed session selection', (
    tester,
  ) async {
    await pumpPage(tester, const AssignmentFollowUpPage(lessonSessionId: ''));
    expect(find.byType(DropdownButtonFormField<String>), findsOneWidget);
    expect(find.textContaining(auditName), findsWidgets);
  });
  testWidgets('assignment save preserves note, visibility and real session', (
    tester,
  ) async {
    final repository = _FollowUps();
    await pumpPage(
      tester,
      const AssignmentFollowUpPage(lessonSessionId: ''),
      assignments: repository,
    );
    await tester.enterText(find.byType(TextFormField).first, 'Yeni ödev');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(repository.saved?.lessonSessionId, 'session');
    expect(repository.saved?.summary, 'Önceki not');
    expect(repository.saved?.coveredTopics, 'Önceki konu');
    expect(repository.saved?.recommendations, 'Önceki öneri');
    expect(repository.saved?.visibility, 'SharedWithStudent');
    expect(repository.saved?.assignments.single.attachmentUrl, isNull);
    expect(repository.saved?.assignments.single.title, 'Yeni ödev');
  });
  testWidgets('invalid session cannot save to an empty or demo identifier', (
    tester,
  ) async {
    final repository = _FollowUps();
    await pumpPage(
      tester,
      const AssignmentFollowUpPage(lessonSessionId: 'missing'),
      assignments: repository,
    );
    await tester.enterText(find.byType(TextFormField).first, 'Yeni ödev');
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(repository.saved, isNull);
  });
  testWidgets('another occurrence never supplies notes to this lesson', (
    tester,
  ) async {
    final repository = _FollowUps();
    final otherWeek = LessonSchedule(
      id: auditLesson.id,
      teacherUserId: auditLesson.teacherUserId,
      studentId: auditLesson.studentId,
      subject: auditLesson.subject,
      lessonFormat: auditLesson.lessonFormat,
      startAtUtc: auditLesson.startAtUtc.add(const Duration(days: 7)),
      endAtUtc: auditLesson.endAtUtc.add(const Duration(days: 7)),
      timeZone: auditLesson.timeZone,
      recurrenceRule: 'FREQ=WEEKLY',
      occurrenceStartAtUtc: auditLesson.startAtUtc.add(const Duration(days: 7)),
    );
    await pumpPage(
      tester,
      LessonDetailPage(
        payload: LessonDetailPayload(
          studentName: auditName,
          subject: auditSubject,
          dateLabel: '23 Kasım',
          timeLabel: '10:00',
          modeLabel: 'Online',
          accent: Colors.blue,
          lessonId: 'lesson',
          lessonStatus: 'Planned',
          lesson: otherWeek,
        ),
      ),
      assignments: repository,
    );
    expect(repository.reads, isEmpty);
    expect(find.textContaining('Önceki not'), findsNothing);
  });
  testWidgets('resources receive session id rather than schedule id', (
    tester,
  ) async {
    final repository = _FollowUps();
    await pumpPage(
      tester,
      LessonDetailPage(
        payload: LessonDetailPayload(
          studentName: auditName,
          subject: auditSubject,
          dateLabel: '16 Kasım',
          timeLabel: '10:00',
          modeLabel: 'Online',
          accent: Colors.blue,
          lessonId: 'lesson',
          lessonStatus: 'Completed',
          lesson: auditLesson,
        ),
      ),
      assignments: repository,
    );
    await tester.tap(find.text('Kaynaklar'));
    await tester.pumpAndSettle();
    expect(repository.resourceSessionId, 'session');
  });

  testWidgets('student payment metric never truncates the currency', (
    tester,
  ) async {
    await pumpPage(tester, const StudentDetailPage(studentId: 'student'));
    final values = tester.widgetList<Text>(find.text('1.000,00 TRY'));
    expect(values, isNotEmpty);
    for (final value in values) {
      expect(value.overflow, isNot(TextOverflow.ellipsis));
    }
  });
  test(
    'session JSON keeps original occurrence separately from rescheduled start',
    () {
      final original = DateTime.utc(2026, 11, 16, 10);
      final model = LessonSessionModel.fromJson({
        'id': 'session',
        'occurrenceStartAtUtc': original.toIso8601String(),
        'plannedStartAtUtc': original
            .add(const Duration(hours: 2))
            .toIso8601String(),
      });
      expect(model.occurrenceStartAtUtc, original);
      expect(
        model.toJson()['occurrenceStartAtUtc'],
        original.toIso8601String(),
      );
    },
  );
  testWidgets('rescheduled session matches its original occurrence', (
    tester,
  ) async {
    final repository = _FollowUps();
    final session = LessonSession(
      id: 'rescheduled',
      lessonScheduleId: auditLesson.id,
      teacherUserId: auditLesson.teacherUserId,
      studentId: auditLesson.studentId,
      subject: auditSubject,
      status: 'Completed',
      plannedStartAtUtc: auditLesson.startAtUtc.add(const Duration(hours: 2)),
      occurrenceStartAtUtc: auditLesson.startAtUtc,
    );
    await pumpPage(
      tester,
      LessonDetailPage(
        payload: LessonDetailPayload(
          studentName: auditName,
          subject: auditSubject,
          dateLabel: '16 Kasım',
          timeLabel: '12:00',
          modeLabel: 'Online',
          accent: Colors.blue,
          lessonId: auditLesson.id,
          lessonStatus: 'Completed',
          lesson: auditLesson,
        ),
      ),
      assignments: repository,
      sessions: _ReadSessions([session]),
    );
    expect(repository.reads, ['rescheduled']);
    expect(find.text('Önceki not'), findsOneWidget);
  });
}

Future<void> pumpPage(
  WidgetTester tester,
  Widget page, {
  bool register = true,
  AssignmentRepository? assignments,
  LessonSessionRepository? sessions,
}) async {
  final repo = register
      ? registerAuditRepositories(
          'Teacher',
          assignments: assignments,
          sessions: sessions,
        )
      : null;
  final auth = repo != null ? AuthCubit(repo) : null;
  if (auth != null) {
    await auth.restoreSession();
    addTearDown(auth.close);
  }
  final router = GoRouter(
    initialLocation: '/audit',
    routes: [
      GoRoute(path: '/audit', builder: (_, _) => page),
      GoRoute(path: '/dashboard', builder: (_, _) => const SizedBox()),
    ],
  );
  addTearDown(router.dispose);
  final app = MaterialApp.router(
    theme: AppTheme.lightTheme,
    locale: const Locale('tr'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    routerConfig: router,
  );
  await tester.pumpWidget(
    auth == null ? app : BlocProvider.value(value: auth, child: app),
  );
  await tester.pumpAndSettle();
}

class _FollowUps implements AssignmentRepository {
  FollowUpAssignment? saved;
  final reads = <String>[];
  String? resourceSessionId;
  @override
  Future<FollowUpAssignment> getFollowUp(String id) async {
    reads.add(id);
    return FollowUpAssignment(
      lessonSessionId: id,
      summary: 'Önceki not',
      coveredTopics: 'Önceki konu',
      recommendations: 'Önceki öneri',
      visibility: 'SharedWithStudent',
      assignments: [],
    );
  }

  @override
  Future<FollowUpAssignment> saveFollowUp(FollowUpAssignment value) async {
    saved = value;
    return value;
  }

  @override
  Future<List<LessonResource>> listLessonResources({
    String? teacherUserId,
    String? lessonSessionId,
    String? studentId,
  }) async {
    resourceSessionId = lessonSessionId;
    return [];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ReadSessions implements LessonSessionRepository {
  @override
  Future<List<LessonSession>> listStudentSessions(
    String studentId, {
    required DateTime dateFromUtc,
    required DateTime dateToUtc,
  }) async => [];
  _ReadSessions(this.sessions);
  final List<LessonSession> sessions;
  @override
  Future<List<LessonSession>> listTeacherSessions(String id) async => sessions;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
