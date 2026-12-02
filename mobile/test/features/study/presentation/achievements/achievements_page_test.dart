import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/pages/achievements_page.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../../../helpers/fake_auth_repository.dart';
import '../../../../helpers/fake_notification_repository.dart';

final DateTime _now = DateTime(2026, 11, 26, 15, 40);

StudyAchievement _a(
  String code,
  String title,
  String description,
  String category,
  int threshold,
  int current,
  String icon, {
  DateTime? earnedOn,
}) => StudyAchievement(
  code: code,
  title: title,
  description: description,
  category: category,
  threshold: threshold,
  earned: earnedOn != null,
  currentValue: current,
  iconKey: icon,
  earnedOnUtc: earnedOn?.toUtc(),
);

List<StudyAchievement> _elif() => <StudyAchievement>[
  _a(
    'FIRST_SESSION',
    'İlk Adım',
    'İlk çalışma seansını tamamladın.',
    'Consistency',
    1,
    42,
    'flag',
    earnedOn: DateTime(2026, 9, 3, 18),
  ),
  _a(
    'SESSIONS_10',
    'Düzenli Çalışan',
    '10 çalışma seansı tamamladın.',
    'Consistency',
    10,
    42,
    'event_repeat',
    earnedOn: DateTime(2026, 9, 14, 18),
  ),
  _a(
    'STREAK_3',
    '3 Günlük Seri',
    '3 gün üst üste çalıştın.',
    'Streak',
    3,
    7,
    'local_fire_department',
    earnedOn: DateTime(2026, 9, 18, 20),
  ),
  _a(
    'STREAK_7',
    '7 Günlük Seri',
    '7 gün üst üste çalıştın.',
    'Streak',
    7,
    7,
    'local_fire_department',
    earnedOn: DateTime(2026, 11, 26, 15, 10),
  ),
  _a(
    'STREAK_30',
    '30 Günlük Seri',
    '30 gün üst üste çalıştın.',
    'Streak',
    30,
    7,
    'whatshot',
  ),
  _a(
    'HOURS_10',
    '10 Saat',
    'Toplam 10 saat çalıştın.',
    'StudyTime',
    600,
    1840,
    'schedule',
    earnedOn: DateTime(2026, 10, 2, 19),
  ),
  _a(
    'HOURS_50',
    '50 Saat',
    'Toplam 50 saat çalıştın.',
    'StudyTime',
    3000,
    1840,
    'schedule',
  ),
  _a(
    'HOURS_100',
    '100 Saat',
    'Toplam 100 saat çalıştın.',
    'StudyTime',
    6000,
    1840,
    'military_tech',
  ),
  _a(
    'FIRST_TEST',
    'İlk Deneme',
    'İlk denemeni girdin.',
    'TestPerformance',
    1,
    6,
    'quiz',
    earnedOn: DateTime(2026, 9, 16, 17),
  ),
  _a(
    'TESTS_10',
    'Deneme Avcısı',
    '10 deneme girdin.',
    'TestPerformance',
    10,
    6,
    'fact_check',
  ),
];

