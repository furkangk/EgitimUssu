import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/theme/app_theme.dart';
import 'package:egitim_ussu_mobile/features/assignments/presentation/pages/student_assignments_page.dart'
    show StudentAssignmentArgs;
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/scheduling/domain/scheduling_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/pages/student_lesson_detail_page.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/fake_scheduling_repository.dart';
import '../../helpers/screen_audit_fixture.dart';

class _OneLesson extends FakeSchedulingRepository {
  _OneLesson(this.lesson);
  final LessonSchedule lesson;
  @override
  Future<LessonSchedule> getLesson(String id) async => lesson;
  @override
  Future<List<CalendarOccurrence>> getStudentCalendar({
    required String studentId,
    required DateTime startAtUtc,
    required DateTime endAtUtc,
  }) async => [
    CalendarOccurrence(
      entryId: lesson.id,
      source: lesson.teacherUserId.isEmpty ? 'Own' : 'Teacher',
      subject: lesson.subject,
      startAtUtc: lesson.startAtUtc,
      endAtUtc: lesson.endAtUtc,
      occurrenceStartAtUtc: lesson.startAtUtc,
      completed: lesson.status == 'Completed',
      isEditable: lesson.teacherUserId.isEmpty,
    ),
  ];
}

LessonSchedule _lesson({
  String teacher = 'teacher',
  String format = 'Online',
  String status = 'Planned',
  String? meetingUrl = 'https://meet.example.com/abc',
  String? location,
  Duration startsIn = const Duration(hours: 2, minutes: 15, seconds: 30),
}) {
  final start = DateTime.now().toUtc().add(startsIn);
  return LessonSchedule(
    id: 'lesson-1',
    teacherUserId: teacher,
    studentId: 'student',
    subject: 'Matematik',
    lessonFormat: format,
    startAtUtc: start,
    endAtUtc: start.add(const Duration(hours: 1)),
    timeZone: 'Europe/Istanbul',
    status: status,
    meetingUrl: meetingUrl,
    locationLabel: location,
  );
}

