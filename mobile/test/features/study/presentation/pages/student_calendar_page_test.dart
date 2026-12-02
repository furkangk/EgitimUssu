// TZ=Europe/Istanbul ile çalıştırılır.
import 'dart:async';

import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:egitim_ussu_mobile/features/scheduling/domain/scheduling_contracts.dart';
import 'package:egitim_ussu_mobile/features/scheduling/presentation/scheduling_format.dart';
import 'package:egitim_ussu_mobile/features/scheduling/presentation/widgets/study_entry_form_sheet.dart';
import 'package:egitim_ussu_mobile/features/students/domain/student_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/pages/student_calendar_page.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:syncfusion_flutter_calendar/calendar.dart';

import '../../../../helpers/fake_auth_repository.dart';
import '../../../../helpers/fake_notification_repository.dart';
import '../../../../helpers/fake_scheduling_repository.dart';

/// Sabit "şimdi": Perşembe 26 Kasım 2026, 09:00 (yerel). Ay ızgarasının son satırı
/// 30 Kasım–6 Aralık'tır (komşu ay günleri içerir).
final DateTime _now = DateTime(2026, 11, 26, 9);

CalendarOccurrence _occ(
  String id, {
  required String source,
  required String subject,
  required DateTime startLocal,
  String? topic,
  String? rule,
  String? location,
  String? colorHex,
  bool completed = false,
  bool conflict = false,
}) => CalendarOccurrence(
  entryId: id,
  source: source,
  subject: subject,
  topic: topic,
  startAtUtc: startLocal.toUtc(),
  endAtUtc: startLocal.add(const Duration(hours: 1)).toUtc(),
  isEditable: source == 'Self',
  recurrenceRule: rule,
  locationLabel: location,
  colorHex: colorHex,
  completed: completed,
  conflictsWithLesson: conflict,
);

final List<CalendarOccurrence> _calendar = <CalendarOccurrence>[
  _occ(
    'teacher-1',
    source: 'Teacher',
    subject: 'Matematik',
    topic: 'Türev',
    startLocal: DateTime(2026, 11, 26, 17),
    rule: 'FREQ=WEEKLY;BYDAY=TU,TH',
    location: 'Online',
  ),
  _occ(
    'own-1',
    source: 'Self',
    subject: 'İngilizce',
    topic: 'Kelime',
    startLocal: DateTime(2026, 11, 26, 20),
    colorHex: '#8B5CF6',
  ),
  _occ(
    'own-2',
    source: 'Self',
    subject: 'Kimya',
    startLocal: DateTime(2026, 11, 27, 15),
  ),
];

