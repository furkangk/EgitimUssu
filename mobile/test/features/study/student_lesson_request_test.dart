import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:egitim_ussu_mobile/core/config/app_config.dart';
import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_client.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/features/assignments/domain/assignment_contracts.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/lesson_sessions/data/repositories/lesson_session_repository_impl.dart';
import 'package:egitim_ussu_mobile/features/lesson_sessions/domain/lesson_occurrence_session.dart';
import 'package:egitim_ussu_mobile/features/lesson_sessions/domain/lesson_session_contracts.dart';
import 'package:egitim_ussu_mobile/features/scheduling/data/models/schedule_action_models.dart';
import 'package:egitim_ussu_mobile/features/scheduling/data/models/study_schedule_models.dart';
import 'package:egitim_ussu_mobile/features/scheduling/data/repositories/scheduling_repository_impl.dart';
import 'package:egitim_ussu_mobile/features/scheduling/domain/scheduling_contracts.dart';
import 'package:egitim_ussu_mobile/features/scheduling/presentation/cubit/student_lesson_requests_cubit.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/pages/student_lesson_detail_page.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';
import '../../helpers/fake_scheduling_repository.dart';
import '../../helpers/screen_audit_fixture.dart';

class RequestFake extends FakeSchedulingRepository {
  int writes = 0, reads = 0;
  DateTime? sentKey;
  LessonChangeRequestKind? sentKind;
  Completer<void>? pending;
  ApiException? failure;
  List<LessonChangeRequest> items = [];
  @override
  Future<List<LessonChangeRequest>> listStudentChangeRequests(String id) async {
    reads++;
    return items;
  }

  @override
  Future<LessonChangeRequest> createChangeRequest({
    required String studentId,
    required String lessonScheduleId,
    required DateTime occurrenceStartAtUtc,
    required LessonChangeRequestKind kind,
    required String reason,
    DateTime? proposedStartAtUtc,
    DateTime? proposedEndAtUtc,
  }) async {
    writes++;
    sentKey = occurrenceStartAtUtc;
    sentKind = kind;
    await pending?.future;
    final row = LessonChangeRequest(
      id: 'r',
      lessonScheduleId: lessonScheduleId,
      studentId: studentId,
      reason: reason,
      kind: kind,
      status: 'Pending',
      occurrenceStartAtUtc: occurrenceStartAtUtc,
    );
    items = [row];
    if (failure != null) throw failure!;
    return row;
  }
}

void main() {
  widgetTests();
  repositoryTests();
  test(
    'calendar and request decode preserve original moved key and cancel kind',
    () {
      final original = DateTime.utc(2026, 11, 20, 10),
          moved = original.add(const Duration(hours: 3));
      final calendar = CalendarOccurrenceModel.fromJson({
        'entryId': 'l',
        'source': 'Teacher',
        'subject': 'Math',
        'startAtUtc': moved.toIso8601String(),
        'endAtUtc': moved.add(const Duration(hours: 1)).toIso8601String(),
        'occurrenceStartAtUtc': original.toIso8601String(),
      });
      expect(calendar.occurrenceKeyUtc, original);
      expect(
        changeRequestFromJson({
          'id': 'r',
          'lessonScheduleId': 'l',
          'studentId': 's',
          'reason': 'exam',
          'status': 'Pending',
          'kind': 'Cancel',
        }).kind,
        LessonChangeRequestKind.cancel,
      );
    },
  );
  test(
    'student cancel uses original key, single flight and persisted GET after conflict',
    () async {
      final repo = RequestFake()
        ..pending = Completer<void>()
        ..failure = const ApiException(
          message: 'already pending',
          statusCode: 409,
        );
      final cubit = StudentLessonRequestsCubit(repo);
      addTearDown(cubit.close);
      await cubit.load('s');
      final key = DateTime.utc(2026, 11, 20, 10);
      final first = cubit.submit(
        studentId: 's',
        lessonId: 'series',
        occurrenceStartAtUtc: key,
        kind: LessonChangeRequestKind.cancel,
        reason: 'exam',
      );
      expect(
        await cubit.submit(
          studentId: 's',
          lessonId: 'series',
          occurrenceStartAtUtc: key,
          kind: LessonChangeRequestKind.cancel,
          reason: 'exam',
        ),
        false,
      );
      expect(repo.writes, 1);
      expect(repo.sentKey, key);
      expect(repo.sentKind, LessonChangeRequestKind.cancel);
      repo.pending!.complete();
      expect(await first, false);
      expect(repo.reads, 2);
      expect(cubit.state.items.single.status, 'Pending');
      expect(cubit.state.error, 'already pending');
      expect(cubit.state.saving, false);
    },
  );
  test(
    'session lookup requires student schedule teacher and original occurrence together',
    () {
      final key = DateTime.utc(2026, 11, 20, 10);
      LessonSession row(
        String id, {
        String student = 's',
        String teacher = 't',
        String schedule = 'series',
        DateTime? occurrence,
      }) => LessonSession(
        id: id,
        studentId: student,
        teacherUserId: teacher,
        lessonScheduleId: schedule,
        subject: 'Math',
        status: 'Planned',
        occurrenceStartAtUtc: occurrence ?? key,
        plannedStartAtUtc: key.add(const Duration(hours: 3)),
      );
      final rows = [
        row('other-student', student: 'x'),
        row('other-teacher', teacher: 'x'),
        row('other-week', occurrence: key.add(const Duration(days: 7))),
        row('schedule-not-session', schedule: 'x'),
        row('actual-session'),
      ];
      expect(
        findOccurrenceSession(
          rows,
          studentId: 's',
          teacherUserId: 't',
          lessonScheduleId: 'series',
          occurrenceStartAtUtc: key,
        )!.id,
        'actual-session',
      );
      expect(
        findOccurrenceSession(
          rows,
          studentId: 's',
          teacherUserId: 't',
          lessonScheduleId: 'series',
          occurrenceStartAtUtc: key.add(const Duration(days: 14)),
        ),
        isNull,
      );
    },
  );
}

class RequestAdapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    requests.add(o);
    final row = {
      'id': 'r',
      'lessonScheduleId': 'series',
      'studentId': 's',
      'reason': 'exam',
      'status': 'Pending',
      'kind': 'Cancel',
    };
    final body = o.path == '/api/lesson-sessions'
        ? <Object>[]
        : o.method == 'GET'
        ? [row]
        : row;
    return ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void repositoryTests() {
  test(
    'student request and read-only sessions use actual endpoints with original key and idempotency',
    () async {
      final adapter = RequestAdapter();
      final dio = Dio(BaseOptions(baseUrl: 'https://test'))
        ..httpClientAdapter = adapter;
      final api = ApiClient(dio: dio, tokenStorage: InMemoryTokenStorage());
      addTearDown(api.dispose);
      const config = AppConfig(
        apiBaseUrl: 'https://test',
        appEnvironment: 'test',
        useMockFallback: false,
        mockFallbackFeatures: {},
      );
      final repo = SchedulingRepositoryImpl(
        apiClient: api,
        config: config,
        localCache: InMemoryLocalCache(),
      );
      final key = DateTime.utc(2026, 11, 20, 10);
      final result = await repo.createChangeRequest(
        studentId: 's',
        lessonScheduleId: 'series',
        occurrenceStartAtUtc: key,
        kind: LessonChangeRequestKind.cancel,
        reason: 'exam',
      );
      expect(result.kind, LessonChangeRequestKind.cancel);
      expect(
        adapter.requests.last.path,
        '/api/scheduling/students/s/lesson-requests',
      );
      expect(adapter.requests.last.data['kind'], 2);
      expect(
        adapter.requests.last.data['occurrenceStartAtUtc'],
        key.toIso8601String(),
      );
      expect(adapter.requests.last.data['proposedStartAtUtc'], isNull);
      expect(adapter.requests.last.headers['Idempotency-Key'], isNotEmpty);
      expect((await repo.listStudentChangeRequests('s')).single.id, 'r');
      await repo.acceptChangeRequest('r', isChargeable: true);
      expect(adapter.requests.last.data['isChargeable'], true);
      final sessions = LessonSessionRepositoryImpl(
        apiClient: api,
        config: config,
      );
      await sessions.listStudentSessions(
        's',
        dateFromUtc: key,
        dateToUtc: key.add(const Duration(days: 1)),
      );
      expect(adapter.requests.last.method, 'GET');
      expect(adapter.requests.last.path, '/api/lesson-sessions');
      expect(adapter.requests.last.queryParameters['studentId'], 's');
    },
  );
}

class SelectedRequestFake extends RequestFake {
  SelectedRequestFake(this.lesson, this.occurrence);
  final LessonSchedule lesson;
  final CalendarOccurrence occurrence;
  @override
  Future<LessonSchedule> getLesson(String id) async => lesson;
  @override
  Future<List<CalendarOccurrence>> getStudentCalendar({
    required String studentId,
    required DateTime startAtUtc,
    required DateTime endAtUtc,
  }) async => [occurrence];
}

