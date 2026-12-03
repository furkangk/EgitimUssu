import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/membership/domain/membership_contracts.dart';
import 'package:egitim_ussu_mobile/features/membership/presentation/cubit/membership_cubit.dart';
import 'package:egitim_ussu_mobile/features/membership/presentation/pages/membership_page.dart';
import 'package:egitim_ussu_mobile/features/membership/presentation/pages/paywall_page.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_membership_repository.dart';

/// P09 Task 6 (D-10/D-15): Üyelik ekranı + paywall.
///
/// Sözleşme kontrolleri: iptal düğmesi yalnız yürüyen abonelikte çıkar, satın alma
/// düğmesi (P09 Task 4 gelene kadar) **pasif** kalır ve deneme düğmesi gerçekten
/// `POST /subscriptions/start-trial` çağırır.
void main() {
  group('MembershipPage', () {
    testWidgets('free kullanicida premium CTA ve referans kodu gosterilir', (
      tester,
    ) async {
      final repository = FakeMembershipRepository(
        referral: const ReferralCode(
          code: 'K7MNPQ',
          redemptionCount: 3,
          rewardMonths: 1,
        ),
      );

      await _pump(tester, repository, const MembershipPage());

      expect(find.text('Ücretsiz üyelik'), findsOneWidget);
      expect(find.text("Plus'a geç"), findsOneWidget);
      expect(find.text('K7MNPQ'), findsOneWidget);
      expect(find.text('Aboneliği iptal et'), findsNothing);
    });

    testWidgets(
      'yuruyen abonelikte iptal dugmesi cikar ve onaydan sonra calisir',
      (tester) async {
        final repository = FakeMembershipRepository(
          snapshot: _premium(),
          afterCancel: _premium(status: 'Cancelled'),
        );

        await _pump(tester, repository, const MembershipPage());

        expect(find.text('Plus üyelik aktif'), findsOneWidget);

        await tester.tap(find.text('Aboneliği iptal et'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'İptal et'));
        await tester.pumpAndSettle();

        expect(repository.cancelCalls, 1);
        expect(find.text('Abonelik iptal edildi'), findsOneWidget);
      },
    );

    testWidgets('iptal edilmis abonelikte iptal dugmesi tekrar gosterilmez', (
      tester,
    ) async {
      final repository = FakeMembershipRepository(
        snapshot: _premium(status: 'Cancelled'),
      );

      await _pump(tester, repository, const MembershipPage());

      expect(find.text('Abonelik iptal edildi'), findsOneWidget);
      expect(find.text('Aboneliği iptal et'), findsNothing);
    });

    testWidgets('referans kodu girisi sunucuya buyuk harfle gider', (
      tester,
    ) async {
      final repository = FakeMembershipRepository(
        afterRedeem: _premium(status: 'Active'),
      );

      await _pump(tester, repository, const MembershipPage());

      await tester.enterText(find.byType(TextField), 'k7mnpq');
      await tester.tap(find.widgetWithText(FilledButton, 'Kodu kullan'));
      await tester.pumpAndSettle();

      expect(repository.redeemCalls.single, 'K7MNPQ');
    });
  });

  group('PaywallPage (PL1 vitrin)', () {
    testWidgets(
      'İngilizce vitrin hakları, fiyatı ve deneme düğmesini çevirir',
      (tester) async {
        await _pump(
          tester,
          FakeMembershipRepository(plans: [_monthly()]),
          const PaywallPage(),
          locale: const Locale('en'),
        );
        expect(find.text('Teacher Plus'), findsOneWidget);
        expect(find.text('Unlimited students'), findsOneWidget);
        expect(find.text('Free: up to 5 students'), findsOneWidget);
        expect(find.text('PDF student report'), findsOneWidget);
        expect(find.text('Monthly'), findsOneWidget);
        expect(find.text('Try free for 30 days'), findsOneWidget);
      },
    );

    testWidgets(
      'öğretmen vitrini yalnız kapılı hakları listeler, limit üyelikten okunur',
      (tester) async {
        final repository = FakeMembershipRepository(
          snapshot: _free(maxStudents: 3),
          plans: <MembershipPlan>[_monthly(), _studentPlan()],
        );

        await _pump(tester, repository, const PaywallPage());

        expect(find.text('Öğretmen Plus'), findsOneWidget);
        expect(
          find.text('Öğrenci sınırı kalksın, raporlar PDF olsun'),
          findsOneWidget,
        );
        expect(find.text('Sınırsız öğrenci'), findsOneWidget);
        expect(find.text("Ücretsiz'de en fazla 3 öğrenci"), findsOneWidget);
        expect(find.text('PDF öğrenci raporu'), findsOneWidget);
        // Kapısı olmayan vaatler ve satın alma düğmesi gösterilmez.
        expect(find.text('Reklamsız kullanım'), findsNothing);
        expect(find.text('Satın al (yakında)'), findsNothing);
        // Oturum rolü Teacher; öğrenci planının fiyatı listeye girmez.
        expect(find.text('249 TL'), findsOneWidget);
        expect(find.text('99 TL'), findsNothing);
        expect(find.text('İlk ay ücretsiz'), findsOneWidget);
        expect(
          find.text(
            "Ödeme bilgisi istemez. 30 gün sonra kendiliğinden Ücretsiz'e dönersin.",
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets('öğrenci vitrininde PDF gelişim raporu da listelenir', (
      tester,
    ) async {
      await _pump(
        tester,
        FakeMembershipRepository(plans: <MembershipPlan>[_studentPlan()]),
        const PaywallPage(),
        roles: const <String>['Student'],
      );

      expect(find.text('Öğrenci Plus'), findsOneWidget);
      expect(find.text('Tüm çalışma ve deneme geçmişi'), findsOneWidget);
      expect(find.text("Ücretsiz'de son 30 gün"), findsOneWidget);
      expect(find.text('Hedef net takibi'), findsOneWidget);
      expect(find.text('PDF gelişim raporu'), findsOneWidget);
      expect(find.text('99 TL'), findsOneWidget);
    });

    testWidgets('veli vitrininde üç bildirim hakkı ayrı ayrı yazılır', (
      tester,
    ) async {
      await _pump(
        tester,
        FakeMembershipRepository(plans: <MembershipPlan>[_parentPlan()]),
        const PaywallPage(),
        roles: const <String>['Parent'],
      );

      expect(find.text('Veli Plus'), findsOneWidget);
      expect(find.text('Haftalık gelişim özeti'), findsOneWidget);
      expect(find.text('Ödev uyarıları'), findsOneWidget);
      expect(find.text('Ders ve ödeme bildirimleri'), findsOneWidget);
    });

    testWidgets(
      'aylık ve yıllık birlikteyse yıllık kazanç katalogdan hesaplanır',
      (tester) async {
        await _pump(
          tester,
          FakeMembershipRepository(
            plans: <MembershipPlan>[_monthly(), _yearly()],
          ),
          const PaywallPage(),
        );

        expect(find.text('Yıllık'), findsOneWidget);
        expect(find.text('2.490 TL'), findsOneWidget);
        expect(find.text('2 ay bedava'), findsOneWidget);
        expect(find.text('ayda 207,50 TL'), findsOneWidget);
      },
    );

    testWidgets('tek plan varsa kazanç rozeti ve aylık karşılık çıkmaz', (
      tester,
    ) async {
      await _pump(
        tester,
        FakeMembershipRepository(plans: <MembershipPlan>[_monthly()]),
        const PaywallPage(),
      );

      expect(find.textContaining('bedava'), findsNothing);
      expect(find.textContaining('ayda'), findsNothing);
    });

    testWidgets('plan yoksa boş durum gösterilir', (tester) async {
      await _pump(tester, FakeMembershipRepository(), const PaywallPage());

      expect(find.text('Satışta plan yok'), findsOneWidget);
      expect(find.text('30 gün ücretsiz dene'), findsNothing);
    });

    testWidgets('deneme düğmesi start-trial çağırır, vitrin denemeye geçer', (
      tester,
    ) async {
      final repository = FakeMembershipRepository(
        plans: <MembershipPlan>[_monthly()],
        afterTrial: _premium(
          status: 'Trialing',
          until: DateTime.utc(2027, 1, 1, 9),
        ),
      );

      await _pump(
        tester,
        repository,
        PaywallPage(clock: () => DateTime.utc(2026, 12, 2, 9)),
      );
      await tester.tap(find.text('30 gün ücretsiz dene'));
      await tester.pumpAndSettle();

      expect(repository.trialCalls.single, 'teacher-premium-monthly');
      expect(find.text('Deneme sürüyor'), findsOneWidget);
      expect(find.text('Plus denemen sürüyor'), findsOneWidget);
      expect(
        find.text('1 Ocak 2027 tarihine kadar · 30 gün kaldı'),
        findsOneWidget,
      );
      expect(find.text('30 gün ücretsiz dene'), findsNothing);
      expect(find.text('Üyeliğini yönet'), findsOneWidget);
    });

    testWidgets('denemeyi kullanmış Free üye: düğme yok, kullanıldı notu', (
      tester,
    ) async {
      final repository = FakeMembershipRepository(
        snapshot: _free(hasUsedTrial: true),
        plans: <MembershipPlan>[_monthly()],
      );

      await _pump(tester, repository, const PaywallPage());

      expect(find.text('30 gün ücretsiz dene'), findsNothing);
      expect(find.text('Ücretsiz deneme hakkını kullandın.'), findsOneWidget);
      // Fiyat karosu da artık "İlk ay ücretsiz" vaat etmez.
      expect(find.text('İlk ay ücretsiz'), findsNothing);
      expect(repository.trialCalls, isEmpty);
    });

    testWidgets('Plus üyeye deneme düğmesi gösterilmez, haklar açık yazılır', (
      tester,
    ) async {
      final repository = FakeMembershipRepository(
        snapshot: _premium(),
        plans: <MembershipPlan>[_monthly()],
      );

      await _pump(tester, repository, const PaywallPage());

      expect(find.text('30 gün ücretsiz dene'), findsNothing);
      expect(find.text('Plus üyesin'), findsOneWidget);
      expect(find.text('Tüm Plus hakların açık'), findsOneWidget);
      expect(find.text('Açık'), findsNWidgets(2));
      expect(find.text('Üyeliğini yönet'), findsOneWidget);
    });
  });

  group('Üyelik ↔ Plus\'a geç geçişi', () {
    testWidgets('Üyelik ekranından açılan vitrin Üyelik\'e geri döner, '
        'ikinci kopya itilmez', (tester) async {
      await _pumpRouter(tester, FakeMembershipRepository(plans: [_monthly()]));

      await tester.tap(find.text("Plus'a geç"));
      await tester.pumpAndSettle();
      expect(find.byType(PaywallPage), findsOneWidget);

      await tester.tap(find.text('Arkadaşını getir'));
      await tester.pumpAndSettle();

      expect(find.byType(PaywallPage), findsNothing);
      expect(find.byType(MembershipPage, skipOffstage: false), findsOneWidget);
    });

    testWidgets('başka ekrandan açılan vitrin Üyelik ekranını iter', (
      tester,
    ) async {
      await _pumpRouter(
        tester,
        FakeMembershipRepository(plans: [_monthly()]),
        initialLocation: '/membership/paywall',
      );

      await tester.tap(find.text('Arkadaşını getir'));
      await tester.pumpAndSettle();

      expect(find.byType(MembershipPage), findsOneWidget);
    });
  });
}

Future<void> _pump(
  WidgetTester tester,
  FakeMembershipRepository repository,
  Widget page, {
  Locale locale = const Locale('tr', 'TR'),
  List<String> roles = const <String>['Teacher'],
}) async {
  // Ekranlar uzun listeler; varsayılan 800x600 tuvalde alt bölümler hiç
  // kurulmaz ve düğmeler dokunulamaz kalırdı. Tuval bir telefon boyuna açılır.
  tester.view.physicalSize = const Size(1000, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final authCubit = AuthCubit(
    FakeAuthRepository(
      session: FakeAuthRepository.defaultSession(roles: roles),
    ),
  );
  await authCubit.restoreSession();
  final membershipCubit = MembershipCubit(repository);
  await membershipCubit.load(role: membershipRoleFor(roles));

  await tester.pumpWidget(
    MultiBlocProvider(
      providers: <BlocProvider<dynamic>>[
        BlocProvider<AuthCubit>.value(value: authCubit),
        BlocProvider<MembershipCubit>.value(value: membershipCubit),
      ],
      // `DateFormat(..., 'tr_TR')` tarih sembollerini `GlobalMaterialLocalizations`
      // yüklerken hazırlar; test uygulaması bu yüzden gerçek `app.dart` kurulumunu
      // birebir taklit eder (aksi hâlde `LocaleDataException` atar).
      child: MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: page,
      ),
    ),
  );
  await tester.pumpAndSettle();

  addTearDown(() async {
    await membershipCubit.close();
    await authCubit.close();
  });
}

/// Router üzerinden Üyelik ↔ Plus'a geç geçişini sınar (yığın döngüsü olmamalı).
Future<void> _pumpRouter(
  WidgetTester tester,
  FakeMembershipRepository repository, {
  String initialLocation = '/membership',
}) async {
  tester.view.physicalSize = const Size(1000, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final authCubit = AuthCubit(
    FakeAuthRepository(session: FakeAuthRepository.defaultSession()),
  );
  await authCubit.restoreSession();
  final membershipCubit = MembershipCubit(repository);
  await membershipCubit.load(role: 'Teacher');

  final router = GoRouter(
    initialLocation: initialLocation,
    routes: <RouteBase>[
      GoRoute(
        path: '/membership',
        builder: (context, state) => const MembershipPage(),
      ),
      GoRoute(
        path: '/membership/paywall',
        builder: (context, state) => PaywallPage(
          fromMembership: state.uri.queryParameters['from'] == 'membership',
        ),
      ),
    ],
  );

  await tester.pumpWidget(
    MultiBlocProvider(
      providers: <BlocProvider<dynamic>>[
        BlocProvider<AuthCubit>.value(value: authCubit),
        BlocProvider<MembershipCubit>.value(value: membershipCubit),
      ],
      child: MaterialApp.router(
        locale: const Locale('tr', 'TR'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();

  addTearDown(() async {
    router.dispose();
    await membershipCubit.close();
    await authCubit.close();
  });
}

MembershipSnapshot _free({int maxStudents = 5, bool hasUsedTrial = false}) =>
    MembershipSnapshot(
      tier: 'Free',
      effectiveUntilUtc: null,
      planCode: null,
      subscriptionStatus: hasUsedTrial ? 'Expired' : null,
      hasUsedTrial: hasUsedTrial,
      entitlement: MembershipEntitlement(
        tier: 'Free',
        effectiveUntilUtc: null,
        maxStudents: maxStudents,
        canSeeAds: true,
        detailedAnalytics: false,
        pdfReports: false,
        richNotifications: false,
      ),
    );

MembershipSnapshot _premium({String status = 'Active', DateTime? until}) =>
    MembershipSnapshot(
      tier: 'Premium',
      effectiveUntilUtc: until ?? DateTime.utc(2026, 10, 4),
      planCode: 'teacher-premium-monthly',
      subscriptionStatus: status,
      entitlement: const MembershipEntitlement(
        tier: 'Premium',
        effectiveUntilUtc: null,
        maxStudents: 2147483647,
        canSeeAds: false,
        detailedAnalytics: true,
        pdfReports: true,
        richNotifications: true,
      ),
    );

MembershipPlan _monthly() => const MembershipPlan(
  id: 'plan-1',
  code: 'teacher-premium-monthly',
  role: 'Teacher',
  tier: 'Premium',
  period: 'Monthly',
  price: 249,
  currency: 'TRY',
  trialDays: 30,
  isActive: true,
);

MembershipPlan _studentPlan() => const MembershipPlan(
  id: 'plan-3',
  code: 'student-premium-monthly',
  role: 'Student',
  tier: 'Premium',
  period: 'Monthly',
  price: 99,
  currency: 'TRY',
  trialDays: 30,
  isActive: true,
);

MembershipPlan _yearly() => const MembershipPlan(
  id: 'plan-2',
  code: 'teacher-premium-yearly',
  role: 'Teacher',
  tier: 'Premium',
  period: 'Yearly',
  price: 2490,
  currency: 'TRY',
  trialDays: 0,
  isActive: true,
);

MembershipPlan _parentPlan() => const MembershipPlan(
  id: 'plan-5',
  code: 'parent-premium-monthly',
  role: 'Parent',
  tier: 'Premium',
  period: 'Monthly',
  price: 99,
  currency: 'TRY',
  trialDays: 30,
  isActive: true,
);
