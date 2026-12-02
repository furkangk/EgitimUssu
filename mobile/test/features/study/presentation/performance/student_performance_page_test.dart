import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/membership/domain/membership_contracts.dart';
import 'package:egitim_ussu_mobile/features/membership/presentation/cubit/membership_cubit.dart';
import 'package:egitim_ussu_mobile/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:egitim_ussu_mobile/features/students/domain/student_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/pages/student_tests_page.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/performance/net_line_chart.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/performance/perf_period_segment.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../../../helpers/fake_auth_repository.dart';
import '../../../../helpers/fake_membership_repository.dart';
import '../../../../helpers/fake_notification_repository.dart';

/// "Şimdi": 26 Kasım 2026 Perşembe 15:00 (yerel).
DateTime clock() => DateTime(2026, 11, 26, 15);

StudySession _session(String subject, String topic, int day, int minutes) =>
    StudySession(
      id: '$subject-$topic-$day-$minutes',
      studentId: 'student',
      subject: subject,
      topic: topic,
      status: 'Completed',
      source: 'Stopwatch',
      effectiveMinutes: minutes,
      breakMinutes: 0,
      startedAtUtc: DateTime(2026, 11, day, 18).toUtc(),
    );

TestResult _test(
  String subject,
  String type,
  DateTime takenLocal,
  double net,
  int total,
  int correct,
  int wrong,
  int blank, {
  String? topic,
}) => TestResult(
  id: '$subject-$type-${takenLocal.month}-${takenLocal.day}',
  subject: subject,
  testType: type,
  totalQuestions: total,
  correct: correct,
  wrong: wrong,
  blank: blank,
  net: net,
  takenOnUtc: takenLocal.toUtc(),
  topic: topic,
);

/// Tuvaldeki örnek öğrenci: Kasım 16 sa 15 dk / 20 gün / 24 çalışma, bu hafta
/// 3 sa 20 dk; Kasım'da 6 test (175 soru), Ekim'de 2 branş denemesi.
final List<StudySession> richSessions = <StudySession>[
  _session('Matematik', 'Türev', 26, 45),
  _session('Matematik', 'İntegral', 25, 25),
  _session('Matematik', 'Türev', 25, 45),
  _session('Fizik', 'Newton yasaları', 24, 30),
  _session('Kimya', 'Mol kavramı', 24, 25),
  _session('Türkçe', 'Paragraf', 23, 30),
  _session('Edebiyat', 'Divan şiiri', 22, 25),
  _session('Matematik', 'İntegral', 22, 55),
  _session('Kimya', 'Mol kavramı', 21, 40),
  _session('Biyoloji', 'Hücre', 20, 35),
  _session('Matematik', 'Limit', 18, 60),
  _session('Fizik', 'Hareket', 16, 30),
  _session('Matematik', 'Fonksiyonlar', 15, 70),
  _session('Fizik', 'Vektörler', 13, 25),
  _session('Matematik', 'Fonksiyonlar', 12, 60),
  _session('Türkçe', 'Sözcükte anlam', 11, 35),
  _session('Kimya', 'Atom modelleri', 9, 45),
  _session('Matematik', 'Fonksiyonlar', 8, 60),
  _session('Fizik', 'Vektörler', 8, 30),
  _session('Türkçe', 'Paragraf', 7, 20),
  _session('Kimya', 'Atom modelleri', 6, 50),
  _session('Biyoloji', 'Hücre', 4, 30),
  _session('Matematik', 'Fonksiyonlar', 3, 65),
  _session('Edebiyat', 'Şiir bilgisi', 1, 40),
];

final List<TestResult> richTests = <TestResult>[
  _test('Matematik', 'Branch', DateTime(2026, 10, 5, 19), 17.5, 40, 21, 14, 5),
  _test(
    'Matematik',
    'Branch',
    DateTime(2026, 10, 19, 19),
    19.75,
    40,
    23,
    13,
    4,
  ),
  _test('Matematik', 'Branch', DateTime(2026, 11, 2, 19), 21, 40, 24, 12, 4),
  _test('Matematik', 'Branch', DateTime(2026, 11, 16, 20), 22.5, 40, 25, 10, 5),
  _test('Matematik', 'Branch', DateTime(2026, 11, 25, 17), 26, 40, 28, 8, 4),
  _test(
    'Matematik',
    'Topic',
    DateTime(2026, 11, 9, 20),
    11.75,
    20,
    13,
    5,
    2,
    topic: 'Türev',
  ),
  _test(
    'Matematik',
    'Topic',
    DateTime(2026, 11, 24, 21),
    14,
    20,
    15,
    4,
    1,
    topic: 'Türev',
  ),
  _test(
    'Kimya',
    'Topic',
    DateTime(2026, 11, 21, 17),
    9.25,
    15,
    10,
    3,
    2,
    topic: 'Mol kavramı',
  ),
];

