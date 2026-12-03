import 'dart:async';

import 'package:egitim_ussu_mobile/core/routing/deep_links.dart';
import 'package:egitim_ussu_mobile/features/assignments/presentation/pages/assignment_follow_up_page.dart';
import 'package:egitim_ussu_mobile/features/assignments/presentation/pages/assignments_page.dart';
import 'package:egitim_ussu_mobile/features/assignments/presentation/pages/student_assignment_detail_page.dart';
import 'package:egitim_ussu_mobile/features/assignments/presentation/pages/student_assignments_page.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_state.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/pages/email_verification_page.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/pages/login_page.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/pages/password_reset_confirm_page.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/pages/password_reset_request_page.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/pages/register_page.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/pages/role_selection_page.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/pages/welcome_page.dart';
import 'package:egitim_ussu_mobile/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:egitim_ussu_mobile/features/lesson_sessions/presentation/pages/lesson_detail_page.dart';
import 'package:egitim_ussu_mobile/features/lesson_sessions/presentation/pages/lesson_note_form_page.dart';
import 'package:egitim_ussu_mobile/features/lesson_sessions/presentation/pages/lesson_note_view_page.dart';
import 'package:egitim_ussu_mobile/features/lesson_sessions/presentation/pages/lesson_sessions_page.dart';
import 'package:egitim_ussu_mobile/features/membership/presentation/pages/membership_page.dart';
import 'package:egitim_ussu_mobile/features/membership/presentation/pages/paywall_page.dart';
import 'package:egitim_ussu_mobile/features/messaging/presentation/pages/chat_page.dart';
import 'package:egitim_ussu_mobile/features/messaging/presentation/pages/messaging_inbox_page.dart';
import 'package:egitim_ussu_mobile/features/more/presentation/pages/account_info_page.dart';
import 'package:egitim_ussu_mobile/features/more/presentation/pages/device_sessions_page.dart';
import 'package:egitim_ussu_mobile/features/more/presentation/pages/more_page.dart';
import 'package:egitim_ussu_mobile/features/notifications/presentation/pages/notifications_page.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/pages/parent_add_child_page.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/pages/parent_assignments_page.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/pages/parent_child_detail_page.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/pages/parent_children_page.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/pages/parent_home_page.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/pages/parent_lessons_page.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/pages/parent_notifications_page.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/pages/parent_profile_page.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/pages/student_parents_page.dart';
import 'package:egitim_ussu_mobile/features/payments/domain/payment_contracts.dart';
import 'package:egitim_ussu_mobile/features/payments/presentation/pages/payment_declarations_page.dart';
import 'package:egitim_ussu_mobile/features/payments/presentation/pages/payment_form_page.dart';
import 'package:egitim_ussu_mobile/features/payments/presentation/pages/payments_page.dart';
import 'package:egitim_ussu_mobile/features/progress/presentation/pages/progress_overview_page.dart';
import 'package:egitim_ussu_mobile/features/reporting/presentation/pages/student_analysis_page.dart';
import 'package:egitim_ussu_mobile/features/reporting/presentation/pages/teacher_reports_page.dart';
import 'package:egitim_ussu_mobile/features/scheduling/presentation/pages/lesson_requests_page.dart';
import 'package:egitim_ussu_mobile/features/scheduling/presentation/pages/scheduling_page.dart';
import 'package:egitim_ussu_mobile/features/settings/presentation/pages/notification_settings_page.dart';
import 'package:egitim_ussu_mobile/features/settings/presentation/pages/privacy_settings_page.dart';
import 'package:egitim_ussu_mobile/features/students/presentation/pages/student_detail_page.dart';
import 'package:egitim_ussu_mobile/features/students/presentation/pages/student_invitations_page.dart';
import 'package:egitim_ussu_mobile/features/students/presentation/pages/students_page.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/pages/achievements_page.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/pages/student_calendar_page.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/pages/student_goals_overview_page.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/pages/student_home_page.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/pages/student_lesson_detail_page.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/pages/student_profile_edit_page.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/pages/student_profile_page.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/pages/student_teacher_detail_page.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/pages/student_teacher_join_page.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/pages/student_teacher_page.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/pages/student_tests_page.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/pages/study_history_page.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/pages/study_notes_page.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/pages/study_timer_page.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/pages/subject_catalog_page.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/pages/test_entry_page.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/teachers/my_teachers.dart';
import 'package:egitim_ussu_mobile/features/teacher_profile/presentation/pages/teacher_profile_page.dart';
import 'package:egitim_ussu_mobile/shared/widgets/teacher_program_shell.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import 'route_access.dart';
import 'route_not_found_page.dart';