class ReadOnlySessions implements LessonSessionRepository {
  ReadOnlySessions(this.session);
  final LessonSession session;
  int reads = 0;
  @override
  Future<List<LessonSession>> listStudentSessions(
    String studentId, {
    required DateTime dateFromUtc,
    required DateTime dateToUtc,
  }) async {
    reads++;
    return [session];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class StudentResources implements AssignmentRepository {
  final sessionIds = <String?>[];
  @override
  Future<List<AssignmentItem>> listByStudent(String id) async => [];
  @override
  Future<List<LessonResource>> listLessonResources({
    String? teacherUserId,
    String? studentId,
    String? lessonSessionId,
  }) async {
    sessionIds.add(lessonSessionId);
    return [];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void widgetTests() {
  for (final locale in ['tr', 'en']) {
    testWidgets(
      'selected moved occurrence requests original and reads actual session $locale',
      (tester) async {
        final original = DateTime.now().toUtc().add(const Duration(days: 7));
        final moved = original.add(const Duration(hours: 3));
        final lesson = LessonSchedule(
          id: 'series',
          teacherUserId: 'teacher',
          studentId: 'student',
          subject: 'Math',
          lessonFormat: 'Online',
          startAtUtc: original.subtract(const Duration(days: 7)),
          endAtUtc: original
              .subtract(const Duration(days: 7))
              .add(const Duration(hours: 1)),
          timeZone: 'Europe/Istanbul',
          recurrenceRule: 'FREQ=WEEKLY;COUNT=3',
        );
        final occurrence = CalendarOccurrence(
          entryId: 'series',
          source: 'Teacher',
          subject: 'Math',
          startAtUtc: moved,
          endAtUtc: moved.add(const Duration(hours: 1)),
          occurrenceStartAtUtc: original,
          isEditable: false,
        );
        final repo = SelectedRequestFake(lesson, occurrence);
        final resources = StudentResources();
        final sessions = ReadOnlySessions(
          LessonSession(
            id: 'actual-session',
            lessonScheduleId: 'series',
            teacherUserId: 'teacher',
            studentId: 'student',
            subject: 'Math',
            status: 'Planned',
            occurrenceStartAtUtc: original,
            plannedStartAtUtc: moved,
          ),
        );
        final authRepo = registerAuditRepositories(
          'Student',
          assignments: resources,
          sessions: sessions,
        );
        addTearDown(injector.reset);
        await injector.unregister<SchedulingRepository>();
        injector.registerSingleton<SchedulingRepository>(repo);
        final auth = AuthCubit(authRepo);
        await auth.restoreSession();
        addTearDown(auth.close);
        await tester.pumpWidget(
          BlocProvider.value(
            value: auth,
            child: MaterialApp(
              locale: Locale(locale),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: StudentLessonDetailPage(
                lessonId: 'series',
                occurrenceStartAtUtc: original,
                displayStartAtUtc: moved,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        // D2b: talep özet kartın ⋯ düğmesinden, tür seçimiyle açılır.
        final action = find.widgetWithIcon(
          IconButton,
          Icons.more_horiz_rounded,
        );
        expect(
          tester.widget<IconButton>(action).tooltip,
          locale == 'tr' ? 'Ertele veya iptal et' : 'Reschedule or cancel',
        );
        await tester.tap(action);
        await tester.pumpAndSettle();
        await tester.tap(
          find.text(locale == 'tr' ? 'İptal talebi' : 'Cancellation request'),
        );
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextFormField), 'Exam');
        await tester.tap(
          find.widgetWithText(
            FilledButton,
            locale == 'tr' ? 'Talebi gönder' : 'Send request',
          ),
        );
        await tester.pumpAndSettle();
        expect(repo.sentKey, original);
        expect(repo.sentKind, LessonChangeRequestKind.cancel);
        expect(repo.writes, 1);
        expect(sessions.reads, 2);
        // Bekleyen talep varken ⋯ pasif, durum bandı görünür.
        expect(tester.widget<IconButton>(action).onPressed, isNull);
        expect(
          find.text(
            locale == 'tr'
                ? 'Öğretmen yanıtı bekleniyor'
                : AppLocalizations.of(
                    tester.element(action),
                  ).p21request_pending,
          ),
          findsOneWidget,
        );
        final resourcesTab = find.text(
          locale == 'tr' ? 'Kaynaklar' : 'Resources',
        );
        await tester.ensureVisible(resourcesTab);
        await tester.tap(resourcesTab);
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text(locale == 'tr' ? 'Ders kaynakları' : 'Lesson resources'),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(resources.sessionIds, everyElement('actual-session'));
        expect(resources.sessionIds, isNotEmpty);
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'legacy recurring link requires occurrence selection before request or resources',
    (tester) async {
      final original = DateTime.now().toUtc().add(const Duration(days: 7));
      final lesson = LessonSchedule(
        id: 'series',
        teacherUserId: 'teacher',
        studentId: 'student',
        subject: 'Math',
        lessonFormat: 'Online',
        startAtUtc: original,
        endAtUtc: original.add(const Duration(hours: 1)),
        timeZone: 'Europe/Istanbul',
        recurrenceRule: 'FREQ=WEEKLY',
      );
      final repo = SelectedRequestFake(
        lesson,
        CalendarOccurrence(
          entryId: 'series',
          source: 'Teacher',
          subject: 'Math',
          startAtUtc: original,
          endAtUtc: original.add(const Duration(hours: 1)),
          isEditable: false,
        ),
      );
      final resources = StudentResources();
      final authRepo = registerAuditRepositories(
        'Student',
        assignments: resources,
      );
      addTearDown(injector.reset);
      await injector.unregister<SchedulingRepository>();
      injector.registerSingleton<SchedulingRepository>(repo);
      final auth = AuthCubit(authRepo);
      await auth.restoreSession();
      addTearDown(auth.close);
      await tester.pumpWidget(
        BlocProvider.value(
          value: auth,
          child: MaterialApp(
            locale: const Locale('tr'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const StudentLessonDetailPage(lessonId: 'series'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Takvimden seç'), findsOneWidget);
      expect(find.widgetWithText(OutlinedButton, 'İptal talebi'), findsNothing);
      expect(resources.sessionIds, isEmpty);
    },
  );
}
