import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/core/routing/app_router.dart';
import 'package:egitim_ussu_mobile/core/theme/app_theme.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/membership/domain/membership_contracts.dart';
import 'package:egitim_ussu_mobile/features/membership/presentation/cubit/membership_cubit.dart';
import 'package:egitim_ussu_mobile/features/notifications/domain/notification_contracts.dart';
import 'package:egitim_ussu_mobile/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fake_membership_repository.dart';
import '../../../helpers/fake_parent_repository.dart';
import '../../../helpers/screen_audit_fixture.dart';

const _premium = MembershipSnapshot(
  tier: kMembershipTierPremium,
  effectiveUntilUtc: null,
  planCode: 'premium',
  subscriptionStatus: 'Active',
  entitlement: MembershipEntitlement(
    tier: kMembershipTierPremium,
    effectiveUntilUtc: null,
    maxStudents: 100,
    canSeeAds: false,
    detailedAnalytics: true,
    pdfReports: true,
    richNotifications: true,
  ),
);

typedef _Saved = ({int daily, int? weekly, double? net, String? subject});

class _GoalsStudy extends Fake implements StudyRepository {
  _GoalsStudy({this.goal, this.lastNet = 26});

  StudyGoal? goal;
  final double? lastNet;
  final int today = 45;
  final int week = 200;
  final List<_Saved> saved = <_Saved>[];
  ApiException? failNext;

  @override
  Future<StudyDashboard> getDashboard(String studentId) async => StudyDashboard(
    studentId: studentId,
    todayEffectiveMinutes: today,
    todayGoalMinutes: goal?.dailyGoalMinutes ?? 0,
    todayGoalMet: false,
    weekEffectiveMinutes: week,
    currentStreakDays: 0,
    longestStreakDays: 0,
    recentSessions: const <StudySession>[],
    recentAchievements: const <StudyAchievement>[],
    activeGoal: goal,
    lastTest: lastNet == null
        ? null
        : TestResult(
            id: 'test',
            subject: 'Matematik',
            testType: 'Practice',
            totalQuestions: 40,
            correct: 28,
            wrong: 8,
            blank: 4,
            net: lastNet!,
            takenOnUtc: DateTime.utc(2026, 11, 20),
          ),
  );

  @override
  Future<StudyGoal> updateGoals(
    String studentId, {
    required int dailyGoalMinutes,
    int? weeklyGoalMinutes,
    double? targetNet,
    String? subject,
  }) async {
    saved.add((
      daily: dailyGoalMinutes,
      weekly: weeklyGoalMinutes,
      net: targetNet,
      subject: subject,
    ));
    final failure = failNext;
    if (failure != null) {
      failNext = null;
      throw failure;
    }
    return goal = StudyGoal(
      dailyGoalMinutes: dailyGoalMinutes,
      weeklyGoalMinutes: weeklyGoalMinutes,
      targetNet: targetNet,
      subject: subject,
      streakThresholdPercent: goal?.streakThresholdPercent ?? 60,
    );
  }
}

_GoalsStudy _standard({int threshold = 60, double? targetNet = 30}) =>
    _GoalsStudy(
      goal: StudyGoal(
        dailyGoalMinutes: 60,
        weeklyGoalMinutes: 360,
        targetNet: targetNet,
        streakThresholdPercent: threshold,
      ),
    );

Future<AppRouter> _pump(
  WidgetTester tester, {
  _GoalsStudy? study,
  bool premium = false,
  String location = '/student/goals-overview',
  Size size = const Size(390, 1600),
  double scale = 1,
  String locale = 'tr',
  List<ChildLink>? parentLinks,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final fakeAuth = registerAuditRepositories('Student');
  await injector.unregister<StudyRepository>();
  injector.registerSingleton<StudyRepository>(study ?? _standard());
  if (parentLinks != null) {
    await injector.unregister<ParentRepository>();
    injector.registerSingleton<ParentRepository>(
      FakeParentRepository(children: parentLinks),
    );
  }
  final auth = AuthCubit(fakeAuth);
  await auth.restoreSession();
  final membership = MembershipCubit(
    FakeMembershipRepository(snapshot: premium ? _premium : null),
  );
  await membership.load();
  final notifications = NotificationsCubit(injector<NotificationRepository>());
  final app = AppRouter(
    authCubit: auth,
    initialLocation: location,
    enablePreviewRoutes: false,
  );
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider<AuthCubit>.value(value: auth),
        BlocProvider<NotificationsCubit>.value(value: notifications),
        BlocProvider<MembershipCubit>.value(value: membership),
      ],
      child: MaterialApp.router(
        theme: AppTheme.lightTheme,
        locale: Locale(locale),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: app.router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    app.dispose();
    await auth.close();
    await notifications.close();
    await membership.close();
  });
  return app;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder _edit(String kind) => find.byKey(ValueKey<String>('goal-edit-$kind'));