Future<void> _pump(
  WidgetTester tester,
  LessonSchedule lesson, {
  Size? size,
  double scale = 1,
  String locale = 'tr',
}) async {
  if (size != null) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }
  final authRepo = registerAuditRepositories('Student');
  addTearDown(injector.reset);
  await injector.unregister<SchedulingRepository>();
  injector.registerSingleton<SchedulingRepository>(_OneLesson(lesson));
  final auth = AuthCubit(authRepo);
  await auth.restoreSession();
  addTearDown(auth.close);
  Widget echo(GoRouterState s) => Scaffold(
    body: Text(
      s.extra is StudentAssignmentArgs
          ? 'route:${s.uri} extra:${(s.extra! as StudentAssignmentArgs).item.title}'
          : 'route:${s.uri}',
    ),
  );
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => StudentLessonDetailPage(
          lessonId: lesson.id,
          occurrenceStartAtUtc: lesson.startAtUtc,
        ),
      ),
      GoRoute(path: '/study/test', builder: (_, s) => echo(s)),
      GoRoute(path: '/study/timer', builder: (_, s) => echo(s)),
      GoRoute(path: '/study/notes', builder: (_, s) => echo(s)),
      GoRoute(path: '/study/catalog', builder: (_, s) => echo(s)),
      GoRoute(path: '/student/assignments', builder: (_, s) => echo(s)),
      GoRoute(
        path: '/student/assignments/:assignmentId',
        builder: (_, s) => echo(s),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    BlocProvider.value(
      value: auth,
      child: MaterialApp.router(
        routerConfig: router,
        theme: AppTheme.lightTheme,
        locale: Locale(locale),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'online öğretmen dersi: geri sayımlı Katıl, Mesaj, ⋯ ve kısayollar',
    (tester) async {
      await _pump(tester, _lesson());
      expect(find.text('Katıl · 2 sa 15 dk'), findsOneWidget);
      expect(find.text('Mesaj'), findsOneWidget);
      expect(find.byTooltip('Ertele veya iptal et'), findsOneWidget);
      for (final label in ['Çalış', 'Not ekle', 'Testler', 'Konular']) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.text('Kaynaklar'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Testler kısayolu formu ders ve Konu testi ile açar', (
    tester,
  ) async {
    await _pump(tester, _lesson());
    await tester.tap(find.text('Testler'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'route:/study/test?studentId=student&subject=Matematik&type=Topic',
      ),
      findsOneWidget,
    );
  });

  testWidgets('Çalış kısayolu kronometreyi ders ve plan bağıyla açar', (
    tester,
  ) async {
    await _pump(tester, _lesson());
    await tester.tap(find.text('Çalış'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'route:/study/timer?studentId=student&subject=Matematik&lessonId=lesson-1',
      ),
      findsOneWidget,
    );
  });

  testWidgets('yüz yüze ders: konum satırı ve Haritada aç, Katıl yok', (
    tester,
  ) async {
    await _pump(
      tester,
      _lesson(
        format: 'InPerson',
        meetingUrl: null,
        location: 'Moda Cad. No:12, Kadıköy',
      ),
    );
    expect(find.text('Haritada aç'), findsOneWidget);
    expect(find.text('Moda Cad. No:12, Kadıköy'), findsOneWidget);
    expect(find.textContaining('Katıl'), findsNothing);
  });

  testWidgets('tamamlanan ders: durum hapı, talep ⋯ yok', (tester) async {
    await _pump(
      tester,
      _lesson(status: 'Completed', startsIn: const Duration(hours: -3)),
    );
    expect(find.text('Ders tamamlandı'), findsOneWidget);
    expect(find.byTooltip('Ertele veya iptal et'), findsNothing);
    expect(find.textContaining('Katıl'), findsNothing);
  });

  testWidgets(
    'kendi dersi: Mesaj, ⋯ ve Kaynaklar sekmesi yok; kısayollar var',
    (tester) async {
      await _pump(tester, _lesson(teacher: '', meetingUrl: null));
      expect(find.text('Mesaj'), findsNothing);
      expect(find.byTooltip('Ertele veya iptal et'), findsNothing);
      expect(find.text('Kaynaklar'), findsNothing);
      expect(find.text('Testler'), findsOneWidget);
    },
  );

  testWidgets('Notlarım sekmesi yalnız bu dersin notlarını listeler', (
    tester,
  ) async {
    // Fixture notu "Matematik ve Geometri" dersine ait; bu ders "Matematik".
    await _pump(tester, _lesson());
    await tester.tap(find.text('Notlarım'));
    await tester.pumpAndSettle();
    expect(find.text('Üçgenlerde benzerlik kuralları'), findsNothing);
    expect(find.text('Bu branş için not eklemedin.'), findsOneWidget);
    expect(find.text('Tüm notlarım'), findsOneWidget);
  });

  testWidgets('aynı ders adındaki not Notlarım sekmesinde görünür', (
    tester,
  ) async {
    final base = _lesson();
    await _pump(
      tester,
      LessonSchedule(
        id: base.id,
        teacherUserId: base.teacherUserId,
        studentId: base.studentId,
        subject: auditSubject,
        lessonFormat: base.lessonFormat,
        startAtUtc: base.startAtUtc,
        endAtUtc: base.endAtUtc,
        timeZone: base.timeZone,
        meetingUrl: base.meetingUrl,
      ),
    );
    await tester.tap(find.text('Notlarım'));
    await tester.pumpAndSettle();
    expect(find.text('Üçgenlerde benzerlik kuralları'), findsOneWidget);
  });

  testWidgets('Not ekle kısayolu not editörünü ders dolu açacak rotaya gider', (
    tester,
  ) async {
    await _pump(tester, _lesson());
    await tester.tap(find.text('Not ekle'));
    await tester.pumpAndSettle();
    expect(
      find.text('route:/study/notes?studentId=student&subject=Matematik&new=1'),
      findsOneWidget,
    );
  });

  testWidgets('Ödevler sekmesindeki satır o ödevin tam sayfa detayını açar', (
    tester,
  ) async {
    await _pump(tester, _lesson());
    await tester.tap(find.text('Geometri: Üçgenler ve benzerlik'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'route:/student/assignments/assignment '
        'extra:Geometri: Üçgenler ve benzerlik',
      ),
      findsOneWidget,
    );
  });

  for (final locale in ['tr', 'en']) {
    testWidgets(
      'küçük ekran 320×568 @1.5 $locale: özet kart ve sekmeler taşmaz',
      (tester) async {
        await _pump(
          tester,
          _lesson(location: 'Moda Cad. No:12, Kadıköy'),
          size: const Size(320, 568),
          scale: 1.5,
          locale: locale,
        );
        expect(tester.takeException(), isNull);
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -600));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  }
}
