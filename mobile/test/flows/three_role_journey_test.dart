import 'package:egitim_ussu_mobile/app/app.dart';
import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/push/push_service.dart';
import 'package:egitim_ussu_mobile/core/routing/app_router.dart';
import 'package:egitim_ussu_mobile/core/storage/cache_store.dart';
import 'package:egitim_ussu_mobile/features/auth/domain/entities/user_session.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/membership/domain/membership_contracts.dart';
import 'package:egitim_ussu_mobile/features/membership/presentation/cubit/membership_cubit.dart';
import 'package:egitim_ussu_mobile/features/notifications/domain/notification_contracts.dart';
import 'package:egitim_ussu_mobile/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';
import '../helpers/fake_auth_repository.dart';
import '../helpers/screen_audit_fixture.dart';

class SwitchingAuth extends FakeAuthRepository {
  @override
  Future<UserSession?> restoreSession() async => null;
  @override
  Future<UserSession> login({
    required String email,
    required String password,
    int roleId = 2,
  }) async => FakeAuthRepository.defaultSession(
    userId: 'role-$roleId',
    email: email,
    roles: [
      switch (roleId) {
        3 => 'Student',
        4 => 'Parent',
        _ => 'Teacher',
      },
    ],
  );
}

void main() {
  for (final role in ['ogrenci', 'veli']) {
    testWidgets('registration login preserves $role in real router', (
      tester,
    ) async {
      final auth = AuthCubit(SwitchingAuth());
      await auth.restoreSession();
      final router = AppRouter(
        authCubit: auth,
        initialLocation: '/register?role=$role',
        enablePreviewRoutes: false,
      );
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
        router.router.dispose();
        router.dispose();
        await auth.close();
      });
      await tester.pumpWidget(
        BlocProvider.value(
          value: auth,
          child: MaterialApp.router(
            routerConfig: router.router,
            locale: const Locale('tr'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final login = find.text('Giriş Yap');
      await tester.ensureVisible(login);
      await tester.tap(login);
      await tester.pumpAndSettle();
      expect(
        router
            .router
            .routeInformationProvider
            .value
            .uri
            .queryParameters['role'],
        role,
      );
    });
  }

  testWidgets(
    'real root switches three roles without retaining routes, badges or account cache',
    (tester) async {
      registerAuditRepositories('Teacher');
      final cache = CacheStore(InMemoryLocalCache());
      injector.registerSingleton<CacheStore>(cache);
      final auth = AuthCubit(SwitchingAuth());
      final router = AppRouter(authCubit: auth, enablePreviewRoutes: false);
      final notifications = NotificationsCubit(
        injector<NotificationRepository>(),
      );
      final membership = MembershipCubit(injector<MembershipRepository>());
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
        router.router.dispose();
        router.dispose();
        await auth.close();
        await notifications.close();
        await membership.close();
        await injector.reset();
      });
      await tester.pumpWidget(
        EgitimUssuApp(
          authCubit: auth,
          appRouter: router,
          notificationsCubit: notifications,
          membershipCubit: membership,
          pushTaps: const Stream<PushTap>.empty(),
        ),
      );
      await tester.pumpAndSettle();
      final routes = <int, List<String>>{
        2: [
          '/student-invitations',
          '/lesson-requests',
          '/payment-declarations',
          '/scheduling',
          '/messages',
          '/account-info',
        ],
        3: [
          '/student/teacher',
          '/student/parents',
          '/student/lessons',
          '/messages',
          '/account-info',
        ],
        4: [
          '/parent/children',
          '/parent/payments',
          '/parent/lessons',
          '/messages',
          '/account-info',
        ],
      };
      for (final entry in routes.entries) {
        await auth.login(
          email: 'role-${entry.key}@test.local',
          password: 'Passw0rd!',
          roleId: entry.key,
        );
        await tester.pumpAndSettle();
        expect(
          await cache.read<Object>('journey', 'previous', (v) => v!),
          isNull,
        );
        for (final route in entry.value) {
          router.router.go(route);
          await tester.pumpAndSettle();
          expect(router.router.routeInformationProvider.value.uri.path, route);
          expect(
            tester.takeException(),
            isNull,
            reason: '$route / ${entry.key}',
          );
        }
        await cache.write('journey', 'previous', entry.key);
        notifications.setUnreadCount(9);
        await auth.logout();
        await tester.pumpAndSettle();
        expect(notifications.state.unreadCount, 0);
        expect(
          await cache.read<Object>('journey', 'previous', (v) => v!),
          isNull,
        );
        expect(
          router.router.routeInformationProvider.value.uri.path,
          isNot('/account-info'),
        );
      }
    },
  );
}
