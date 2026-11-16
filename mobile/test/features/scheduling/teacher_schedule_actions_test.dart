import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:egitim_ussu_mobile/core/config/app_config.dart';
import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_client.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/features/lesson_sessions/presentation/pages/lesson_detail_page.dart';
import 'package:egitim_ussu_mobile/features/scheduling/data/repositories/scheduling_repository_impl.dart';
import 'package:egitim_ussu_mobile/features/scheduling/domain/scheduling_contracts.dart';
import 'package:egitim_ussu_mobile/features/scheduling/presentation/widgets/reschedule_lesson_sheet.dart';
import 'package:egitim_ussu_mobile/features/scheduling/presentation/widgets/time_off_sheet.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';
import '../../helpers/fake_scheduling_repository.dart';

class Adapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  dynamic response = {};
  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? s,
    Future<void>? c,
  ) async {
    requests.add(o);
    return ResponseBody.fromString(
      jsonEncode(response),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class ConflictingSchedule extends FakeSchedulingRepository {
  ConflictingSchedule(this.code);
  final String code;
  final overrides = <bool>[];
  @override
  Future<LessonSchedule> rescheduleLesson({
    required LessonSchedule lesson,
    required OccurrenceScope scope,
    required DateTime newStartAtUtc,
    required DateTime newEndAtUtc,
    String? note,
    bool allowTimeOffOverride = false,
  }) async {
    overrides.add(allowTimeOffOverride);
    if (!allowTimeOffOverride) {
      throw ApiException(code: code, message: 'Conflict', statusCode: 409);
    }
    return lesson;
  }
}

class TimeOffRepository extends FakeSchedulingRepository {
  TimeOffBlock? saved;
  @override
  Future<CreatedTimeOff> createTimeOff(
    String teacher,
    TimeOffBlock block,
  ) async {
    saved = block;
    return CreatedTimeOff(block, [
      LessonSchedule(
        id: 'existing',
        teacherUserId: teacher,
        studentId: 's',
        subject: 'Matematik',
        lessonFormat: 'Online',
        startAtUtc: block.startAtUtc,
        endAtUtc: block.endAtUtc,
        timeZone: 'Europe/Istanbul',
      ),
    ]);
  }
}

void main() {
  late Adapter adapter;
  late SchedulingRepositoryImpl repo;
  late ApiClient api;
  setUp(() {
    adapter = Adapter();
    final dio = Dio(BaseOptions(baseUrl: 'https://test'))
      ..httpClientAdapter = adapter;
    api = ApiClient(dio: dio, tokenStorage: InMemoryTokenStorage());
    repo = SchedulingRepositoryImpl(
      apiClient: api,
      config: const AppConfig(
        apiBaseUrl: 'https://test',
        appEnvironment: 'test',
        useMockFallback: false,
        mockFallbackFeatures: {},
      ),
      localCache: InMemoryLocalCache(),
    );
  });
  tearDown(() => api.dispose());
  final original = DateTime.utc(2026, 11, 20, 10),
      moved = DateTime.utc(2026, 11, 21, 12);
  final lesson = LessonSchedule(
    id: 'series',
    teacherUserId: 't',
    studentId: 's',
    subject: 'Math',
    lessonFormat: 'Online',
    startAtUtc: moved,
    endAtUtc: moved.add(const Duration(hours: 1)),
    timeZone: 'Europe/Istanbul',
    recurrenceRule: 'FREQ=WEEKLY',
    occurrenceStartAtUtc: original,
  );
  for (final scope in OccurrenceScope.values) {
    test(
      'reschedule ${scope.name} sends original occurrence and explicit override only',
      () async {
        adapter.response = {
          'id': 'new-series',
          'teacherUserId': 't',
          'studentId': 's',
          'subject': 'Math',
          'lessonFormat': 'Online',
          'startAtUtc': moved.toIso8601String(),
          'endAtUtc': moved.add(const Duration(hours: 1)).toIso8601String(),
          'timeZone': 'Europe/Istanbul',
        };
        final result = await repo.rescheduleLesson(
          lesson: lesson,
          scope: scope,
          newStartAtUtc: moved,
          newEndAtUtc: moved.add(const Duration(hours: 1)),
        );
        expect(result.id, 'new-series');
        final request = adapter.requests.single;
        expect(request.path, '/api/scheduling/lessons/series/reschedule');
        expect(
          request.data['occurrenceStartAtUtc'],
          original.toIso8601String(),
        );
        expect(request.data['scope'], scope.apiValue);
        expect(request.data['allowTimeOffOverride'], false);
        expect(request.headers['Idempotency-Key'], isNotEmpty);
      },
    );
  }
  test(
    'time off preserves returned conflicting occurrences and actual list',
    () async {
      final block = {
        'id': 'block',
        'title': 'Holiday',
        'type': 'Holiday',
        'isAllDay': true,
        'startAtUtc': original.toIso8601String(),
        'endAtUtc': moved.toIso8601String(),
      };
      adapter.response = {
        'block': block,
        'conflictingLessons': [
          {
            'id': 'series',
            'startAtUtc': original.toIso8601String(),
            'endAtUtc': moved.toIso8601String(),
            'occurrenceStartAtUtc': original.toIso8601String(),
          },
        ],
      };
      final result = await repo.createTimeOff(
        't',
        TimeOffBlock(
          id: '',
          title: 'Holiday',
          startAtUtc: original,
          endAtUtc: moved,
          isAllDay: true,
        ),
      );
      expect(result.conflictingLessons.single.occurrenceKeyUtc, original);
      expect(adapter.requests.single.data['isAllDay'], true);
      adapter.response = [block];
      expect((await repo.listTimeOff('t', original, moved)).single.id, 'block');
      adapter.response = {};
      await repo.deleteTimeOff('t', 'block');
      expect(adapter.requests.last.method, 'DELETE');
    },
  );
  for (final code in [
    'scheduling.teacher_conflict',
    'scheduling.time_off_conflict',
  ]) {
    testWidgets('override offered only for time off: $code', (tester) async {
      final fake = ConflictingSchedule(code);
      injector.registerSingleton<SchedulingRepository>(fake);
      addTearDown(injector.reset);
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('tr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: RescheduleLessonSheet(
              lesson: lesson,
              scope: OccurrenceScope.single,
            ),
          ),
        ),
      );
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();
      expect(fake.overrides, [false]);
      if (code.contains('time_off')) {
        expect(find.text('Tatil bloğuna rağmen ertele?'), findsOneWidget);
        await tester.tap(find.text('Devam et'));
        await tester.pumpAndSettle();
        expect(fake.overrides, [false, true]);
      } else {
        expect(find.text('Tatil bloğuna rağmen ertele?'), findsNothing);
        expect(find.text('Conflict'), findsOneWidget);
      }
    });
  }
  test(
    'meeting URI validates scheme and surfaces launcher rejection',
    () async {
      var calls = 0;
      Future<bool> launch(Uri u) async {
        calls++;
        return false;
      }

      expect(
        await openLessonMeeting('javascript:alert(1)', launcher: launch),
        false,
      );
      expect(
        await openLessonMeeting(
          'https://user:pass@example.com',
          launcher: launch,
        ),
        false,
      );
      expect(calls, 0);
      expect(
        await openLessonMeeting(
          'https://meet.example.com/room',
          launcher: launch,
        ),
        false,
      );
      expect(calls, 1);
      expect(
        await openLessonMeeting(
          'https://meet.example.com/room',
          launcher: (_) async => true,
        ),
        true,
      );
      expect(
        await openLessonMeeting(
          'https://meet.example.com/room',
          launcher: (_) async => throw Exception(),
        ),
        false,
      );
    },
  );
  for (final language in ['tr', 'en']) {
    testWidgets(
      'time off form narrow $language preserves midnight boundaries and conflicts',
      (tester) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final fake = TimeOffRepository();
        injector.registerSingleton<SchedulingRepository>(fake);
        addTearDown(injector.reset);
        await tester.pumpWidget(
          MaterialApp(
            locale: Locale(language),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: TimeOffSheet(
                teacher: 't',
                initialDate: DateTime(2026, 11, 20, 15),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextFormField), 'Holiday');
        final save = find.text(language == 'tr' ? 'Kaydet' : 'Save');
        await tester.ensureVisible(save);
        await tester.tap(save);
        await tester.pumpAndSettle();
        expect(fake.saved!.startAtUtc.toLocal(), DateTime(2026, 11, 20));
        expect(fake.saved!.endAtUtc.toLocal(), DateTime(2026, 11, 21));
        await tester.scrollUntilVisible(
          find.text('Matematik'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Matematik'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
