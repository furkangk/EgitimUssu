import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/routing/app_router.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/membership/domain/membership_contracts.dart';
import 'package:egitim_ussu_mobile/features/membership/presentation/cubit/membership_cubit.dart';
import 'package:egitim_ussu_mobile/features/messaging/domain/messaging_contracts.dart';
import 'package:egitim_ussu_mobile/features/notifications/domain/notification_contracts.dart';
import 'package:egitim_ussu_mobile/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/role_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_messaging_repository.dart';
import '../../helpers/fake_notification_repository.dart';
import '../../helpers/fake_parent_repository.dart';
import '../../helpers/screen_audit_fixture.dart';

void main() {
  setUp(() {
    injector.registerSingleton<ParentRepository>(
      FakeParentRepository(
        children: [
          ChildLink(
            id: 'link',
            parentUserId: 'test-user',
            studentId: 'child',
            status: 'Approved',
            isPrimaryContact: true,
            requestedOnUtc: DateTime.utc(2026),
            childDisplayName: 'Ada',
          ),
        ],
        // Veli Ödevler VÖ1: ödev rotası tek tek ödevleri gösterir.
        assignmentItems: <ChildAssignmentItem>[
          ChildAssignmentItem(
            id: 'odev-1',
            title: 'Türev alıştırmaları',
            createdOnUtc: DateTime.utc(2026, 11, 20),
            status: 'Pending',
          ),
          ChildAssignmentItem(
            id: 'odev-2',
            title: 'Limit tekrarı',
            createdOnUtc: DateTime.utc(2026, 11, 21),
            status: 'InProgress',
          ),
        ],
      ),
    );
    injector.registerSingleton<MessagingRepository>(FakeMessagingRepository());
    injector.registerSingleton<NotificationRepository>(
      FakeNotificationRepository(),
    );
  });
  tearDown(injector.reset);

  testWidgets('parent profile opens actual account and notification routes', (
    tester,
  ) async {
    await injector.reset();
    final fakeAuth = registerAuditRepositories('Parent');
    final auth = AuthCubit(fakeAuth);
    await auth.restoreSession();
    final app = AppRouter(authCubit: auth, initialLocation: '/parent/profile');
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: auth),
          BlocProvider(
            create: (_) =>
                NotificationsCubit(injector<NotificationRepository>()),
          ),
          BlocProvider(
            create: (_) => MembershipCubit(injector<MembershipRepository>()),
          ),
        ],
        child: MaterialApp.router(
          locale: const Locale('tr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: app.router,
        ),
      ),
    );
    for (final entry in {
      'Bildirim tercihleri': '/parent/notifications',
      'Mesajlar': '/messages',
      'Bildirimler': '/notifications',
      'Gizlilik': '/settings/privacy',
      'Oturumlar': '/account/sessions',
      'Üyeliğim': '/membership',
    }.entries) {
      app.router.go('/parent/profile');
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text(entry.key),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await Scrollable.ensureVisible(
        tester.element(find.text(entry.key)),
        alignment: 0.5,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(entry.key));
      await tester.pumpAndSettle();
      expect(
        app.router.routerDelegate.currentConfiguration.last.matchedLocation,
        entry.value,
      );
      expect(tester.takeException(), isNull);
    }
    app.dispose();
    await auth.close();
  });

  for (final entry in {
    'payments': 'Ödenecek',
    'assignments': "Ada'nın 2 ödevi",
    'lessons': 'Planlanmış ders yok',
  }.entries) {
    testWidgets(
      'parent ${entry.key} route opens the matching real child summary',
      (tester) async {
        await pumpParent(tester, '/parent/${entry.key}');
        expect(find.text(entry.value), findsOneWidget);
        // Tek onaylı çocukta ortak seçici (S2) çizilmez.
        expect(find.text('Ada'), findsNothing);
        expect(find.text('Detaylı gelişim'), findsNothing);
        if (entry.key == 'payments') {
          // Ödemeler ÖM1: kalan tutar sunucu özetinden (500,00 TRY).
          expect(find.text('500 ₺'), findsOneWidget);
        }
        if (entry.key == 'assignments') {
          expect(find.text('Türev alıştırmaları'), findsOneWidget);
          expect(find.text('Ödev özeti'), findsNothing);
        }
        expect(tester.takeException(), isNull);
      },
    );
    testWidgets('parent ${entry.key} returns home through bottom navigation', (
      tester,
    ) async {
      final app = await pumpParent(tester, '/parent/${entry.key}');
      await tester.tap(find.text('Ana Sayfa'));
      await tester.pumpAndSettle();
      expect(app.router.state.uri.path, '/parent');
      expect(find.text('Detaylı gelişim'), findsOneWidget);
    });
  }
  testWidgets(
    'parent home exposes working messages and notification center entries',
    (tester) async {
      final app = await pumpParent(tester, '/parent');
      await tester.tap(find.byTooltip('Mesajlar'));
      await tester.pumpAndSettle();
      expect(app.router.state.uri.path, '/messages');
      app.router.go('/parent');
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Bildirimler'));
      await tester.pumpAndSettle();
      expect(app.router.state.uri.path, '/notifications');
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('wrong-role route redirects parent to parent home', (
    tester,
  ) async {
    final app = await pumpParent(tester, '/students');
    expect(app.router.state.uri.path, '/parent');
    expect(find.byType(RoleHeader), findsOneWidget);
    expect(
      find.text(FakeAuthRepository.defaultSession().fullName),
      findsWidgets,
    );
    expect(find.text('Veli'), findsWidgets);
    expect(find.byType(AppBar), findsNothing);
  });
  testWidgets(
    'parent summary with no approved child offers linking instead of data',
    (tester) async {
      await injector.unregister<ParentRepository>();
      injector.registerSingleton<ParentRepository>(
        FakeParentRepository(children: []),
      );
      await pumpParent(tester, '/parent/payments');
      expect(find.text('Henüz onaylı çocuk yok'), findsOneWidget);
      expect(find.text('500 ₺'), findsNothing);
    },
  );
  // Veli Çocuk detayı ÇD1 (2026-12-03): "Ödevler" bağlantısı aynı çocuğu seçili açar.
  testWidgets('/parent/assignments?child= ikinci çocuğun panosunu açar', (
    tester,
  ) async {
    await injector.unregister<ParentRepository>();
    final parents = FakeParentRepository(
      children: [
        for (final (id, name) in [('ada', 'Ada'), ('can', 'Can')])
          ChildLink(
            id: 'link-$id',
            parentUserId: 'test-user',
            studentId: id,
            status: 'Approved',
            isPrimaryContact: true,
            requestedOnUtc: DateTime.utc(2026),
            childDisplayName: name,
          ),
      ],
    );
    injector.registerSingleton<ParentRepository>(parents);

    await pumpParent(tester, '/parent/assignments?child=can');

    expect(parents.dashboardRequests, <String>['can']);
  });
}

Future<AppRouter> pumpParent(WidgetTester tester, String location) async {
  final auth = AuthCubit(
    FakeAuthRepository(
      session: FakeAuthRepository.defaultSession(roles: ['Parent']),
    ),
  );
  await auth.restoreSession();
  final app = AppRouter(
    authCubit: auth,
    initialLocation: location,
    enablePreviewRoutes: false,
  );
  addTearDown(() async {
    app.router.dispose();
    app.dispose();
    await auth.close();
  });
  await tester.pumpWidget(
    BlocProvider.value(
      value: auth,
      child: MaterialApp.router(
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
