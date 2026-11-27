import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/routing/app_router.dart';
import 'package:egitim_ussu_mobile/core/theme/app_theme.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/lesson_sessions/presentation/pages/lesson_detail_page.dart';
import 'package:egitim_ussu_mobile/features/membership/domain/membership_contracts.dart';
import 'package:egitim_ussu_mobile/features/membership/presentation/cubit/membership_cubit.dart';
import 'package:egitim_ussu_mobile/features/notifications/domain/notification_contracts.dart';
import 'package:egitim_ussu_mobile/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/pages/parent_children_page.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/widgets/parent_widgets.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/pages/study_history_page.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/widgets/student_bottom_nav.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/app_bottom_nav.dart';
import 'package:egitim_ussu_mobile/shared/widgets/role_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/screen_audit_fixture.dart';

Future<AppRouter> _pump(
  WidgetTester tester,
  String path, {
  String role = 'Teacher',
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final auth = AuthCubit(registerAuditRepositories(role));
  await auth.restoreSession();
  final notifications = NotificationsCubit(injector<NotificationRepository>());
  final membership = MembershipCubit(injector<MembershipRepository>());
  final app = AppRouter(
    authCubit: auth,
    initialLocation: path,
    enablePreviewRoutes: false,
  );
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    app.dispose();
    await auth.close();
    await notifications.close();
    await membership.close();
  });
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider.value(value: auth),
        BlocProvider.value(value: notifications),
        BlocProvider.value(value: membership),
      ],
      child: MaterialApp.router(
        theme: AppTheme.lightTheme,
        locale: const Locale('tr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: app.router,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return app;
}

void main() {
  tearDown(injector.reset);

  testWidgets('dashboard: tek RoleHeader ve alt gezinme', (tester) async {
    await _pump(tester, '/dashboard');
    expect(find.byType(RoleHeader), findsOneWidget);
    expect(find.byType(AppBottomNav), findsOneWidget);
  });

  testWidgets('itilen ders detayi: AppBar/geri yok, sistem geri doner', (
    tester,
  ) async {
    final app = await _pump(tester, '/dashboard');
    app.router.push(
      '/lesson-sessions/detail',
      extra: LessonDetailPayload(
        studentName: auditName,
        subject: auditSubject,
        dateLabel: '16 Kasım Pazartesi',
        timeLabel: '14:00–15:00',
        modeLabel: 'Online',
        accent: Colors.blue,
        lessonId: 'lesson',
        lessonStatus: 'Completed',
        lesson: auditLesson,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(LessonDetailPage), findsOneWidget);
    expect(find.byType(RoleHeader), findsOneWidget);
    expect(find.byType(AppBar), findsNothing);
    expect(find.byType(BackButton), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(LessonDetailPage), findsNothing);
    expect(app.router.routeInformationProvider.value.uri.path, '/dashboard');
  });

  testWidgets('mesajlar: RoleHeader var, geri dugmesi yok', (tester) async {
    await _pump(tester, '/messages');
    expect(find.byType(RoleHeader), findsOneWidget);
    expect(find.byType(BackButton), findsNothing);
    expect(find.byIcon(Icons.arrow_back_rounded), findsNothing);
  });

  testWidgets('program kabugu alt sayfasi: secici yok, bolum basligi var', (
    tester,
  ) async {
    await _pump(tester, '/payment-declarations');
    expect(find.byType(RoleHeader), findsOneWidget);
    expect(find.byType(SegmentedButton<int>), findsNothing);
    expect(find.text('Ödeme beyanları'), findsOneWidget);
  });

  testWidgets('program kokunde secici gorunur', (tester) async {
    await _pump(tester, '/scheduling');
    expect(find.byType(SegmentedButton<int>), findsOneWidget);
  });

  testWidgets('sohbet: RoleHeader var, geri dugmesi yok', (tester) async {
    await _pump(tester, '/messages/conversation');
    expect(find.byType(RoleHeader), findsOneWidget);
    expect(find.byType(BackButton), findsNothing);
    expect(find.byIcon(Icons.arrow_back_rounded), findsNothing);
  });

  testWidgets('ogrenci sekme koku: RoleHeader ve StudentBottomNav', (
    tester,
  ) async {
    await _pump(tester, '/student-home', role: 'Student');
    expect(find.byType(RoleHeader), findsOneWidget);
    expect(find.byType(StudentBottomNav), findsOneWidget);
    expect(find.byType(AppBar), findsNothing);
  });

  testWidgets('ogrenci itilen ekran: AppBar/geri yok, sistem geri doner', (
    tester,
  ) async {
    final app = await _pump(tester, '/student-home', role: 'Student');
    app.router.push('/study/history?studentId=s');
    await tester.pumpAndSettle();
    expect(find.byType(StudyHistoryPage), findsOneWidget);
    expect(find.byType(RoleHeader), findsOneWidget);
    expect(find.byType(AppBar), findsNothing);
    expect(find.byType(BackButton), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(StudyHistoryPage), findsNothing);
    expect(find.byType(StudentBottomNav), findsOneWidget);
  });

  testWidgets('veli sekme koku RoleHeader+ParentBottomNav; itilen sayfa geri', (
    tester,
  ) async {
    final app = await _pump(tester, '/parent', role: 'Parent');
    expect(find.byType(RoleHeader), findsOneWidget);
    expect(find.byType(ParentBottomNav), findsOneWidget);
    expect(find.byType(AppBar), findsNothing);
    app.router.push('/parent/children');
    await tester.pumpAndSettle();
    expect(find.byType(ParentChildrenPage), findsOneWidget);
    expect(find.byType(AppBar), findsNothing);
    expect(find.byType(BackButton), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(ParentChildrenPage), findsNothing);
  });
}
