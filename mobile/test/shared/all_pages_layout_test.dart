import 'dart:io';
import 'dart:ui' as ui;

import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/routing/app_router.dart';
import 'package:egitim_ussu_mobile/core/theme/app_theme.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/lesson_sessions/presentation/pages/lesson_detail_page.dart';
import 'package:egitim_ussu_mobile/features/lesson_sessions/presentation/pages/lesson_note_view_page.dart';
import 'package:egitim_ussu_mobile/features/membership/domain/membership_contracts.dart';
import 'package:egitim_ussu_mobile/features/membership/presentation/cubit/membership_cubit.dart';
import 'package:egitim_ussu_mobile/features/notifications/domain/notification_contracts.dart';
import 'package:egitim_ussu_mobile/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/screen_audit_fixture.dart';
import '../helpers/semantics_audit.dart';

const capture = bool.fromEnvironment('AUDIT_CAPTURE');
final captureKey = GlobalKey();
const screenRoutes = <String, List<String>>{
  'Guest': [
    '/',
    '/role-selection',
    '/login',
    '/register',
    '/verify-email',
    '/password-reset',
    '/password-reset/confirm',
  ],
  'Teacher': [
    '/dashboard',
    '/students',
    '/student-invitations',
    '/students/student',
    '/scheduling',
    '/lesson-requests',
    '/payment-declarations',
    '/lesson-sessions',
    '/lesson-sessions/detail',
    '/lesson-sessions/detail/note',
    '/lesson-notes/new',
    '/assignments',
    '/assignments/new',
    '/assignments/session',
    '/payments',
    '/payments/new',
    '/payments/edit',
    '/more',
    '/teacher-profile',
    '/teacher/reports',
    '/student/reports?studentId=student',
    '/notifications',
    '/messages',
    '/messages/conversation',
    '/membership',
    '/membership/paywall',
    '/settings/privacy',
    '/settings/notifications',
    '/account/sessions',
    '/account-info',
  ],
  'Student': [
    '/account-info',
    '/settings/privacy',
    '/student-home',
    '/student/performance',
    '/student/lessons',
    '/student/lessons/lesson',
    '/student/profile',
    '/student/profile/edit',
    '/student/parents',
    '/student/teacher',
    '/student/teacher/join',
    '/student/teacher/teacher',
    '/student/assignments',
    '/student/assignments/assignment',
    '/student/progress?studentId=student',
    '/student/goals-overview',
    '/study/timer?studentId=student',
    '/study/test?studentId=student',
    '/study/catalog?studentId=student',
    '/study/notes?studentId=student',
    '/study/history?studentId=student',
    '/study/achievements?studentId=student',
  ],
  'Parent': [
    '/account-info',
    '/settings/privacy',
    '/parent',
    '/parent/children',
    '/parent/notifications',
    '/parent/profile',
    '/parent/child-detail',
    '/parent/payments',
    '/parent/assignments',
    '/parent/lessons',
  ],
};
void main() {
  if (capture) {
    _CaptureBinding();
  } else {
    TestWidgetsFlutterBinding.ensureInitialized();
  }
  setUpAll(() async {
    for (final font in {
      'Inter': 'assets/fonts/inter/Inter.ttf',
      'MaterialIcons': 'fonts/MaterialIcons-Regular.otf',
    }.entries) {
      await (FontLoader(font.key)..addFont(rootBundle.load(font.value))).load();
    }
  });
  tearDown(injector.reset);
  for (final variant in [
    (name: 'phone', size: const Size(390, 844), scale: 1.0, locale: 'tr'),
    (name: 'large', size: const Size(320, 568), scale: 1.5, locale: 'tr'),
    (name: 'english', size: const Size(390, 844), scale: 1.0, locale: 'en'),
  ]) {
    for (final group in screenRoutes.entries) {
      for (final route in group.value) {
        testWidgets('${variant.name} ${group.key} $route', (tester) async {
          tester.view.physicalSize = variant.size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          // Ekran okuyucu denetimi yalnız telefon varyantında (süre).
          final semantics = variant.name == 'phone'
              ? tester.ensureSemantics()
              : null;
          final untappable = <String>{};
          final auth = AuthCubit(registerAuditRepositories(group.key));
          await auth.restoreSession();
          final notifications = NotificationsCubit(
            injector<NotificationRepository>(),
          );
          final membership = MembershipCubit(injector<MembershipRepository>());
          final app = AppRouter(
            authCubit: auth,
            initialLocation: route,
            enablePreviewRoutes: false,
          );
          Object? extra;
          if (route == '/lesson-sessions/detail') {
            extra = LessonDetailPayload(
              studentName: auditName,
              subject: auditSubject,
              dateLabel: '16 Kasım Pazartesi',
              timeLabel: '14:00–15:00',
              modeLabel: 'Online',
              accent: Colors.blue,
              lessonId: 'lesson',
              lessonStatus: 'Completed',
              lesson: auditLesson,
            );
          }
          if (route == '/lesson-sessions/detail/note') {
            extra = const LessonNoteViewPayload(
              title: 'Geometri ders notları',
              meta: '16 Kasım',
              noteText: 'Üçgenlerde benzerlik ve kenar oranları çalışıldı.',
              accent: Colors.blue,
            );
          }
          if (route == '/payments/edit') extra = auditPayment;
          if (route == '/parent/child-detail') extra = 'student';
          if (extra != null) app.router.go(route, extra: extra);
          final errors = <String>[];
          final previousHandler = FlutterError.onError;
          FlutterError.onError = (details) => errors.add(details.toString());
          try {
            await tester.pumpWidget(
              MultiBlocProvider(
                providers: [
                  BlocProvider.value(value: auth),
                  BlocProvider.value(value: notifications),
                  BlocProvider.value(value: membership),
                ],
                child: RepaintBoundary(
                  key: captureKey,
                  child: MaterialApp.router(
                    debugShowCheckedModeBanner: false,
                    theme: AppTheme.lightTheme,
                    locale: Locale(variant.locale),
                    localizationsDelegates:
                        AppLocalizations.localizationsDelegates,
                    supportedLocales: AppLocalizations.supportedLocales,
                    routerConfig: app.router,
                    builder: (context, child) => MediaQuery(
                      data: MediaQuery.of(
                        context,
                      ).copyWith(textScaler: TextScaler.linear(variant.scale)),
                      child: child!,
                    ),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(
              app.router.routeInformationProvider.value.uri.path,
              Uri.parse(route).path,
              reason: 'Expected screen must really render',
            );
            if (semantics != null) untappable.addAll(untappableButtons(tester));
            if (capture) {
              await _saveCapture(
                tester,
                '${variant.name}-${group.key}-${route.replaceAll(RegExp(r'[^a-zA-Z0-9]+'), '-')}',
              );
            }
            final scrollables = find
                .byType(Scrollable)
                .evaluate()
                .map((e) => (e as StatefulElement).state)
                .whereType<ScrollableState>()
                .where((s) => s.axisDirection == AxisDirection.down)
                .toList();
            for (final scroll in scrollables) {
              if (!scroll.mounted || !scroll.position.hasContentDimensions) {
                continue;
              }
              for (final fraction in [0.5, 1.0]) {
                if (!scroll.mounted || !scroll.position.hasContentDimensions) {
                  break;
                }
                scroll.position.jumpTo(
                  scroll.position.maxScrollExtent * fraction,
                );
                await tester.pumpAndSettle();
                if (semantics != null) {
                  untappable.addAll(untappableButtons(tester));
                }
              }
            }
          } finally {
            await tester.pumpWidget(const SizedBox());
            app.router.dispose();
            app.dispose();
            await auth.close();
            await notifications.close();
            await membership.close();
            FlutterError.onError = previousHandler;
            semantics?.dispose();
          }
          expect(
            untappable,
            isEmpty,
            reason: 'Düğme duyurulup ekran okuyucuyla dokunulamayan öğeler',
          );
          expect(errors, isEmpty);
          expect(tester.takeException(), isNull);
        });
      }
    }
  }
}

Future<void> _saveCapture(WidgetTester tester, String name) async {
  await tester.runAsync(() async {
    final boundary =
        captureKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final picture = await boundary.toImage(pixelRatio: 1.5);
    final data = await picture.toByteData(format: ui.ImageByteFormat.png);
    final file = File('../output/page-audit/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(data!.buffer.asUint8List());
    picture.dispose();
  });
}

class _CaptureBinding extends AutomatedTestWidgetsFlutterBinding {
  @override
  bool get disableShadows => false;
}
