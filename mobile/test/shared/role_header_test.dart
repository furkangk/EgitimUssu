import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/role_header/header_profile_cubit.dart';
import 'package:egitim_ussu_mobile/shared/widgets/role_header.dart';
import 'package:egitim_ussu_mobile/shared/widgets/role_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../helpers/fake_auth_repository.dart';
import '../helpers/fake_notification_repository.dart';

class _FixedProfile extends HeaderProfileCubit {
  _FixedProfile(HeaderProfileState s) {
    emit(s);
  }
}

Future<void> _pump(
  WidgetTester tester, {
  List<String> roles = const ['Student'],
  String fullName = 'Test Kullanici',
  HeaderProfileState? profile,
  bool withProfileCubit = true,
  bool withAuth = true,
  int unread = 0,
  Widget? child,
  Size size = const Size(400, 800),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final auth = AuthCubit(
    FakeAuthRepository(
      session: FakeAuthRepository.defaultSession(
        roles: roles,
        fullName: fullName,
      ),
    ),
  );
  await auth.restoreSession();
  addTearDown(auth.close);
  final notifications = NotificationsCubit(FakeNotificationRepository());
  notifications.setUnreadCount(unread);
  addTearDown(notifications.close);
  final header = profile == null ? null : _FixedProfile(profile);
  addTearDown(() => header?.close());
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        if (withAuth) BlocProvider<AuthCubit>.value(value: auth),
        BlocProvider<NotificationsCubit>.value(value: notifications),
        if (withProfileCubit && header != null)
          BlocProvider<HeaderProfileCubit>.value(value: header),
      ],
      child: MaterialApp(
        locale: const Locale('tr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, c) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: c!,
        ),
        home: child ?? const RoleScaffold(body: SizedBox()),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('öğrenci: ad, sınıf ve rol hapı görünür', (tester) async {
    await _pump(
      tester,
      fullName: 'Ece Yıldız',
      profile: const HeaderProfileState(
        role: HeaderRole.student,
        gradeLevel: '12',
      ),
    );
    expect(find.text('12. sınıf'), findsOneWidget);
    expect(find.text('Öğrenci'), findsOneWidget);
    expect(find.text('Ece Yıldız'), findsOneWidget);
  });

  testWidgets('öğretmen: branş hapı', (tester) async {
    await _pump(
      tester,
      roles: ['Teacher'],
      profile: const HeaderProfileState(
        role: HeaderRole.teacher,
        subject: 'Matematik',
      ),
    );
    expect(find.text('Matematik'), findsOneWidget);
    expect(find.text('Öğretmen'), findsOneWidget);
  });

  testWidgets('veli: çocuk sayısı ve Mesajlar düğmesi', (tester) async {
    await _pump(
      tester,
      roles: ['Parent'],
      profile: const HeaderProfileState(role: HeaderRole.parent, childCount: 2),
    );
    expect(find.text('2 çocuk'), findsOneWidget);
    expect(find.byTooltip('Mesajlar'), findsOneWidget);
  });

  testWidgets('okunmamış 0 iken rozet yok, 120 iken 99+', (tester) async {
    await _pump(tester, unread: 0);
    expect(find.text('99+'), findsNothing);
    expect(find.text('0'), findsNothing);
    await _pump(tester, unread: 120);
    expect(find.text('99+'), findsOneWidget);
  });

  testWidgets('HeaderProfileCubit sağlanmamışsa çökmez, yalnız rol hapı', (
    tester,
  ) async {
    await _pump(tester, withProfileCubit: false);
    expect(find.text('Öğrenci'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AuthCubit de yoksa çökmez', (tester) async {
    await _pump(
      tester,
      withAuth: false,
      profile: const HeaderProfileState(role: HeaderRole.student),
    );
    expect(find.text('Öğrenci'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('itilen ekranda da geri düğmesi çizilmez', (tester) async {
    await _pump(
      tester,
      child: Builder(
        builder: (context) => RoleScaffold(
          body: TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const RoleScaffold(body: Text('ikinci')),
              ),
            ),
            child: const Text('git'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('git'));
    await tester.pumpAndSettle();
    expect(find.text('ikinci'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back), findsNothing);
    expect(find.byIcon(Icons.arrow_back_ios_new_rounded), findsNothing);
    expect(find.byType(BackButton), findsNothing);
  });

  testWidgets('320 genişlik, 1.5 ölçek: veli başlığı taşmaz', (tester) async {
    await _pump(
      tester,
      roles: ['Parent'],
      fullName: 'Ayşegül Karaosmanoğlu Yılmaz',
      size: const Size(320, 568),
      textScale: 1.5,
      unread: 120,
      profile: const HeaderProfileState(
        role: HeaderRole.parent,
        childCount: 12,
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.byTooltip('Mesajlar'), findsOneWidget);
    expect(find.byTooltip('Bildirimler'), findsOneWidget);
  });

  testWidgets('eylemler en fazla 2 ile sınırlanır; semanticTitle header', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pump(
      tester,
      child: RoleScaffold(
        semanticTitle: 'Ayarlar',
        actions: [
          for (final i in [1, 2, 3])
            RoleHeaderAction(icon: Icons.add, tooltip: 'e$i', onPressed: () {}),
        ],
        body: const SizedBox(),
      ),
    );
    expect(find.byTooltip('e1'), findsOneWidget);
    expect(find.byTooltip('e2'), findsOneWidget);
    expect(find.byTooltip('e3'), findsNothing);
    final node = tester.getSemantics(find.byType(RoleHeader));
    expect(node.label, contains('Ayarlar'));
    expect(node.getSemanticsData().flagsCollection.isHeader, isTrue);
    handle.dispose();
  });

  testWidgets(
    'sistem üst boşluğu yalnız başlıkta: gövdedeki ListView başlığın hemen altında başlar',
    (tester) async {
      tester.view.padding = const FakeViewPadding(top: 40);
      addTearDown(tester.view.resetPadding);
      await _pump(
        tester,
        child: RoleScaffold(
          body: ListView(
            children: const <Widget>[SizedBox(key: Key('ilk'), height: 50)],
          ),
        ),
      );
      final headerBottom = tester.getRect(find.byType(RoleHeader)).bottom;
      expect(tester.getTopLeft(find.byKey(const Key('ilk'))).dy, headerBottom);
      // Başlık sistem çubuğunu yine kendisi karşılar.
      expect(tester.getRect(find.byType(RoleHeader)).top, 0);
    },
  );

  testWidgets('başlık düğmesinde ipucu ekran okuyucuda ikinci kez okunmaz', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pump(tester);
    // Etiket ve ipucu birlikte "Bildirimler" kelimesini tam bir kez taşır.
    var mentions = 0;
    bool visit(SemanticsNode node) {
      final data = node.getSemanticsData();
      if (data.label.contains('Bildirimler')) mentions++;
      if (data.tooltip.contains('Bildirimler')) mentions++;
      node.visitChildren(visit);
      return true;
    }

    visit(
      tester
          .binding
          .renderViews
          .first
          .owner!
          .semanticsOwner!
          .rootSemanticsNode!,
    );
    expect(mentions, 1);
    handle.dispose();
  });

  group('hedef zaten açıksa aynı ekran tekrar itilmez', () {
    Future<GoRouter> pumpRouter(
      WidgetTester tester, {
      required List<String> roles,
      required String target,
    }) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final auth = AuthCubit(
        FakeAuthRepository(
          session: FakeAuthRepository.defaultSession(roles: roles),
        ),
      );
      await auth.restoreSession();
      addTearDown(auth.close);
      final notifications = NotificationsCubit(FakeNotificationRepository());
      addTearDown(notifications.close);
      final router = GoRouter(
        routes: <RouteBase>[
          GoRoute(
            path: '/',
            builder: (_, _) => const RoleScaffold(body: Text('ana')),
          ),
          GoRoute(
            path: target,
            builder: (_, _) => const RoleScaffold(body: Text('hedef')),
          ),
        ],
      );
      addTearDown(router.dispose);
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
      return router;
    }

    Future<void> tapTwiceThenPop(
      WidgetTester tester,
      GoRouter router,
      Finder button,
    ) async {
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.text('hedef'), findsOneWidget);
      await tester.tap(button);
      await tester.pumpAndSettle();
      router.pop();
      await tester.pumpAndSettle();
      expect(find.text('ana'), findsOneWidget);
    }

    testWidgets('zil → /notifications', (tester) async {
      final router = await pumpRouter(
        tester,
        roles: ['Student'],
        target: '/notifications',
      );
      await tapTwiceThenPop(tester, router, find.byTooltip('Bildirimler'));
    });

    testWidgets('veli Mesajlar → /messages', (tester) async {
      final router = await pumpRouter(
        tester,
        roles: ['Parent'],
        target: '/messages',
      );
      await tapTwiceThenPop(tester, router, find.byTooltip('Mesajlar'));
    });

    testWidgets('öğretmen avatarı → /teacher-profile', (tester) async {
      final router = await pumpRouter(
        tester,
        roles: ['Teacher'],
        target: '/teacher-profile',
      );
      await tapTwiceThenPop(tester, router, find.bySemanticsLabel('Profil'));
    });
  });

  test('çocuk sayısı hapı: en tekil/çoğul, tr sayı + çocuk', () {
    final en = lookupAppLocalizations(const Locale('en'));
    expect(en.rolehdr_children(1), '1 child');
    expect(en.rolehdr_children(3), '3 children');
    final tr = lookupAppLocalizations(const Locale('tr'));
    expect(tr.rolehdr_children(1), '1 çocuk');
    expect(tr.rolehdr_children(3), '3 çocuk');
  });
}