final Finder _plus = find.byKey(const ValueKey<String>('goal-plus'));
final Finder _minus = find.byKey(const ValueKey<String>('goal-minus'));
final Finder _switch = find.byKey(const ValueKey<String>('goal-switch'));

void main() {
  tearDown(injector.reset);

  testWidgets('kalem → + → Kaydet günlük 65 gönderir, diğer hedefler aynen', (
    tester,
  ) async {
    final study = _standard();
    await _pump(tester, study: study);

    await _tap(tester, _edit('daily'));
    expect(find.text('Günde'), findsOneWidget);
    await _tap(tester, _plus);
    expect(find.text('1 sa 5 dk'), findsOneWidget);
    await _tap(tester, find.text('Kaydet'));

    expect(study.saved, hasLength(1));
    expect(study.saved.single.daily, 65);
    expect(study.saved.single.weekly, 360);
    expect(study.saved.single.net, 30);
    expect(find.text('Günlük hedef kaydedildi'), findsOneWidget);
    expect(find.text('Kaydet'), findsNothing);
    expect(find.text('1 sa 5 dk'), findsOneWidget);
  });

  testWidgets('ardışık kayıtlar kayıtlı net hedefini aynen geri gönderir', (
    tester,
  ) async {
    final study = _standard(targetNet: 30.5);
    await _pump(tester, study: study);

    await _tap(tester, _edit('daily'));
    await _tap(tester, _plus);
    await _tap(tester, find.text('Kaydet'));
    await _tap(tester, _edit('weekly'));
    await _tap(tester, _switch);
    expect(find.text('Haftada'), findsNothing);
    await _tap(tester, find.text('Kaydet'));

    expect(study.saved, hasLength(2));
    expect(study.saved[1].daily, 65);
    expect(study.saved[1].weekly, isNull);
    expect(study.saved[1].net, 30.5);
    expect(find.text('Haftalık hedef kaldırıldı'), findsOneWidget);
    expect(
      find.textContaining('Haftalık hedef koymadın. Bu hafta şimdiye kadar'),
      findsOneWidget,
    );
  });

  testWidgets('ücretsiz üyede net kartı kilitli ve Premium\'a geç görünür', (
    tester,
  ) async {
    final app = await _pump(tester);

    expect(find.text('Deneme neti hedefi'), findsOneWidget);
    expect(find.text('Premium'), findsOneWidget);
    expect(_edit('net'), findsNothing);
    expect(find.text('30 net'), findsNothing);
    expect(
      find.text(
        'Deneme netine hedef koy; her denemeden sonra hedefine ne kadar '
        'kaldığını gör. Son denemen: 26 net.',
      ),
      findsOneWidget,
    );
    await _tap(tester, find.text("Premium'a geç"));
    expect(
      app.router.routerDelegate.currentConfiguration.last.matchedLocation,
      '/membership/paywall',
    );
  });

  testWidgets('aynı anda tek düzenleyici açık; Vazgeç kaydetmeden kapatır', (
    tester,
  ) async {
    final study = _standard();
    await _pump(tester, study: study, premium: true);

    await _tap(tester, _edit('daily'));
    expect(find.text('Kaydet'), findsOneWidget);
    expect(_edit('daily'), findsNothing);

    await _tap(tester, _edit('weekly'));
    expect(find.text('Kaydet'), findsOneWidget);
    expect(find.text('Haftada'), findsOneWidget);
    expect(find.text('Günde'), findsNothing);
    expect(_edit('daily'), findsOneWidget);

    await _tap(tester, _edit('net'));
    expect(find.text('Kaydet'), findsOneWidget);
    expect(find.text('Hedef'), findsOneWidget);
    expect(find.text('Haftada'), findsNothing);

    await _tap(tester, _plus);
    await _tap(tester, find.text('Vazgeç'));
    expect(find.text('Kaydet'), findsNothing);
    expect(study.saved, isEmpty);
    expect(find.text('30 net'), findsOneWidget);
  });

  testWidgets('/study/goals /student/goals-overview\'a yönlenir', (
    tester,
  ) async {
    final app = await _pump(tester, location: '/study/goals?studentId=student');
    expect(
      app.router.routeInformationProvider.value.uri.path,
      '/student/goals-overview',
    );
    expect(find.text('Günlük hedef'), findsOneWidget);
    expect(find.text('Kimler görebilir?'), findsOneWidget);
  });

  testWidgets('kartlar ilerleme açıklamasını ve oranı gösterir', (
    tester,
  ) async {
    await _pump(tester, premium: true);

    expect(find.text('1 sa'), findsOneWidget);
    expect(find.text('Bugün 15 dk kaldı'), findsOneWidget);
    expect(find.text('45 dk / 1 sa'), findsOneWidget);
    expect(find.text('6 sa'), findsOneWidget);
    expect(find.text('Bu hafta 2 sa 40 dk kaldı'), findsOneWidget);
    expect(find.text('3 sa 20 dk / 6 sa'), findsOneWidget);
    expect(find.text('30 net'), findsOneWidget);
    expect(find.text('Son deneme 26 net · 4 net kaldı'), findsOneWidget);
    expect(find.text('26 / 30 net'), findsOneWidget);
    expect(find.text('Kimler görebilir?'), findsOneWidget);
    expect(
      find.text(
        'Anahtarı değiştirdiğinde hemen kaydedilir. '
        'Gizlilik ayarlarında da aynı seçimler görünür.',
      ),
      findsOneWidget,
    );
    // Gelecekteki (backend'i olmayan) hedef kartları yok.
    expect(find.text('Aylık hedef'), findsNothing);
    expect(find.text('Üniversite hedefi'), findsNothing);
  });

  testWidgets('hedefe ulaşılınca açıklamalar değişir', (tester) async {
    await _pump(
      tester,
      premium: true,
      study: _GoalsStudy(
        goal: const StudyGoal(
          dailyGoalMinutes: 30,
          weeklyGoalMinutes: 120,
          targetNet: 20,
        ),
      ),
    );
    expect(find.text('Bugün hedefe ulaştın'), findsOneWidget);
    expect(find.text('Bu hafta hedefe ulaştın'), findsOneWidget);
    expect(find.text('Son denemede hedefe ulaştın'), findsOneWidget);
  });

  testWidgets('seri ipucu sunucudaki eşiği kullanır', (tester) async {
    await _pump(
      tester,
      study: _GoalsStudy(
        goal: const StudyGoal(
          dailyGoalMinutes: 60,
          weeklyGoalMinutes: 360,
          streakThresholdPercent: 75,
        ),
      ),
    );
    await _tap(tester, _edit('daily'));
    expect(
      find.text('Günün seriye sayılması için en az 45 dk çalışman gerekir.'),
      findsOneWidget,
    );
    await _tap(tester, _plus);
    expect(
      find.text('Günün seriye sayılması için en az 49 dk çalışman gerekir.'),
      findsOneWidget,
    );
    await _tap(tester, _edit('weekly'));
    expect(find.text('Günlük hedefinle haftada 7 sa eder.'), findsOneWidget);
  });

  testWidgets('stepper sınırda durur', (tester) async {
    await _pump(
      tester,
      study: _GoalsStudy(
        goal: const StudyGoal(dailyGoalMinutes: 10, weeklyGoalMinutes: 360),
      ),
    );
    await _tap(tester, _edit('daily'));
    await _tap(tester, _minus);
    expect(find.text('10 dk'), findsWidgets);
    await _tap(tester, _plus);
    expect(find.text('15 dk'), findsOneWidget);
  });

  testWidgets('haftalık hedef yoksa açıklama görünür, anahtar 300 ile açar', (
    tester,
  ) async {
    final study = _GoalsStudy(
      goal: const StudyGoal(dailyGoalMinutes: 60),
      lastNet: null,
    );
    await _pump(tester, study: study, premium: true);

    expect(
      find.text(
        'Haftalık hedef koymadın. Bu hafta şimdiye kadar 3 sa 20 dk çalıştın.',
      ),
      findsOneWidget,
    );
    expect(find.text('Net hedefi koymadın.'), findsOneWidget);
    expect(find.text('Yok'), findsNWidgets(2));

    await _tap(tester, _edit('weekly'));
    expect(find.text('Haftada'), findsNothing);
    await _tap(tester, _switch);
    expect(find.text('5 sa'), findsOneWidget);
    await _tap(tester, find.text('Kaydet'));
    expect(study.saved.single.weekly, 300);
    expect(study.saved.single.daily, 60);
    expect(find.text('Haftalık hedef kaydedildi'), findsOneWidget);
  });

  testWidgets('premium net hedefi kaydeder ve kaldırır', (tester) async {
    final study = _standard();
    await _pump(tester, study: study, premium: true);

    await _tap(tester, _edit('net'));
    await _tap(tester, _plus);
    expect(find.text('31 net'), findsOneWidget);
    await _tap(tester, find.text('Kaydet'));
    expect(study.saved.last.net, 31);
    expect(study.saved.last.daily, 60);
    expect(study.saved.last.weekly, 360);
    expect(find.text('Net hedefi kaydedildi'), findsOneWidget);

    await _tap(tester, _edit('net'));
    await _tap(tester, _switch);
    await _tap(tester, find.text('Kaydet'));
    expect(study.saved.last.net, isNull);
    expect(find.text('Net hedefi kaldırıldı'), findsOneWidget);
    expect(
      find.text('Net hedefi koymadın. Son denemen: 26 net.'),
      findsOneWidget,
    );
  });

  testWidgets('hedef yokken ilk kayıt günlük hedef oluşturur', (tester) async {
    final study = _GoalsStudy();
    await _pump(tester, study: study);

    expect(find.text('Yok'), findsNWidgets(2));
    expect(
      find.text('Günlük hedef koymadın. Bugün şimdiye kadar 45 dk çalıştın.'),
      findsOneWidget,
    );
    await _tap(tester, _edit('daily'));
    expect(find.text('1 sa'), findsOneWidget);
    await _tap(tester, find.text('Kaydet'));
    expect(study.saved.single.daily, 60);
    expect(study.saved.single.weekly, isNull);
    expect(study.saved.single.net, isNull);
  });

  testWidgets('kayıt hatası düzenleyiciyi ve taslağı korur', (tester) async {
    final study = _standard()
      ..failNext = const ApiException(message: 'Sunucuya ulaşılamadı');
    await _pump(tester, study: study);

    await _tap(tester, _edit('daily'));
    await _tap(tester, _plus);
    await _tap(tester, find.text('Kaydet'));
    expect(find.text('Sunucuya ulaşılamadı'), findsOneWidget);
    expect(find.text('Günlük hedef kaydedildi'), findsNothing);
    expect(find.text('Kaydet'), findsOneWidget);
    expect(find.text('1 sa 5 dk'), findsOneWidget);
  });

  testWidgets(
    'paylaşım kartı veliyi profil kimliğiyle bulur, anahtar kaydı bildirir',
    (tester) async {
      // Oturum kullanıcısı `test-user`, öğrenci profili `student`: veli bağı
      // yalnız profil kimliğiyle bulunur.
      await _pump(
        tester,
        parentLinks: <ChildLink>[
          ChildLink(
            id: 'link',
            parentUserId: 'parent-user',
            studentId: 'student',
            status: 'Approved',
            isPrimaryContact: true,
            requestedOnUtc: DateTime.utc(2026, 11, 1),
            parentDisplayName: 'Ayşe Yılmaz',
          ),
        ],
      );
      expect(find.text('Ayşe Yılmaz · ikisini de görür'), findsOneWidget);

      await _tap(tester, find.byKey(const ValueKey('sharing-parent-tests')));
      expect(find.text('Paylaşım güncellendi'), findsOneWidget);
    },
  );

  for (final scale in <double>[1.0, 1.2, 1.3, 1.5, 1.7]) {
    testWidgets('adımlarken − / + yerinde kalır (yazı ölçeği $scale)', (
      tester,
    ) async {
      await _pump(
        tester,
        scale: scale,
        study: _GoalsStudy(
          goal: const StudyGoal(dailyGoalMinutes: 60, weeklyGoalMinutes: 600),
        ),
      );
      await _tap(tester, _edit('weekly'));
      for (var i = 0; i < 3; i++) {
        final Offset before = tester.getCenter(_plus);
        await tester.tap(_plus);
        await tester.pumpAndSettle();
        expect(tester.getCenter(_plus), before, reason: 'adım $i');
      }
      expect(tester.takeException(), isNull);
    });
  }

  for (final locale in <String>['tr', 'en']) {
    testWidgets('dar ekran ve büyük yazıda düzenleyiciler taşmaz ($locale)', (
      tester,
    ) async {
      await _pump(
        tester,
        premium: true,
        size: const Size(320, 568),
        scale: 1.5,
        locale: locale,
        study: _GoalsStudy(
          goal: const StudyGoal(
            dailyGoalMinutes: 475,
            weeklyGoalMinutes: 990,
            targetNet: 118,
          ),
        ),
      );
      for (final kind in <String>['daily', 'weekly', 'net']) {
        await _tap(tester, _edit(kind));
        await _tap(tester, _plus);
        expect(tester.takeException(), isNull, reason: kind);
      }
    });
  }
}