class AppRouter {
  AppRouter({
    required AuthCubit authCubit,
    String initialLocation = '/',
    bool enablePreviewRoutes = true,
  }) : _refreshListenable = GoRouterRefreshStream(authCubit.stream) {
    final previewsEnabled = kDebugMode && enablePreviewRoutes;
    router = GoRouter(
      initialLocation: initialLocation,
      refreshListenable: _refreshListenable,
      errorBuilder: (context, state) => RouteNotFoundPage(
        home: authCubit.state.status == AuthStatus.authenticated
            ? RouteAccess.homeFor(
                RouteAccess.roleFor(authCubit.state.session?.roles ?? const []),
              )
            : '/',
      ),
      redirect: (context, state) {
        // D-02: Sema-bazli derin baglanti (egitimussu://verify-email?token=...)
        // yol tasimaz; once uygulama-ici bir rotaya cevrilir.
        final deepLink = normalizeDeepLink(state.uri);
        if (deepLink != null) {
          return deepLink;
        }

        final status = authCubit.state.status;
        final onAuthScreen =
            state.matchedLocation == '/' ||
            state.matchedLocation == '/role-selection' ||
            state.matchedLocation == '/login' ||
            state.matchedLocation == '/register';

        // Hesap kurtarma ekranlari (sifre sifirlama / e-posta dogrulama) hem
        // oturumsuz hem oturumlu kullaniciya acik; rol yonlendirmesi bunlari kacirmaz.
        final onAccountRecoveryScreen =
            state.matchedLocation.startsWith('/password-reset') ||
            state.matchedLocation.startsWith('/verify-email');
        if (status == AuthStatus.authenticated &&
            onAuthScreen &&
            authCubit.state.registrationSharingFailed) {
          return '/settings/privacy?setupFailed=true';
        }
        final onPreviewScreen =
            previewsEnabled &&
            (state.matchedLocation == '/teacher-panel-preview' ||
                state.matchedLocation == '/account-info-preview');

        if (status == AuthStatus.loading) {
          return null;
        }

        if (status == AuthStatus.initial) {
          return state.matchedLocation == '/' ||
                  onPreviewScreen ||
                  onAccountRecoveryScreen
              ? null
              : '/';
        }

        if (status == AuthStatus.unauthenticated) {
          if (onPreviewScreen || onAccountRecoveryScreen) {
            return null;
          }
          return onAuthScreen ? null : '/';
        }

        if (onAccountRecoveryScreen) {
          return null;
        }

        if (onPreviewScreen) return null;
        final role = RouteAccess.roleFor(
          authCubit.state.session?.roles ?? const [],
        );
        if (onAuthScreen) return RouteAccess.homeFor(role);
        return RouteAccess.redirectFor(
          state.fullPath ?? state.uri.toString(),
          role,
        );
      },
      routes: <RouteBase>[
        GoRoute(path: '/', builder: (context, state) => const WelcomePage()),
        GoRoute(
          path: '/student-home',
          builder: (context, state) => const StudentHomePage(),
        ),
        // Öğrenci alt navigasyon sekmeleri — 4-sekme IA (study_student.md §Navigasyon).
        GoRoute(
          path: '/student/studies',
          redirect: (context, state) => '/student-home',
        ),
        GoRoute(
          path: '/student/performance',
          builder: (context, state) => const StudentTestsPage(),
        ),
        GoRoute(
          path: '/student/lessons',
          builder: (context, state) => const StudentCalendarPage(),
        ),
        GoRoute(
          path: '/student/lessons/:id',
          builder: (context, state) => StudentLessonDetailPage(
            lessonId: state.pathParameters['id']!,
            occurrenceStartAtUtc: DateTime.tryParse(
              state.uri.queryParameters['occurrenceStartAtUtc'] ?? '',
            )?.toUtc(),
            displayStartAtUtc: DateTime.tryParse(
              state.uri.queryParameters['startAtUtc'] ?? '',
            )?.toUtc(),
          ),
        ),
        GoRoute(
          path: '/student/discover',
          redirect: (context, state) => '/student/lessons',
        ),
        // Eski rota → yeni rota geri-uyum redirect'leri.
        GoRoute(
          path: '/student/tests',
          redirect: (context, state) => '/student/performance',
        ),
        GoRoute(
          path: '/student/calendar',
          redirect: (context, state) => '/student/lessons',
        ),
        GoRoute(
          path: '/student/goals-overview',
          builder: (context, state) => const StudentGoalsOverviewPage(),
        ),
        GoRoute(
          path: '/student/more',
          redirect: (context, state) => '/student/profile',
        ),
        GoRoute(
          path: '/student/parents',
          builder: (context, state) => const StudentParentsPage(),
        ),
        GoRoute(
          path: '/student/profile/edit',
          builder: (context, state) => const StudentProfileEditPage(),
        ),
        GoRoute(
          path: '/student/profile',
          builder: (context, state) => const StudentProfilePage(),
        ),
        GoRoute(
          path: '/student/teacher',
          builder: (context, state) => const StudentTeacherPage(),
        ),
        // `join`, `:teacherUserId` kalıbından önce eşleşmeli.
        GoRoute(
          path: '/student/teacher/join',
          builder: (context, state) => const StudentTeacherJoinPage(),
        ),
        GoRoute(
          path: '/student/teacher/:teacherUserId',
          builder: (context, state) => StudentTeacherDetailPage(
            teacherUserId: state.pathParameters['teacherUserId']!,
            studentId: state.uri.queryParameters['studentId'],
            initial: state.extra is MyTeacher ? state.extra as MyTeacher : null,
          ),
        ),
        GoRoute(
          path: '/study/timer',
          builder: (context, state) => StudyTimerPage(
            studentId: state.uri.queryParameters['studentId'] ?? '',
            initialSubject: state.uri.queryParameters['subject'],
            initialTopic: state.uri.queryParameters['topic'],
            initialLessonId: state.uri.queryParameters['lessonId'],
          ),
        ),
        GoRoute(
          path: '/study/test',
          builder: (context, state) => TestEntryPage(
            studentId: state.uri.queryParameters['studentId'] ?? '',
            initialSubject: state.uri.queryParameters['subject'],
            initialType: state.uri.queryParameters['type'],
          ),
        ),
        GoRoute(
          path: '/study/catalog',
          builder: (context, state) => SubjectCatalogPage(
            studentId: state.uri.queryParameters['studentId'] ?? '',
          ),
        ),
        GoRoute(
          path: '/study/notes',
          builder: (context, state) => StudyNotesPage(
            studentId: state.uri.queryParameters['studentId'] ?? '',
            initialSubject: state.uri.queryParameters['subject'],
            openEditor: state.uri.queryParameters['new'] == '1',
          ),
        ),
        // Eski "Hedefler & paylaşım" formu H1 Hedefler sayfasına birleşti;
        // eski derin bağlantılar (`?studentId=` dahil) oraya yönlenir.
        GoRoute(
          path: '/study/goals',
          redirect: (context, state) => '/student/goals-overview',
        ),
        GoRoute(
          path: '/study/history',
          builder: (context, state) => StudyHistoryPage(
            studentId: state.uri.queryParameters['studentId'] ?? '',
          ),
        ),
        GoRoute(
          path: '/study/achievements',
          builder: (context, state) => AchievementsPage(
            studentId: state.uri.queryParameters['studentId'] ?? '',
          ),
        ),
        GoRoute(
          path: '/role-selection',
          builder: (context, state) => const RoleSelectionPage(),
        ),
        GoRoute(
          path: '/login',
          builder: (context, state) => LoginPage(
            selectedRole: state.uri.queryParameters['role'] ?? 'ogretmen',
          ),
        ),
        GoRoute(
          path: '/verify-email',
          builder: (context, state) => EmailVerificationPage(
            email: state.uri.queryParameters['email'] ?? '',
            initialToken: state.uri.queryParameters['token'] ?? '',
          ),
        ),
        GoRoute(
          path: '/password-reset',
          builder: (context, state) => PasswordResetRequestPage(
            initialEmail: state.uri.queryParameters['email'] ?? '',
          ),
        ),
        GoRoute(
          path: '/password-reset/confirm',
          builder: (context, state) => PasswordResetConfirmPage(
            email: state.extra is String ? state.extra! as String : '',
            initialToken: state.uri.queryParameters['token'] ?? '',
          ),
        ),
        GoRoute(
          path: '/register',
          builder: (context, state) => RegisterPage(
            role: state.uri.queryParameters['role'] ?? 'ogretmen',
          ),
        ),
        GoRoute(
          path: '/dashboard',
          builder: (context, state) => const DashboardPage(),
        ),
        if (previewsEnabled)
          GoRoute(
            path: '/teacher-panel-preview',
            builder: (context, state) => const TeacherPanelPreviewPage(),
          ),
        GoRoute(
          path: '/teacher-profile',
          builder: (context, state) => const TeacherProfilePage(),
        ),
        GoRoute(path: '/more', builder: (context, state) => const MorePage()),
        // D-10/D-15 (M17): Üyelik yönetimi + paywall. `MembershipCubit` uygulama
        // kökünde sağlanır, bu yüzden rotalar kendi provider'ını kurmaz.
        GoRoute(
          path: '/membership',
          builder: (context, state) => const MembershipPage(),
        ),
        GoRoute(
          path: '/membership/paywall',
          // Üyelik ekranından açılırsa geri döner, ikinci Üyelik kopyası itilmez.
          builder: (context, state) => PaywallPage(
            fromMembership: state.uri.queryParameters['from'] == 'membership',
          ),
        ),
        // D-08 (M16): Gelen kutusu + sohbet. Sohbet rotası push bildiriminin
        // `route` alanıyla birebir aynıdır (`/messages/{conversationId}`), böylece
        // bildirime dokunmak doğrudan doğru sohbeti açar.
        GoRoute(
          path: '/messages',
          builder: (context, state) => const MessagingInboxPage(),
        ),
        GoRoute(
          path: '/messages/:conversationId',
          builder: (context, state) => ChatPage(
            conversationId: state.pathParameters['conversationId'] ?? '',
          ),
        ),
        GoRoute(
          path: '/settings/notifications',
          builder: (context, state) => const NotificationSettingsPage(),
        ),
        GoRoute(
          path: '/settings/privacy',
          builder: (context, state) => PrivacySettingsPage(
            setupFailed: state.uri.queryParameters['setupFailed'] == 'true',
          ),
        ),
        GoRoute(
          path: '/account-info',
          builder: (context, state) => const AccountInfoPage(),
        ),
        // M01-4 (D-03): "Hesabım hangi cihazlarda açık?"
        GoRoute(
          path: '/account/sessions',
          builder: (context, state) => const DeviceSessionsPage(),
        ),
        if (previewsEnabled)
          GoRoute(
            path: '/account-info-preview',
            builder: (context, state) => const AccountInfoPage(),
          ),
        GoRoute(
          path: '/students',
          builder: (context, state) => const StudentsPage(),
        ),
        GoRoute(
          path: '/student-invitations',
          builder: (context, state) => const StudentInvitationsPage(),
        ),
        GoRoute(
          path: '/students/:studentId',
          builder: (context, state) => StudentDetailPage(
            studentId: state.pathParameters['studentId'] ?? '',
          ),
        ),
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) =>
              TeacherProgramShell(navigationShell: shell),
          branches: [
            StatefulShellBranch(
              routes: [
                // Ilk rota dalin varsayilan konumudur: Takvim sekmesi buraya doner.
                GoRoute(
                  path: '/scheduling',
                  builder: (context, state) =>
                      const SchedulingPage(embedded: true),
                ),
                GoRoute(
                  path: '/payment-declarations',
                  builder: (context, state) => const PaymentDeclarationsPage(),
                ),
                GoRoute(
                  path: '/lesson-requests',
                  builder: (context, state) => const LessonRequestsPage(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/lesson-sessions',
                  builder: (context, state) => LessonSessionsPage(
                    embedded: true,
                    openCreateOnStart:
                        state.uri.queryParameters['create'] == '1',
                  ),
                ),
              ],
            ),
          ],
        ),
        GoRoute(
          path: '/lesson-sessions/detail',
          builder: (context, state) => LessonDetailPage(
            payload: state.extra is LessonDetailPayload
                ? state.extra as LessonDetailPayload
                : null,
          ),
        ),
        GoRoute(
          path: '/lesson-notes/new',
          builder: (context, state) => LessonNoteFormPage(
            initialContext: state.extra is LessonNoteFormContext
                ? state.extra as LessonNoteFormContext
                : null,
          ),
        ),
        GoRoute(
          path: '/lesson-sessions/detail/note',
          builder: (context, state) => LessonNoteViewPage(
            payload: state.extra is LessonNoteViewPayload
                ? state.extra as LessonNoteViewPayload
                : null,
          ),
        ),
        GoRoute(
          path: '/assignments',
          builder: (context, state) => const AssignmentsPage(),
        ),
        GoRoute(
          path: '/student/assignments',
          builder: (context, state) => const StudentAssignmentsPage(),
        ),
        // ÖD2: tam sayfa ödev. Listeden gelirken `extra` ile ödev taşınır (hemen çizilir);
        // derin bağlantıda (Ç7 zaman çizelgesi) ödev uçtan çekilip kimlikle bulunur.
        GoRoute(
          path: '/student/assignments/:assignmentId',
          builder: (context, state) => StudentAssignmentDetailPage(
            assignmentId: state.pathParameters['assignmentId']!,
            args: state.extra is StudentAssignmentArgs
                ? state.extra! as StudentAssignmentArgs
                : null,
          ),
        ),
        GoRoute(
          path: '/student/progress',
          builder: (context, state) => ProgressOverviewPage(
            studentId: state.uri.queryParameters['studentId'] ?? '',
          ),
        ),
        // M14-2/3/4: Çalışma analizi + PDF rapor. Öğrenci kendi kimliğiyle, öğretmen/veli
        // bağlı öğrencinin kimliğiyle açar; yetki ve gizlilik sunucuda uygulanır.
        GoRoute(
          path: '/student/reports',
          builder: (context, state) => StudentAnalysisPage(
            studentId: state.uri.queryParameters['studentId'] ?? '',
          ),
        ),
        // M14-1/5: Öğretmenin aylık ders/tahsilat özeti + boş zaman analizi.
        GoRoute(
          path: '/teacher/reports',
          builder: (context, state) => const TeacherReportsPage(),
        ),
        GoRoute(
          path: '/assignments/new',
          builder: (context, state) =>
              const AssignmentFollowUpPage(lessonSessionId: ''),
        ),
        GoRoute(
          path: '/assignments/:lessonSessionId',
          builder: (context, state) => AssignmentFollowUpPage(
            lessonSessionId: state.pathParameters['lessonSessionId'] ?? '',
            initialContext: state.extra is AssignmentFormContext
                ? state.extra as AssignmentFormContext
                : null,
          ),
        ),
        GoRoute(
          path: '/payments/new',
          builder: (context, state) => const PaymentFormPage(),
        ),
        GoRoute(
          path: '/payments/edit',
          builder: (context, state) => PaymentFormPage(
            record: state.extra is PaymentRecord
                ? state.extra as PaymentRecord
                : null,
          ),
        ),
        GoRoute(
          path: '/payments',
          builder: (context, state) => const PaymentsPage(),
        ),
        GoRoute(
          path: '/notifications',
          builder: (context, state) => const NotificationsPage(),
        ),
        GoRoute(
          path: '/parent/assignments',
          builder: (context, state) => ParentAssignmentsPage(
            initialChildId: state.uri.queryParameters['child'],
          ),
        ),
        GoRoute(
          path: '/parent/payments',
          builder: (context, state) => ParentHomePage(
            section: ParentHomeSection.payments,
            initialChildId: state.uri.queryParameters['child'],
          ),
        ),
        GoRoute(
          path: '/parent/lessons',
          builder: (context, state) => ParentLessonsPage(
            initialChildId: state.uri.queryParameters['child'],
          ),
        ),
        // Veli (Parent) paneli
        GoRoute(
          path: '/parent',
          builder: (context, state) => const ParentHomePage(),
        ),
        GoRoute(
          path: '/parent/children',
          builder: (context, state) => const ParentChildrenPage(),
        ),
        GoRoute(
          path: '/parent/children/add',
          builder: (context, state) => const ParentAddChildPage(),
        ),
        GoRoute(
          path: '/parent/notifications',
          builder: (context, state) => const ParentNotificationsPage(),
        ),
        GoRoute(
          path: '/parent/profile',
          builder: (context, state) => const ParentProfilePage(),
        ),
        GoRoute(
          path: '/parent/child-detail',
          builder: (context, state) => ParentChildDetailPage(
            studentId: state.extra is String ? state.extra as String : '',
          ),
        ),
      ],
    );
  }

  final GoRouterRefreshStream _refreshListenable;
  late final GoRouter router;

  void dispose() {
    _refreshListenable.dispose();
  }
}

class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    _subscription = stream.asBroadcastStream().listen((_) => notifyListeners());
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