Iterable<String> _dayKeys(WidgetTester tester) => tester
    .widgetList(
      find.byWidgetPredicate(
        (Widget w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith('day-'),
      ),
    )
    .map((Widget w) => (w.key! as ValueKey<String>).value);

void main() {
  tearDown(injector.reset);

  Future<({_Scheduling scheduling, List<String> pushed})> pump(
    WidgetTester tester, {
    _Scheduling? scheduling,
    DateTime? now,
  }) async {
    tester.view.physicalSize = const Size(400, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final _Scheduling repo = scheduling ?? _Scheduling();
    injector.registerSingleton<SchedulingRepository>(repo);
    injector.registerSingleton<StudentRepository>(_Students());
    injector.registerSingleton<StudyRepository>(_Study());
    final AuthCubit auth = AuthCubit(
      FakeAuthRepository(
        session: FakeAuthRepository.defaultSession(roles: ['Student']),
      ),
    );
    await auth.restoreSession();
    addTearDown(auth.close);
    final NotificationsCubit notifications = NotificationsCubit(
      FakeNotificationRepository(),
    );
    addTearDown(notifications.close);
    final List<String> pushed = <String>[];
    final GoRouter router = GoRouter(
      routes: <RouteBase>[
        GoRoute(
          path: '/',
          builder: (_, _) => StudentCalendarPage(clock: () => now ?? _now),
          routes: <RouteBase>[
            GoRoute(
              path: 'study/timer',
              builder: (_, GoRouterState state) {
                pushed.add(state.uri.toString());
                return const Scaffold(body: Text('timer'));
              },
            ),
            GoRoute(
              path: 'student/lessons/:id',
              builder: (_, GoRouterState state) {
                pushed.add(state.uri.toString());
                return const Scaffold(body: Text('detail'));
              },
            ),
          ],
        ),
      ],
    );
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthCubit>.value(value: auth),
          BlocProvider<NotificationsCubit>.value(value: notifications),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          locale: const Locale('tr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return (scheduling: repo, pushed: pushed);
  }

  testWidgets('renders D3-A shell', (tester) async {
    await pump(tester);

    expect(find.byType(FloatingActionButton), findsNothing);
    expect(find.byType(SfCalendar), findsNothing);
    expect(find.text('Ders araçları'), findsNothing);
    expect(find.text('Tümü'), findsOneWidget);
    expect(find.text(SchedulingFormat.monthYear(_now)), findsOneWidget);
    expect(find.text('Bugün · Perşembe, 26 Kasım'), findsOneWidget);
    expect(find.text('2 ders'), findsOneWidget);
    expect(find.text('Matematik · Türev'), findsOneWidget);
    expect(find.text('Her hafta Sal, Per · Online'), findsOneWidget);
    expect(find.text('Dersler ve konular'), findsOneWidget);
    expect(find.text('Ödevlerim'), findsOneWidget);
    expect(find.byTooltip('Takvim görünümü'), findsOneWidget);
    expect(find.byTooltip('Liste görünümü'), findsOneWidget);
  });

  testWidgets('tappables expose tap semantics', (tester) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    await pump(tester);

    expect(
      tester.getSemantics(find.byKey(const ValueKey<String>('day-2026-11-27'))),
      isSemantics(
        label: '27 Kasım Cuma, 1 ders',
        isButton: true,
        hasTapAction: true,
        isSelected: false,
      ),
    );
    expect(
      tester.getSemantics(find.byKey(const ValueKey<String>('day-2026-11-26'))),
      isSemantics(
        label: '26 Kasım Perşembe, bugün, 2 ders',
        isSelected: true,
        hasTapAction: true,
      ),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel(RegExp('kendi dersin'))),
      isSemantics(isButton: true, hasTapAction: true, isExpanded: false),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel(RegExp('detayı aç'))),
      isSemantics(isButton: true, hasTapAction: true),
    );
    expect(
      tester.getSemantics(find.text('Kendi').first),
      isSemantics(isButton: true, hasTapAction: true, isSelected: false),
    );
    semantics.dispose();
  });

  testWidgets('own card expands to actions', (tester) async {
    await pump(tester);
    expect(find.text('Başla'), findsNothing);

    await tester.tap(find.text('İngilizce · Kelime'));
    await tester.pumpAndSettle();
    expect(find.text('Başla'), findsOneWidget);
    expect(find.text('Düzenle'), findsOneWidget);
    expect(find.byTooltip('Dersi sil'), findsOneWidget);

    await tester.tap(find.text('İngilizce · Kelime'));
    await tester.pumpAndSettle();
    expect(find.text('Başla'), findsNothing);
    expect(find.text('Düzenle'), findsNothing);
    expect(find.byTooltip('Dersi sil'), findsNothing);
  });

  testWidgets('teacher card opens lesson detail', (tester) async {
    final result = await pump(tester);

    await tester.tap(find.text('Matematik · Türev'));
    await tester.pumpAndSettle();

    expect(find.text('detail'), findsOneWidget);
    expect(result.pushed.single, startsWith('/student/lessons/teacher-1?'));
  });

  testWidgets('Başla opens timer with lesson', (tester) async {
    final result = await pump(tester);

    await tester.tap(find.text('İngilizce · Kelime'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Başla'));
    await tester.pumpAndSettle();

    final Uri uri = Uri.parse(result.pushed.single);
    expect(uri.path, '/study/timer');
    expect(uri.queryParameters, <String, String>{
      'studentId': 'student',
      'subject': 'İngilizce',
      'topic': 'Kelime',
      'lessonId': 'own-1',
    });
  });

  testWidgets('compact shows one week', (tester) async {
    await pump(tester);
    expect(_dayKeys(tester), hasLength(42));

    await tester.tap(find.text('Yalnız bu haftayı göster'));
    await tester.pumpAndSettle();

    expect(_dayKeys(tester).toList(), <String>[
      'day-2026-11-23',
      'day-2026-11-24',
      'day-2026-11-25',
      'day-2026-11-26',
      'day-2026-11-27',
      'day-2026-11-28',
      'day-2026-11-29',
    ]);
    expect(find.text('Tüm ayı göster'), findsOneWidget);
  });

  testWidgets('list mode groups days', (tester) async {
    await pump(tester);

    await tester.tap(find.byTooltip('Liste görünümü'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Bugün · '), findsOneWidget);
    expect(find.text('Yarın · Cuma, 27 Kasım'), findsOneWidget);
    expect(find.text('Kimya'), findsOneWidget);
    expect(_dayKeys(tester), isEmpty);
  });

  testWidgets('add opens form with selected day', (tester) async {
    await pump(tester);

    await tester.tap(find.byKey(const ValueKey<String>('day-2026-11-27')));
    await tester.pumpAndSettle();
    expect(find.text('Cuma, 27 Kasım'), findsOneWidget);
    await tester.tap(find.text("Cuma'ya ders ekle"));
    await tester.pumpAndSettle();

    expect(find.byType(StudyEntryFormSheet), findsOneWidget);
    expect(find.text('Ders ekle'), findsOneWidget);
    // Form tarih alanı "27 Kasım 2026" biçimindedir (gün adı yok).
    expect(find.text('27 Kasım 2026'), findsOneWidget);
  });

  testWidgets('selecting next-month day reloads', (tester) async {
    final result = await pump(tester);
    expect(result.scheduling.ranges, hasLength(1));

    await tester.tap(find.byKey(const ValueKey<String>('day-2026-12-03')));
    await tester.pumpAndSettle();

    expect(result.scheduling.ranges, hasLength(2));
    expect(result.scheduling.ranges.last.start, DateTime(2026, 11, 17).toUtc());
    expect(result.scheduling.ranges.last.end, DateTime(2027, 1, 15).toUtc());
    expect(
      find.text(SchedulingFormat.monthYear(DateTime(2026, 12))),
      findsOneWidget,
    );
    expect(find.text('Perşembe, 3 Aralık'), findsOneWidget);
  });

  testWidgets('edit uses the real series from getLesson', (tester) async {
    final _Scheduling scheduling = _Scheduling(
      series: LessonSchedule(
        id: 'own-1',
        teacherUserId: '',
        studentId: 'student',
        subject: 'İngilizce',
        lessonFormat: 'Self',
        startAtUtc: DateTime(2026, 11, 5, 20).toUtc(),
        endAtUtc: DateTime(2026, 11, 5, 21).toUtc(),
        timeZone: 'Europe/Istanbul',
        recurrenceRule: 'FREQ=WEEKLY;BYDAY=TH;UNTIL=20270131T205900Z',
        reminderOffsetMinutes: 30,
      ),
    );
    await pump(tester, scheduling: scheduling);

    await tester.tap(find.text('İngilizce · Kelime'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Düzenle'));
    await tester.pumpAndSettle();

    expect(scheduling.fetched, <String>['own-1']);
    expect(find.text('Dersi düzenle'), findsOneWidget);
    expect(find.text('5 Kasım 2026'), findsOneWidget);
    expect(find.text('31 Ocak 2027'), findsOneWidget);
  });

  testWidgets('edit of single lesson falls back to occurrence on failure', (
    tester,
  ) async {
    await pump(tester);

    await tester.tap(find.text('İngilizce · Kelime'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Düzenle'));
    await tester.pumpAndSettle();

    expect(find.text('Dersi düzenle'), findsOneWidget);
    expect(find.text('26 Kasım 2026'), findsOneWidget);
  });

  testWidgets('delete confirms, deletes and reloads', (tester) async {
    final result = await pump(tester);

    await tester.tap(find.text('İngilizce · Kelime'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Dersi sil'));
    await tester.pumpAndSettle();
    expect(find.text('Ders silinsin mi?'), findsOneWidget);

    await tester.tap(find.text('Dersi sil'));
    await tester.pumpAndSettle();

    expect(result.scheduling.deleted, <String>['own-1']);
    expect(result.scheduling.ranges, hasLength(2));
  });

  testWidgets('narrow screen with large text lays out without overflow', (
    tester,
  ) async {
    await pump(tester);
    tester.view.physicalSize = const Size(320, 568);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.scrollUntilVisible(
      find.text('İngilizce · Kelime'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('İngilizce · Kelime'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('İngilizce · Kelime'));
    await tester.pumpAndSettle();
    expect(find.text('Başla'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.scrollUntilVisible(
      find.text('Ödevlerim'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(tester.takeException(), isNull);

    await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Liste görünümü'));
    await tester.pumpAndSettle();
    expect(find.text('Yarın · Cuma, 27 Kasım'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('status pills only on own lessons', (tester) async {
    final _Scheduling scheduling = _Scheduling(
      calendar: <CalendarOccurrence>[
        _occ(
          'teacher-done',
          source: 'Teacher',
          subject: 'Matematik',
          startLocal: DateTime(2026, 11, 26, 6),
          completed: true,
        ),
        _occ(
          'own-skipped',
          source: 'Self',
          subject: 'Tarih',
          startLocal: DateTime(2026, 11, 26, 7),
        ),
        _occ(
          'own-done',
          source: 'Self',
          subject: 'Kimya',
          startLocal: DateTime(2026, 11, 26, 8),
          completed: true,
        ),
        _occ(
          'own-conflict',
          source: 'Self',
          subject: 'Fizik',
          startLocal: DateTime(2026, 11, 26, 17, 30),
          conflict: true,
        ),
      ],
    );
    await pump(tester, scheduling: scheduling);

    expect(find.text('4 ders'), findsOneWidget);
    expect(find.text('Çalışıldı'), findsOneWidget);
    expect(find.text('Atlandı'), findsOneWidget);
    expect(find.text('Çakışıyor'), findsOneWidget);
    expect(find.text('Özel dersinle çakışıyor'), findsOneWidget);
  });

  testWidgets('empty day offers add with that day', (tester) async {
    await pump(tester);

    await tester.tap(find.byKey(const ValueKey<String>('day-2026-11-28')));
    await tester.pumpAndSettle();
    expect(find.text('Ders yok'), findsOneWidget);
    expect(find.text('Bu güne ders eklenmemiş.'), findsOneWidget);
    await tester.tap(find.text("Cumartesi'ye ders ekle"));
    await tester.pumpAndSettle();

    expect(find.byType(StudyEntryFormSheet), findsOneWidget);
    expect(find.text('28 Kasım 2026'), findsOneWidget);
  });

  testWidgets('teacher filter hides own lessons', (tester) async {
    await pump(tester);

    await tester.tap(find.text('Öğretmen').first);
    await tester.pumpAndSettle();

    expect(find.text('İngilizce · Kelime'), findsNothing);
    expect(find.text('Matematik · Türev'), findsOneWidget);
    expect(find.text('1 ders'), findsOneWidget);
  });

  testWidgets('quick month switch ignores the stale response', (tester) async {
    final _Scheduling scheduling = _Scheduling();
    await pump(tester, scheduling: scheduling);
    scheduling.hold = true;

    await tester.tap(find.byTooltip('Sonraki ay'));
    await tester.pump();
    await tester.tap(find.byTooltip('Önceki ay'));
    await tester.pump();

    expect(scheduling.ranges, hasLength(3));
    expect(scheduling.ranges.last.start, DateTime(2026, 10, 18).toUtc());
    // Önce yeni (Kasım), sonra eski (Aralık) yanıt gelir; eskisi yok sayılır.
    scheduling.pending[1].complete(_calendar);
    await tester.pump();
    scheduling.pending[0].complete(const <CalendarOccurrence>[]);
    await tester.pumpAndSettle();

    expect(find.text(SchedulingFormat.monthYear(_now)), findsOneWidget);
    expect(find.text('Matematik · Türev'), findsOneWidget);
  });

  testWidgets('list mode at month end continues into next month', (
    tester,
  ) async {
    final _Scheduling scheduling = _Scheduling(
      calendar: <CalendarOccurrence>[
        _occ(
          'own-dec-9',
          source: 'Self',
          subject: 'Biyoloji',
          startLocal: DateTime(2026, 12, 9, 15),
        ),
        _occ(
          'own-dec-12',
          source: 'Self',
          subject: 'Coğrafya',
          startLocal: DateTime(2026, 12, 12, 15),
        ),
      ],
    );
    await pump(tester, scheduling: scheduling, now: DateTime(2026, 11, 28, 9));

    await tester.tap(find.byTooltip('Liste görünümü'));
    await tester.pumpAndSettle();

    expect(find.text('Bugün · Cumartesi, 28 Kasım'), findsOneWidget);
    expect(find.text('Salı, 1 Aralık'), findsOneWidget);
    // Bugün + 13 gün (11 Aralık) dahil; sonrası gösterilmez.
    expect(find.text('Çarşamba, 9 Aralık'), findsOneWidget);
    expect(find.text('Biyoloji'), findsOneWidget);
    expect(find.text('Coğrafya'), findsNothing);
  });

  testWidgets('Bugün keeps list mode and returns to today', (tester) async {
    await pump(tester);

    await tester.tap(find.byTooltip('Liste görünümü'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Sonraki ay'));
    await tester.pumpAndSettle();
    expect(
      find.text(SchedulingFormat.monthYear(DateTime(2026, 12))),
      findsOneWidget,
    );

    await tester.tap(find.text('Bugün'));
    await tester.pumpAndSettle();

    expect(find.text(SchedulingFormat.monthYear(_now)), findsOneWidget);
    expect(_dayKeys(tester), isEmpty);
    expect(find.textContaining('Bugün · '), findsOneWidget);
  });

  testWidgets('edit of recurring lesson stops when getLesson fails', (
    tester,
  ) async {
    final _Scheduling scheduling = _Scheduling(
      calendar: <CalendarOccurrence>[
        _occ(
          'own-weekly',
          source: 'Self',
          subject: 'Fizik',
          startLocal: DateTime(2026, 11, 26, 18),
          rule: 'FREQ=WEEKLY;BYDAY=TH;UNTIL=20270131T205900Z',
        ),
      ],
    );
    await pump(tester, scheduling: scheduling);

    await tester.tap(find.text('Fizik'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Düzenle'));
    await tester.pumpAndSettle();

    expect(scheduling.fetched, <String>['own-weekly']);
    expect(find.byType(StudyEntryFormSheet), findsNothing);
    expect(find.text('Ders bilgisi alınamadı. Tekrar dene.'), findsOneWidget);
  });

  testWidgets('double tap on Düzenle opens one form', (tester) async {
    final _Scheduling scheduling = _Scheduling(
      series: LessonSchedule(
        id: 'own-1',
        teacherUserId: '',
        studentId: 'student',
        subject: 'İngilizce',
        lessonFormat: 'Self',
        startAtUtc: DateTime(2026, 11, 26, 20).toUtc(),
        endAtUtc: DateTime(2026, 11, 26, 21).toUtc(),
        timeZone: 'Europe/Istanbul',
      ),
    );
    await pump(tester, scheduling: scheduling);
    scheduling.holdLesson = Completer<void>();

    await tester.tap(find.text('İngilizce · Kelime'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Düzenle'));
    await tester.pump();
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    await tester.tap(find.text('Düzenle'));
    await tester.pump();

    scheduling.holdLesson!.complete();
    await tester.pumpAndSettle();

    expect(scheduling.fetched, <String>['own-1']);
    expect(
      find.byType(StudyEntryFormSheet, skipOffstage: false),
      findsOneWidget,
    );
  });

  testWidgets('delete failure shows a generic error', (tester) async {
    final _Scheduling scheduling = _Scheduling()..deleteError = StateError('x');
    await pump(tester, scheduling: scheduling);

    await tester.tap(find.text('İngilizce · Kelime'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Dersi sil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dersi sil'));
    await tester.pumpAndSettle();

    expect(find.text('Ders silinemedi. Tekrar dene.'), findsOneWidget);
    expect(scheduling.ranges, hasLength(1));
  });
}

class _Scheduling extends FakeSchedulingRepository {
  _Scheduling({this.series, List<CalendarOccurrence>? calendar})
    : super(studentCalendar: calendar ?? _calendar);

  final LessonSchedule? series;

  /// `true` iken yanıtlar [pending] tamamlanana dek bekler.
  bool hold = false;
  final List<Completer<List<CalendarOccurrence>>> pending =
      <Completer<List<CalendarOccurrence>>>[];
  final List<({DateTime start, DateTime end})> ranges =
      <({DateTime start, DateTime end})>[];
  final List<String> fetched = <String>[];
  final List<String> deleted = <String>[];

  /// Doluysa `getLesson` bu tamamlanana dek bekler.
  Completer<void>? holdLesson;

  /// Doluysa `deleteStudyEntry` bu hatayı fırlatır.
  Object? deleteError;

  @override
  Future<List<CalendarOccurrence>> getStudentCalendar({
    required String studentId,
    required DateTime startAtUtc,
    required DateTime endAtUtc,
  }) async {
    ranges.add((start: startAtUtc, end: endAtUtc));
    if (hold) {
      final Completer<List<CalendarOccurrence>> completer =
          Completer<List<CalendarOccurrence>>();
      pending.add(completer);
      return completer.future;
    }
    return studentCalendar;
  }

  @override
  Future<LessonSchedule> getLesson(String lessonId) async {
    fetched.add(lessonId);
    final Completer<void>? gate = holdLesson;
    if (gate != null) await gate.future;
    final LessonSchedule? value = series;
    if (value == null) throw UnimplementedError();
    return value;
  }

  @override
  Future<void> deleteStudyEntry(String entryId) async {
    deleted.add(entryId);
    final Object? error = deleteError;
    if (error != null) throw error;
  }
}

class _Students implements StudentRepository {
  @override
  Future<StudentProfile?> getByUser(String userId) async =>
      const StudentProfile(
        id: 'student',
        fullName: 'Öğrenci',
        gradeLevel: '10',
        origin: 'SelfRegistered',
        subjects: [],
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Study implements StudyRepository {
  @override
  Future<List<SubjectCatalog>> listSubjects(String studentId) async =>
      const <SubjectCatalog>[];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