void main() {
  tearDown(injector.reset);

  Future<(_Repo, List<String>, GoRouter)> pump(
    WidgetTester tester, {
    bool narrow = false,
    int failures = 0,
    List<StudyAchievement>? items,
  }) async {
    tester.view.physicalSize = narrow
        ? const Size(320, 4000)
        : const Size(1000, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final _Repo repo = _Repo(items ?? _elif(), failures: failures);
    injector.registerSingleton<StudyRepository>(repo);
    final AuthCubit auth = AuthCubit(
      FakeAuthRepository(
        session: FakeAuthRepository.defaultSession(roles: <String>['Student']),
      ),
    );
    await auth.restoreSession();
    addTearDown(auth.close);
    final NotificationsCubit notifications = NotificationsCubit(
      FakeNotificationRepository(),
    );
    addTearDown(notifications.close);
    final List<String> pushed = <String>[];
    final GoRouter router = GoRouter(
      routes: <RouteBase>[
        GoRoute(
          path: '/',
          builder: (_, _) =>
              AchievementsPage(studentId: 'st', clock: () => _now),
          routes: <RouteBase>[
            GoRoute(
              path: 'study/test',
              builder: (_, GoRouterState state) {
                pushed.add(state.uri.toString());
                return const Scaffold(body: Text('deneme ekranı'));
              },
            ),
            GoRoute(
              path: 'study/timer',
              builder: (_, GoRouterState state) {
                pushed.add(state.uri.toString());
                return const Scaffold(body: Text('kronometre ekranı'));
              },
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: <BlocProvider<dynamic>>[
          BlocProvider<AuthCubit>.value(value: auth),
          BlocProvider<NotificationsCubit>.value(value: notifications),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          locale: const Locale('tr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (BuildContext context, Widget? child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(narrow ? 1.5 : 1)),
            child: child!,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return (repo, pushed, router);
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  testWidgets('açılışta panel en yeni kazanılan rozeti gösterir', (
    WidgetTester tester,
  ) async {
    await pump(tester);

    expect(find.text('6 / 10 rozet kazandın'), findsOneWidget);
    expect(find.text('Yeni · Bugün kazandın'), findsOneWidget);
    expect(find.text('7 Günlük Seri'), findsNWidgets(2));
    expect(find.text('7 gün üst üste çalıştın.'), findsOneWidget);
    expect(find.text('Yeni'), findsOneWidget);
    expect(find.text('Tümü (10)'), findsOneWidget);
    expect(find.text('Kazanılan (6)'), findsOneWidget);
    expect(find.text('Yoldaki (4)'), findsOneWidget);
    // Eski düz listedeki ham dakika görünmez.
    expect(find.textContaining('1840'), findsNothing);
  });

  testWidgets('kilitli kutuya dokununca kalan ve ilerleme görünür', (
    WidgetTester tester,
  ) async {
    await pump(tester);

    await tapKey(tester, 'badge-tile-HOURS_50');
    expect(find.text('Kilitli · %61'), findsOneWidget);
    expect(
      find.text('Toplam 50 saat çalış. 19 sa 20 dk daha.'),
      findsOneWidget,
    );
    expect(find.text('30 sa 40 dk / 50 sa'), findsOneWidget);
    expect(find.text('Çalışmaya başla'), findsOneWidget);

    await tapKey(tester, 'badge-tile-STREAK_30');
    expect(
      find.text(
        '30 gün üst üste çalış. 23 gün daha. Seri bozulursa sayaç sıfırdan başlar.',
      ),
      findsOneWidget,
    );
    expect(find.text('7 gün / 30 gün'), findsOneWidget);
  });

  testWidgets('kazanılmış eski rozette tarih hapı', (
    WidgetTester tester,
  ) async {
    await pump(tester);

    await tapKey(tester, 'badge-tile-STREAK_3');
    expect(find.text('Kazanıldı · 18 Eylül'), findsOneWidget);
    expect(find.text('3 gün üst üste çalıştın.'), findsOneWidget);
    expect(find.byKey(const Key('badge-cta')), findsNothing);
  });

  testWidgets('süzgeç yalnız kilitlileri ya da kazanılanları gösterir', (
    WidgetTester tester,
  ) async {
    await pump(tester);

    await tapKey(tester, 'badge-filter-locked');
    expect(find.byKey(const Key('badge-tile-HOURS_50')), findsOneWidget);
    expect(find.byKey(const Key('badge-tile-STREAK_7')), findsNothing);

    await tapKey(tester, 'badge-filter-earned');
    expect(find.byKey(const Key('badge-tile-STREAK_7')), findsOneWidget);
    expect(find.byKey(const Key('badge-tile-HOURS_50')), findsNothing);
  });

  testWidgets('deneme rozeti Deneme gir, süre rozeti kronometreyi açar', (
    WidgetTester tester,
  ) async {
    final (_Repo repo, List<String> pushed, GoRouter router) = await pump(
      tester,
    );

    await tapKey(tester, 'badge-tile-TESTS_10');
    expect(find.text('Deneme gir'), findsOneWidget);
    expect(find.text('10 deneme gir. 4 deneme daha.'), findsOneWidget);
    await tapKey(tester, 'badge-cta');
    expect(pushed.last, '/study/test?studentId=st');

    router.pop();
    await tester.pumpAndSettle();
    expect(repo.calls, 2);

    await tapKey(tester, 'badge-tile-HOURS_100');
    await tapKey(tester, 'badge-cta');
    expect(pushed.last, '/study/timer?studentId=st');
  });

  testWidgets('yükleme hatasında Tekrar dene yeniden ister', (
    WidgetTester tester,
  ) async {
    final (_Repo repo, _, _) = await pump(tester, failures: 1);

    expect(find.text('Rozetler yüklenemedi.'), findsOneWidget);
    await tester.tap(find.text('Tekrar dene'));
    await tester.pumpAndSettle();

    expect(repo.calls, 2);
    expect(find.text('Yeni · Bugün kazandın'), findsOneWidget);
  });

  testWidgets('320 genişlik + 1,5 yazı ölçeğinde taşma yok', (
    WidgetTester tester,
  ) async {
    await pump(tester, narrow: true);

    await tapKey(tester, 'badge-tile-HOURS_50');
    await tapKey(tester, 'badge-filter-locked');
    expect(find.byKey(const Key('badge-cta')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('yeni öğrenci: ilk rozet paneli ve boş Kazanılan', (
    WidgetTester tester,
  ) async {
    final List<StudyAchievement> fresh = _elif()
        .map(
          (StudyAchievement a) => StudyAchievement(
            code: a.code,
            title: a.title,
            description: a.description,
            category: a.category,
            threshold: a.threshold,
            earned: false,
            currentValue: 0,
            iconKey: a.iconKey,
          ),
        )
        .toList();
    await pump(tester, items: fresh);

    expect(find.text('0 / 10 rozet kazandın'), findsOneWidget);
    expect(find.text('Kilitli · %0'), findsOneWidget);
    // Eşik 1'de "1 seans daha" eklenmez.
    expect(find.text('İlk çalışma seansını tamamla.'), findsOneWidget);
    expect(find.text('Kazanılan (0)'), findsOneWidget);

    await tapKey(tester, 'badge-filter-earned');
    expect(
      find.text(
        'Henüz rozetin yok. İlk çalışmanı tamamlayınca ilk rozetin burada görünür.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('tarihi olmayan kazanılmış rozet "Kazanıldı" gösterir', (
    WidgetTester tester,
  ) async {
    final List<StudyAchievement> items = _elif()
        .map(
          (StudyAchievement a) => a.code != 'STREAK_3'
              ? a
              : StudyAchievement(
                  code: a.code,
                  title: a.title,
                  description: a.description,
                  category: a.category,
                  threshold: a.threshold,
                  earned: true,
                  currentValue: a.currentValue,
                  iconKey: a.iconKey,
                ),
        )
        .toList();
    await pump(tester, items: items);

    await tapKey(tester, 'badge-tile-STREAK_3');
    // Paneldeki hap ve kutunun alt satırı.
    expect(find.text('Kazanıldı'), findsNWidgets(2));
  });
}

class _Repo implements StudyRepository {
  _Repo(this.items, {this.failures = 0});

  final List<StudyAchievement> items;
  int failures;
  int calls = 0;

  @override
  Future<List<StudyAchievement>> getAchievements(String studentId) async {
    calls++;
    if (failures > 0) {
      failures--;
      throw const ApiException(message: 'yok');
    }
    return items;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