class _Students implements StudentRepository {
  @override
  Future<StudentProfile?> getByUser(String userId) async =>
      const StudentProfile(
        id: 'student',
        fullName: 'Elif Yılmaz',
        gradeLevel: '12',
        origin: 'SelfRegistered',
        subjects: [],
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Yalnız sayfanın çağırması gereken üç uç tanımlıdır; başka bir uç çağrılırsa
/// (`getWeeklySummary`, `getStreak` …) `noSuchMethod` testi düşürür.
class _Study implements StudyRepository {
  _Study({
    List<StudySession>? sessions,
    List<TestResult>? tests,
    this.goal,
    this.failures = 0,
  }) : sessions = sessions ?? richSessions,
       tests = tests ?? richTests;

  final List<StudySession> sessions;
  final List<TestResult> tests;
  final StudyGoal? goal;
  int failures;
  int testCalls = 0;

  @override
  Future<List<TestResult>> listTests(String studentId) async {
    testCalls++;
    if (failures > 0) {
      failures--;
      throw const ApiException(message: 'Bağlantı kurulamadı.');
    }
    return tests;
  }

  @override
  Future<List<StudySession>> listSessions(String studentId) async => sessions;

  @override
  Future<StudyGoal?> getGoals(String studentId) async => goal;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

MembershipSnapshot get premium => MembershipSnapshot(
  tier: kMembershipTierPremium,
  effectiveUntilUtc: null,
  planCode: null,
  subscriptionStatus: 'Active',
  entitlement: MembershipSnapshot.free.entitlement,
);

void main() {
  tearDown(injector.reset);

  Future<_Study> pump(
    WidgetTester tester, {
    _Study? study,
    Locale locale = const Locale('tr'),
    MembershipSnapshot? membership,
    Size size = const Size(390, 5000),
    double textScale = 1,
    bool withRouter = false,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = study ?? _Study();
    injector.registerSingleton<StudentRepository>(_Students());
    injector.registerSingleton<StudyRepository>(repo);
    final auth = AuthCubit(
      FakeAuthRepository(
        session: FakeAuthRepository.defaultSession(
          roles: const <String>['Student'],
        ),
      ),
    );
    await auth.restoreSession();
    addTearDown(auth.close);
    final notifications = NotificationsCubit(FakeNotificationRepository());
    addTearDown(notifications.close);
    MembershipCubit? membershipCubit;
    if (membership != null) {
      membershipCubit = MembershipCubit(
        FakeMembershipRepository(snapshot: membership),
      );
      addTearDown(membershipCubit.close);
      await membershipCubit.load(role: 'Student');
    }

    const page = StudentTestsPage(clock: clock);
    Widget scaled(BuildContext context, Widget? child) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(textScale)),
      child: child!,
    );
    final Widget app = withRouter
        ? MaterialApp.router(
            locale: locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: scaled,
            routerConfig: GoRouter(
              routes: <RouteBase>[
                GoRoute(path: '/', builder: (_, _) => page),
                for (final String path in <String>[
                  '/study/timer',
                  '/study/test',
                  '/student/progress',
                  '/study/history',
                  '/membership/paywall',
                ])
                  GoRoute(
                    path: path,
                    builder: (_, GoRouterState state) =>
                        Scaffold(body: Text('ROTA ${state.uri}')),
                  ),
              ],
            ),
          )
        : MaterialApp(
            locale: locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: scaled,
            home: page,
          );
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AuthCubit>.value(value: auth),
          BlocProvider<NotificationsCubit>.value(value: notifications),
          if (membershipCubit != null)
            BlocProvider<MembershipCubit>.value(value: membershipCubit),
        ],
        child: app,
      ),
    );
    await tester.pumpAndSettle();
    return repo;
  }

  double top(WidgetTester tester, String text) =>
      tester.getTopLeft(find.text(text)).dy;

  testWidgets('ay görünümü: genel özet ve süreye göre sıralı dersler', (
    tester,
  ) async {
    await pump(tester);
    expect(find.text('Çalışma süresi'), findsOneWidget);
    expect(find.text('16 sa 15 dk'), findsOneWidget);
    expect(find.text('20 gün · 24 çalışma'), findsOneWidget);
    expect(find.text('175'), findsOneWidget);
    expect(find.text('Net oranı %61'), findsOneWidget);
    expect(find.text('115 doğru · 42 yanlış · 18 boş'), findsOneWidget);

    final order = <String>[
      'Matematik',
      'Kimya',
      'Fizik',
      'Türkçe',
      'Biyoloji',
      'Edebiyat',
    ];
    for (int i = 1; i < order.length; i++) {
      expect(
        top(tester, order[i - 1]) < top(tester, order[i]),
        isTrue,
        reason: '${order[i - 1]} ${order[i]} üstünde olmalı',
      );
    }
    // İlk ders açık gelir; diğerleri kapalıdır.
    expect(find.byType(NetLineChart), findsOneWidget);
    expect(find.text('Çalış'), findsOneWidget);
    expect(find.text('25 Kas · 26 net'), findsOneWidget);
    expect(find.textContaining('çalışmadığın dersler'), findsNothing);
    expect(find.text('Konu gelişimi'), findsOneWidget);
    expect(find.text('Çalışma geçmişi'), findsOneWidget);
  });

  testWidgets('Bu hafta seçilince süreler ve çalışılmayan dersler değişir', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.text('Bu hafta'));
    await tester.pumpAndSettle();
    expect(find.text('3 sa 20 dk'), findsOneWidget);
    expect(find.text('4 gün · 6 çalışma'), findsOneWidget);
    expect(find.text('60'), findsOneWidget);
    expect(find.text('Net oranı %68'), findsOneWidget);
    expect(find.text('1 sa 55 dk'), findsOneWidget);
    expect(
      find.text('Bu hafta çalışmadığın dersler: Biyoloji, Edebiyat'),
      findsOneWidget,
    );
    expect(find.text('Biyoloji'), findsNothing);
    // Net grafiği dönemden bağımsızdır: Ekim sonuçları hâlâ seridedir.
    expect(find.text('Konulara göre süre · bu hafta'), findsOneWidget);
    expect(find.byType(NetLineChart), findsOneWidget);
  });

  testWidgets('aynı anda tek ders kartı açık kalır', (tester) async {
    await pump(tester);
    expect(find.text('Branş denemesi'), findsOneWidget);
    await tester.tap(find.text('Kimya'));
    await tester.pumpAndSettle();
    expect(find.text('Mol kavramı · Konu testi'), findsOneWidget);
    expect(find.text('Branş denemesi'), findsNothing);
    expect(find.byType(NetLineChart), findsNothing);

    await tester.tap(find.text('Kimya'));
    await tester.pumpAndSettle();
    expect(find.text('Mol kavramı · Konu testi'), findsNothing);
    expect(find.text('Çalış'), findsNothing);
  });

  testWidgets('grafikte noktaya dokununca o sonuç gösterilir', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester);
    expect(find.bySemanticsLabel('5 Eki, 17,5 net'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('2 Kas, 21 net'));
    await tester.pumpAndSettle();
    expect(find.text('2 Kas · 21 net'), findsOneWidget);
    expect(find.text('Öncekinden +1,25'), findsOneWidget);
    expect(find.text('40 soru · 24 doğru · 12 yanlış · 4 boş'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('çip başka seriye geçirir', (tester) async {
    await pump(tester);
    await tester.tap(find.text('Türev · Konu testi'));
    await tester.pumpAndSettle();
    expect(find.text('24 Kas · 14 net'), findsOneWidget);
    expect(find.text('Öncekinden +2,25'), findsOneWidget);
  });

  testWidgets('hiç verisi olmayan öğrenci boş durum görür', (tester) async {
    await pump(
      tester,
      study: _Study(sessions: <StudySession>[], tests: <TestResult>[]),
    );
    expect(find.text('Henüz gösterecek bir şey yok'), findsOneWidget);
    expect(find.text('Çalışmaya başla'), findsOneWidget);
    expect(find.text('Test sonucu gir'), findsOneWidget);
    expect(find.byType(PerfPeriodSegment), findsNothing);
    expect(find.text('Çalışma süresi'), findsNothing);
  });

  group('ücretsiz üyelik notu', () {
    const note = 'Ücretsiz üyelikte son 30 günün sonuçları görünür.';

    testWidgets('üyelik sağlayıcısı yoksa gösterilmez', (tester) async {
      await pump(tester);
      expect(find.text(note), findsNothing);
    });

    testWidgets('yüklenmiş ücretsiz üyelikte gösterilir', (tester) async {
      await pump(tester, membership: MembershipSnapshot.free);
      expect(find.text(note), findsOneWidget);
    });

    testWidgets('Premium üyelikte gösterilmez', (tester) async {
      await pump(tester, membership: premium);
      expect(find.text(note), findsNothing);
    });
  });

  group('hedef net çizgisi', () {
    testWidgets('soru sayısını aşmayan hedef çizilir', (tester) async {
      await pump(
        tester,
        study: _Study(
          goal: const StudyGoal(dailyGoalMinutes: 60, targetNet: 30),
        ),
      );
      expect(find.text('Hedef 30'), findsOneWidget);
    });

    testWidgets('soru sayısını aşan hedef çizilmez', (tester) async {
      await pump(
        tester,
        study: _Study(
          goal: const StudyGoal(dailyGoalMinutes: 60, targetNet: 70),
        ),
      );
      expect(find.textContaining('Hedef'), findsNothing);
    });
  });

  group('gezinme', () {
    Future<void> tapAndExpect(
      WidgetTester tester,
      String label,
      String route,
    ) async {
      final repo = await pump(
        tester,
        withRouter: true,
        membership: MembershipSnapshot.free,
      );
      final int before = repo.testCalls;
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(find.text('ROTA $route'), findsOneWidget);

      // Sistem geri tuşuyla dönünce veri yeniden yüklenir.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Çalışma süresi'), findsOneWidget);
      expect(repo.testCalls, before + 1);
    }

    testWidgets('Çalış kronometreyi dersle açar', (tester) async {
      await tapAndExpect(
        tester,
        'Çalış',
        '/study/timer?studentId=student&subject=Matematik',
      );
    });

    testWidgets('Test sonucu gir deneme girişini dersle açar', (tester) async {
      await tapAndExpect(
        tester,
        'Test sonucu gir',
        '/study/test?studentId=student&subject=Matematik',
      );
    });

    testWidgets('Konu gelişimi', (tester) async {
      await tapAndExpect(
        tester,
        'Konu gelişimi',
        '/student/progress?studentId=student',
      );
    });

    testWidgets('Çalışma geçmişi', (tester) async {
      await tapAndExpect(
        tester,
        'Çalışma geçmişi',
        '/study/history?studentId=student',
      );
    });

    testWidgets('Plus\'a geç', (tester) async {
      await pump(tester, withRouter: true, membership: MembershipSnapshot.free);
      await tester.tap(find.text('Plus\'a geç'));
      await tester.pumpAndSettle();
      expect(find.text('ROTA /membership/paywall'), findsOneWidget);
    });
  });

  testWidgets('yükleme hatasında mesaj ve yeniden deneme', (tester) async {
    await pump(tester, study: _Study(failures: 1));
    expect(find.text('Bağlantı kurulamadı.'), findsOneWidget);
    await tester.tap(find.text('Tekrar dene'));
    await tester.pumpAndSettle();
    expect(find.text('Çalışma süresi'), findsOneWidget);
  });

  for (final String language in <String>['tr', 'en']) {
    testWidgets('dar ekran ve büyük yazıda taşma yok ($language)', (
      tester,
    ) async {
      final errors = <String>[];
      final previous = FlutterError.onError;
      FlutterError.onError = (FlutterErrorDetails d) => errors.add('$d');
      try {
        await pump(
          tester,
          locale: Locale(language),
          size: const Size(320, 9000),
          textScale: 1.5,
          membership: MembershipSnapshot.free,
          study: _Study(
            goal: const StudyGoal(dailyGoalMinutes: 60, targetNet: 30),
          ),
        );
        for (final String subject in <String>[
          'Kimya',
          'Fizik',
          'Türkçe',
          'Biyoloji',
          'Edebiyat',
          'Matematik',
        ]) {
          await tester.tap(find.text(subject));
          await tester.pumpAndSettle();
        }
        await tester.tap(find.byType(PerfPeriodSegment));
        await tester.pumpAndSettle();
      } finally {
        FlutterError.onError = previous;
      }
      expect(errors, isEmpty, reason: errors.join('\n'));
    });
  }

  testWidgets('telefon boyutunda da çizim hatası yok', (tester) async {
    final errors = <String>[];
    final previous = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails d) => errors.add('$d');
    try {
      await pump(tester, size: const Size(320, 568), textScale: 1.5);
      await tester.drag(find.byType(ListView), const Offset(0, -900));
      await tester.pumpAndSettle();
    } finally {
      FlutterError.onError = previous;
    }
    expect(errors, isEmpty, reason: errors.join('\n'));
  });

  group('gözden geçirme düzeltmeleri', () {
    testWidgets('alttaki kart açılınca başlığı ekranda kalır', (tester) async {
      await pump(tester, size: const Size(390, 844));
      await tester.scrollUntilVisible(
        find.text('Kimya'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kimya'));
      await tester.pumpAndSettle();
      // Üstteki uzun Matematik kartı kapanınca Kimya yukarı kayar; başlığı
      // rol başlığı (≈100px) ile alt menü (≈86px) arasında görünür kalmalı.
      final Rect header = tester.getRect(find.text('Kimya'));
      expect(header.top, greaterThanOrEqualTo(100));
      expect(header.bottom, lessThanOrEqualTo(844 - 86));
      expect(find.text('Mol kavramı · Konu testi'), findsOneWidget);
    });

    testWidgets('dönemde ders yokken de iki başlangıç eylemi sunulur', (
      tester,
    ) async {
      await pump(
        tester,
        study: _Study(
          sessions: <StudySession>[
            StudySession(
              id: 'ekim',
              studentId: 'student',
              subject: 'Matematik',
              status: 'Completed',
              source: 'Stopwatch',
              effectiveMinutes: 40,
              breakMinutes: 0,
              startedAtUtc: DateTime(2026, 10, 12, 18).toUtc(),
            ),
          ],
          tests: <TestResult>[],
        ),
      );
      expect(find.text('Çalışma süresi'), findsOneWidget);
      expect(find.text('Bu ay çalışmadığın dersler: Matematik'), findsOneWidget);
      expect(find.text('Çalışmaya başla'), findsOneWidget);
      expect(find.text('Test sonucu gir'), findsOneWidget);
      expect(find.text('Henüz gösterecek bir şey yok'), findsNothing);
    });

    testWidgets('test girip dönünce yeni sonuç gösterilir, eski seçim kalmaz', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final repo = await pump(
        tester,
        withRouter: true,
        study: _Study(tests: List<TestResult>.of(richTests)),
      );
      await tester.tap(find.bySemanticsLabel('2 Kas, 21 net'));
      await tester.pumpAndSettle();
      expect(find.text('2 Kas · 21 net'), findsOneWidget);

      await tester.tap(find.text('Test sonucu gir'));
      await tester.pumpAndSettle();
      repo.tests.add(
        _test('Matematik', 'Branch', DateTime(2026, 11, 26, 14), 28, 40, 30, 8, 2),
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('26 Kas · 28 net'), findsOneWidget);
      expect(find.text('2 Kas · 21 net'), findsNothing);
      handle.dispose();
    });

    testWidgets('dönünce seçili çip yeni girilen serinin önüne geçmez', (
      tester,
    ) async {
      final repo = await pump(
        tester,
        withRouter: true,
        study: _Study(tests: List<TestResult>.of(richTests)),
      );
      await tester.tap(find.text('Türev · Konu testi'));
      await tester.pumpAndSettle();
      expect(find.text('24 Kas · 14 net'), findsOneWidget);

      await tester.tap(find.text('Test sonucu gir'));
      await tester.pumpAndSettle();
      repo.tests.add(
        _test('Matematik', 'Branch', DateTime(2026, 11, 26, 14), 28, 40, 30, 8, 2),
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('26 Kas · 28 net'), findsOneWidget);
    });

    testWidgets('seçim sonuca bağlıdır: pencere kayınca aynı sonuç seçili kalır', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pump(tester);
      await tester.tap(find.bySemanticsLabel('16 Kas, 22,5 net'));
      await tester.pumpAndSettle();
      // Dönem değişimi veriyi yeniden hesaplar; seçim aynı sonuçta kalmalı.
      await tester.tap(find.text('Bu hafta'));
      await tester.pumpAndSettle();
      expect(find.text('16 Kas · 22,5 net'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('sessiz yenileme başarısız olursa veri kalır, mesaj gösterilir', (
      tester,
    ) async {
      final repo = await pump(tester, withRouter: true);
      await tester.tap(find.text('Konu gelişimi'));
      await tester.pumpAndSettle();
      repo.failures = 1;
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('16 sa 15 dk'), findsOneWidget);
      expect(find.text('Bağlantı kurulamadı.'), findsOneWidget);
      expect(find.text('Tekrar dene'), findsNothing);
    });

    testWidgets('ücretsiz üyelikte boş durum 30 gün sınırını da söyler', (
      tester,
    ) async {
      await pump(
        tester,
        study: _Study(sessions: <StudySession>[], tests: <TestResult>[]),
        membership: MembershipSnapshot.free,
      );
      expect(find.text('Henüz gösterecek bir şey yok'), findsOneWidget);
      expect(
        find.text('Ücretsiz üyelikte son 30 günün sonuçları görünür.'),
        findsOneWidget,
      );
    });
  });
}
