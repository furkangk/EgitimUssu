import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/features/assignments/domain/assignment_contracts.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:egitim_ussu_mobile/features/scheduling/domain/scheduling_contracts.dart';
import 'package:egitim_ussu_mobile/features/students/domain/student_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/pages/student_home_page.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_notification_repository.dart';
import '../../helpers/fake_scheduling_repository.dart';

void main() {
  tearDown(injector.reset);

  Future<List<String>> pump(
    WidgetTester tester, {
    int goal = 40,
    bool weeklyFails = false,
    bool assignmentsFail = false,
    List<LessonSchedule> lessons = const <LessonSchedule>[],
  }) async {
    tester.view.physicalSize = const Size(1000, 8000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    injector.registerSingleton<StudentRepository>(_Students());
    injector.registerSingleton<StudyRepository>(
      _Study(goal: goal, weeklyFails: weeklyFails),
    );
    injector.registerSingleton<SchedulingRepository>(
      FakeSchedulingRepository(studentLessons: lessons),
    );
    injector.registerSingleton<AssignmentRepository>(
      _Assignments(fail: assignmentsFail),
    );
    final auth = AuthCubit(
      FakeAuthRepository(
        session: FakeAuthRepository.defaultSession(roles: ['Student']),
      ),
    );
    await auth.restoreSession();
    addTearDown(auth.close);
    final notifications = NotificationsCubit(FakeNotificationRepository());
    addTearDown(notifications.close);
    final pushed = <String>[];
    final router = GoRouter(
      routes: <RouteBase>[
        GoRoute(
          path: '/',
          builder: (_, _) => const StudentHomePage(),
          routes: <RouteBase>[
            GoRoute(
              path: 'study/timer',
              builder: (_, state) {
                pushed.add(state.uri.toString());
                return const Scaffold(body: Text('timer'));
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
    return pushed;
  }

  testWidgets('Ç7: hafta kartı, seri hapı, başlıksız bölümler', (tester) async {
    await pump(tester);
    expect(find.text('Bu hafta'), findsNothing);
    expect(find.textContaining('Bu hafta'), findsOneWidget);
    expect(find.text('7 gün seri'), findsOneWidget);
    expect(find.text('Hızlı erişim'), findsNothing);
    expect(find.text('Yaklaşan dersler'), findsNothing);
    expect(find.text('Yaklaşan ödevler'), findsNothing);
    expect(find.text('Ödevlerim'), findsOneWidget);
    expect(find.text('Performansım'), findsOneWidget);
  });

  testWidgets('Çalışmaya başla Kronometre rotasını açar', (tester) async {
    final pushed = await pump(tester);
    await tester.tap(find.text('Çalışmaya başla'));
    await tester.pumpAndSettle();
    expect(pushed.single, startsWith('/study/timer?studentId='));
  });

  testWidgets('Kronometreden dönünce hafta kartı tazelenir', (tester) async {
    await pump(tester, goal: 0);
    expect(find.text('35 dk'), findsOneWidget);
    await tester.tap(find.text('Çalışmaya başla'));
    await tester.pumpAndSettle();
    expect(find.text('timer'), findsOneWidget);
    Navigator.of(tester.element(find.text('timer'))).pop();
    await tester.pumpAndSettle();
    expect(find.text('45 dk'), findsOneWidget);
  });

  testWidgets('hedef 0 iken "/ 0 dk" görünmez', (tester) async {
    await pump(tester, goal: 0);
    expect(find.textContaining('/ 0 dk'), findsNothing);
    expect(find.text('35 dk'), findsOneWidget);
  });

  testWidgets('haftalık özet hatası sayfayı hataya düşürmez', (tester) async {
    await pump(tester, weeklyFails: true);
    expect(find.text('Çalışmaya başla'), findsOneWidget);
    expect(find.text('Tekrar dene'), findsNothing);
  });

  testWidgets('ödev hatasında dersler görünür, satır içi hata + tekrar dene', (
    tester,
  ) async {
    final start = DateTime.now().add(const Duration(days: 2));
    await pump(
      tester,
      assignmentsFail: true,
      lessons: <LessonSchedule>[
        LessonSchedule(
          id: 'l1',
          teacherUserId: 't',
          studentId: 'student',
          subject: 'Fizik',
          lessonFormat: 'Online',
          startAtUtc: start.toUtc(),
          endAtUtc: start.add(const Duration(hours: 1)).toUtc(),
          timeZone: 'Europe/Istanbul',
        ),
      ],
    );
    expect(find.text('Fizik'), findsOneWidget);
    expect(find.text('Ödevler alınamadı'), findsOneWidget);
    expect(find.text('Tekrar dene'), findsOneWidget);
  });
}

class _Students implements StudentRepository {
  @override
  Future<StudentProfile?> getByUser(String userId) async =>
      const StudentProfile(
        id: 'student',
        fullName: 'Gerçek Öğrenci',
        gradeLevel: '10',
        origin: 'SelfRegistered',
        subjects: [],
      );
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Study implements StudyRepository {
  _Study({required this.goal, required this.weeklyFails});
  final int goal;
  final bool weeklyFails;
  int dashboardCalls = 0;
  @override
  Future<StudyDashboard> getDashboard(String studentId) async => StudyDashboard(
    studentId: studentId,
    todayEffectiveMinutes: 35 + 10 * dashboardCalls++,
    todayGoalMinutes: goal,
    todayGoalMet: false,
    weekEffectiveMinutes: 125,
    currentStreakDays: 7,
    longestStreakDays: 8,
    recentSessions: [],
    recentAchievements: [],
  );
  @override
  Future<WeeklySummary> getWeeklySummary(String studentId) async {
    if (weeklyFails) throw StateError('weekly');
    return WeeklySummary(
      weekStartDate: DateTime(2026, 11, 9),
      totalEffectiveMinutes: 125,
      totalBreakMinutes: 0,
      sessionCount: 0,
      perSubject: [],
      perDay: [],
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Assignments implements AssignmentRepository {
  _Assignments({this.fail = false});
  final bool fail;
  @override
  Future<List<AssignmentItem>> listByStudent(String studentId) async {
    if (fail) throw const ApiException(message: 'Ödevler alınamadı');
    return [];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
