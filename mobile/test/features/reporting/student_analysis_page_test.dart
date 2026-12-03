import 'dart:typed_data';

import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/membership/domain/membership_contracts.dart';
import 'package:egitim_ussu_mobile/features/membership/presentation/cubit/membership_cubit.dart';
import 'package:egitim_ussu_mobile/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:egitim_ussu_mobile/features/reporting/domain/reporting_contracts.dart';
import 'package:egitim_ussu_mobile/features/reporting/presentation/pages/student_analysis_page.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_membership_repository.dart';
import '../../helpers/fake_notification_repository.dart';
import '../../helpers/fake_reporting_repository.dart';

/// "Şimdi": 26 Kasım 2026 Perşembe 15:00 (yerel) — tuvaldeki örnek hafta.
DateTime clock() => DateTime(2026, 11, 26, 15);

StudentStudyWeek _week(
  int month,
  int day,
  int minutes,
  int sessions,
  int tests,
) => StudentStudyWeek(
  year: 2026,
  weekOfYear: 0,
  weekStart: DateTime(2026, month, day),
  studyMinutes: minutes,
  sessionCount: sessions,
  testCount: tests,
);

/// Tuvaldeki Elif: son 8 hafta 5 Eki – 23 Kas (bu hafta 3 sa 20 dk); Kasım
/// haftaları 15 sa 35 dk / 6 test.
final List<StudentStudyWeek> richWeeks = <StudentStudyWeek>[
  _week(6, 1, 620, 14, 2),
  _week(9, 7, 150, 4, 1),
  _week(10, 5, 225, 5, 1),
  _week(10, 12, 210, 5, 0),
  _week(10, 19, 190, 4, 1),
  _week(10, 26, 230, 6, 0),
  _week(11, 2, 255, 6, 1),
  _week(11, 9, 235, 5, 1),
  _week(11, 16, 245, 6, 2),
  _week(11, 23, 200, 6, 2),
];

StudentPerformanceMonth _perf(
  String subject,
  int month,
  double net,
  int tests,
) => StudentPerformanceMonth(
  subject: subject,
  year: 2026,
  month: month,
  masteryScore: 70,
  averageNet: net,
  testCount: tests,
  delta: 4, // hâkimiyet farkı: ekranda görünmemeli
);

final List<StudentPerformanceMonth> richPerformance = <StudentPerformanceMonth>[
  _perf('Matematik', 9, 0.38, 2),
  _perf('Matematik', 10, 0.47, 2),
  _perf('Matematik', 11, 0.61, 5),
  _perf('Kimya', 11, 0.62, 1),
  _perf('Fizik', 9, 0.44, 1),
];

/// Gerçek sunucu gibi: çalışma kapalı ama deneme açıkken haftalar test sayısıyla
/// gelir (süre/seans 0). Ayrıca istenen `from` kaydedilir.
class _Repo extends FakeReportingRepository {
  _Repo({
    super.weeks,
    super.performance,
    super.isStudyShared,
    super.isTestsShared,
    super.generateError,
    super.fileBytes,
  });

  final List<DateTime?> froms = <DateTime?>[];

  @override
  Future<StudentStudyAnalysis> studentStudyAnalysis({
    required String studentId,
    DateTime? from,
    DateTime? to,
  }) async {
    froms.add(from);
    final StudentStudyAnalysis base = await super.studentStudyAnalysis(
      studentId: studentId,
      from: from,
      to: to,
    );
    if (isStudyShared || !isTestsShared) return base;
    return StudentStudyAnalysis(
      isStudyShared: false,
      isTestsShared: true,
      weeks: <StudentStudyWeek>[
        for (final StudentStudyWeek w in weeks)
          if (w.testCount > 0)
            StudentStudyWeek(
              year: w.year,
              weekOfYear: w.weekOfYear,
              weekStart: w.weekStart,
              studyMinutes: 0,
              sessionCount: 0,
              testCount: w.testCount,
            ),
      ],
    );
  }
}

void main() {
  tearDown(injector.reset);

  Future<_Repo> pump(
    WidgetTester tester, {
    _Repo? repo,
    String role = 'Student',
    MembershipSnapshot? membership,
    Locale locale = const Locale('tr'),
    Size size = const Size(390, 3000),
    bool viaProgress = false,
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final _Repo r =
        repo ??
        _Repo(
          weeks: richWeeks,
          performance: richPerformance,
          fileBytes: Uint8List.fromList(<int>[37, 80, 68, 70]),
        );
    injector.registerSingleton<ReportingRepository>(r);
    injector.registerSingleton<ReportFileOpener>(FakeReportFileOpener());

    final AuthCubit auth = AuthCubit(
      FakeAuthRepository(
        session: FakeAuthRepository.defaultSession(roles: <String>[role]),
      ),
    );
    await auth.restoreSession();
    addTearDown(auth.close);
    final NotificationsCubit notifications = NotificationsCubit(
      FakeNotificationRepository(),
    );
    addTearDown(notifications.close);
    MembershipCubit? membershipCubit;
    if (membership != null) {
      membershipCubit = MembershipCubit(
        FakeMembershipRepository(snapshot: membership),
      );
      addTearDown(membershipCubit.close);
      await membershipCubit.load(role: role);
    }

    Widget page({bool fromProgress = false}) => StudentAnalysisPage(
      studentId: 'student-1',
      clock: clock,
      fromProgress: fromProgress,
    );

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: <BlocProvider<dynamic>>[
          BlocProvider<AuthCubit>.value(value: auth),
          BlocProvider<NotificationsCubit>.value(value: notifications),
          if (membershipCubit != null)
            BlocProvider<MembershipCubit>.value(value: membershipCubit),
        ],
        child: MaterialApp.router(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (BuildContext context, Widget? child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          routerConfig: GoRouter(
            routes: <RouteBase>[
              GoRoute(
                path: '/',
                builder: (_, _) => viaProgress
                    ? Builder(
                        builder: (BuildContext context) => Scaffold(
                          body: TextButton(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => page(fromProgress: true),
                              ),
                            ),
                            child: const Text('GELİŞİMİM'),
                          ),
                        ),
                      )
                    : page(),
              ),
              for (final String path in <String>[
                '/study/timer',
                '/study/test',
                '/student/progress',
                '/membership/paywall',
              ])
                GoRoute(
                  path: path,
                  builder: (_, GoRouterState state) =>
                      Scaffold(body: Text('ROTA ${state.uri}')),
                ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    if (viaProgress) {
      await tester.tap(find.text('GELİŞİMİM'));
      await tester.pumpAndSettle();
    }
    return r;
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  testWidgets('8 haftalık süre: bu hafta seçili, Hafta sürüyor, ortalama', (
    tester,
  ) async {
    final _Repo repo = await pump(tester);
    expect(repo.froms.single, DateTime(2026, 6));
    expect(find.text('Bu hafta (23–29 Kasım)'), findsOneWidget);
    expect(find.text('3 sa 20 dk'), findsOneWidget);
    expect(find.text('Hafta sürüyor'), findsOneWidget);
    expect(
      find.text('Ortalama: haftada 3 sa 47 dk (tamamlanan 7 hafta)'),
      findsOneWidget,
    );
    expect(find.text('Süre'), findsOneWidget);
    expect(find.text('Çalışma'), findsOneWidget);
    expect(find.text('Test'), findsOneWidget);
  });

  testWidgets('sütuna dokununca değer ve ortalamaya fark', (tester) async {
    await pump(tester);
    await tapText(tester, '2 Kas');
    expect(find.text('2–8 Kasım'), findsOneWidget);
    expect(find.text('4 sa 15 dk'), findsOneWidget);
    expect(find.text('Ortalamanın 28 dk üstünde'), findsOneWidget);

    await tapText(tester, '19 Eki');
    expect(find.text('3 sa 10 dk'), findsOneWidget);
    expect(find.text('Ortalamanın 37 dk altında'), findsOneWidget);
  });

  testWidgets('sütun ekran okuyucuyla seçilir', (tester) async {
    final semantics = tester.ensureSemantics();
    await pump(tester);
    final node = tester.getSemantics(find.text('2 Kas'));
    expect(node, isSemantics(isButton: true, hasTapAction: true));
    node.owner!.performAction(node.id, SemanticsAction.tap);
    await tester.pumpAndSettle();
    expect(find.text('2–8 Kasım'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('6 ay: Kasım sürüyor; Test ölçüsü', (tester) async {
    await pump(tester);
    await tapText(tester, '6 ay');
    expect(find.text('Kasım (sürüyor)'), findsOneWidget);
    expect(find.text('15 sa 35 dk'), findsOneWidget);
    expect(find.text('Ay sürüyor'), findsOneWidget);
    expect(find.text('Haz'), findsOneWidget);

    await tapText(tester, 'Test');
    expect(find.text('6 test'), findsOneWidget);
  });

  testWidgets('dersler: oran farkı, sıra ve satır açma', (tester) async {
    await pump(tester);
    expect(find.text('Derslerde net oranı · Kasım'), findsOneWidget);
    expect(find.text('Ekim %47 → Kasım %61'), findsOneWidget);
    expect(find.text('+14 puan'), findsOneWidget);
    expect(find.text('+4 puan'), findsNothing); // hâkimiyet farkı kullanılmaz
    expect(find.text('Kasım ayında ilk sonuç · 1 test'), findsOneWidget);
    expect(
      find.text('Kasım ayında test yok · son sonuç Eylül %44'),
      findsOneWidget,
    );
    expect(find.text('—'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Matematik')).dy <
          tester.getTopLeft(find.text('Kimya')).dy,
      isTrue,
    );
    expect(
      tester.getTopLeft(find.text('Kimya')).dy <
          tester.getTopLeft(find.text('Fizik')).dy,
      isTrue,
    );

    expect(find.text('Matematik konularına bak'), findsOneWidget);
    expect(find.text('5 test'), findsOneWidget);
    await tapText(tester, 'Kimya');
    expect(find.text('Kimya konularına bak'), findsOneWidget);
    expect(find.text('Matematik konularına bak'), findsNothing);
    await tapText(tester, 'Kimya');
    expect(find.text('Kimya konularına bak'), findsNothing);
  });

  testWidgets('konularına bak: doğrudan açıldıysa Konu gelişimi rotası', (
    tester,
  ) async {
    await pump(tester);
    await tapText(tester, 'Matematik konularına bak');
    expect(
      find.text('ROTA /student/progress?studentId=student-1'),
      findsOneWidget,
    );
  });

  testWidgets('konularına bak: Gelişimim\'den gelindiyse geri döner', (
    tester,
  ) async {
    await pump(tester, viaProgress: true);
    await tapText(tester, 'Matematik konularına bak');
    expect(find.text('GELİŞİMİM'), findsOneWidget);
    expect(find.textContaining('ROTA'), findsNothing);
  });

  testWidgets('deneme paylaşılmıyor: Test ölçüsü yok, paylaşmıyor kartı', (
    tester,
  ) async {
    await pump(
      tester,
      role: 'Teacher',
      repo: _Repo(
        weeks: richWeeks,
        performance: richPerformance,
        isTestsShared: false,
      ),
    );
    expect(find.text('Süre'), findsOneWidget);
    expect(find.text('Test'), findsNothing);
    expect(
      find.text('Öğrenci deneme sonuçlarını seninle paylaşmıyor.'),
      findsOneWidget,
    );
    expect(find.text('Matematik'), findsNothing);
    expect(find.text('Son bir ayın özeti'), findsOneWidget);
  });

  testWidgets('çalışma paylaşılmıyor: yalnız test sayısı ve not', (
    tester,
  ) async {
    await pump(
      tester,
      role: 'Teacher',
      repo: _Repo(
        weeks: richWeeks,
        performance: richPerformance,
        isStudyShared: false,
      ),
    );
    expect(
      find.text(
        'Öğrenci çalışma süresini seninle paylaşmıyor; yalnız test sayısı görünüyor.',
      ),
      findsOneWidget,
    );
    expect(find.text('Süre'), findsNothing);
    await tapText(tester, 'Matematik'); // açık satırın ay sütunlarını kapat
    expect(find.text('2 test'), findsOneWidget);
    expect(find.text('Ekim %47 → Kasım %61'), findsOneWidget);
  });

  testWidgets('ikisi de kapalı: tek paylaşmıyor kartı, Oluştur pasif', (
    tester,
  ) async {
    await pump(
      tester,
      role: 'Parent',
      repo: _Repo(
        weeks: richWeeks,
        performance: richPerformance,
        isStudyShared: false,
        isTestsShared: false,
      ),
    );
    expect(
      find.text('Öğrenci çalışma ve deneme verisini seninle paylaşmıyor.'),
      findsOneWidget,
    );
    expect(
      find.text('Paylaşılan veri olmadığı için oluşturulamaz'),
      findsOneWidget,
    );
    final FilledButton create = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Oluştur'),
    );
    expect(create.onPressed, isNull);
  });

  testWidgets('boş öğrenci: Çalışmaya başla ve Test sonucu gir', (
    tester,
  ) async {
    await pump(tester, repo: _Repo());
    expect(
      find.text(
        'Henüz çalışma kaydın yok. Çalıştıkça haftaların ve ayların bu grafikte birikir.',
      ),
      findsOneWidget,
    );
    expect(find.text('Henüz test sonucun yok.'), findsOneWidget);
    expect(find.text('Rapora girecek veri yok'), findsOneWidget);
    await tapText(tester, 'Çalışmaya başla');
    expect(find.text('ROTA /study/timer?studentId=student-1'), findsOneWidget);
  });

  testWidgets('boş öğrenci: Test sonucu gir rotası', (tester) async {
    await pump(tester, repo: _Repo());
    await tapText(tester, 'Test sonucu gir');
    expect(find.text('ROTA /study/test?studentId=student-1'), findsOneWidget);
  });

  testWidgets('boş, öğretmen gözüyle: düğme yok', (tester) async {
    await pump(tester, role: 'Teacher', repo: _Repo());
    expect(find.text('Öğrenci henüz çalışma kaydetmedi.'), findsOneWidget);
    expect(find.text('Çalışmaya başla'), findsNothing);
    expect(find.text('Test sonucu gir'), findsNothing);
  });

  testWidgets('ücretsiz üyelik: Plus üyelikte, Plus\'a geç → paywall', (
    tester,
  ) async {
    await pump(tester, membership: MembershipSnapshot.free);
    expect(find.text('Plus üyelikte'), findsOneWidget);
    await tapText(tester, "Plus'a geç");
    expect(find.text('ROTA /membership/paywall'), findsOneWidget);
  });

  testWidgets('Oluştur → indirildi SnackBar', (tester) async {
    await pump(tester);
    await tapText(tester, 'Oluştur');
    expect(find.text('Rapor indirildi: rapor.pdf'), findsOneWidget);
  });

  testWidgets('402 sonrası Plus\'a geç', (tester) async {
    await pump(
      tester,
      repo: _Repo(
        weeks: richWeeks,
        performance: richPerformance,
        generateError: const ApiException(
          message: 'PDF rapor Premium üyelik gerektirir.',
          kind: ApiErrorKind.unknown,
          statusCode: 402,
        ),
      ),
    );
    await tapText(tester, 'Oluştur');
    expect(find.text("Plus'a geç"), findsOneWidget);
    expect(find.text('Plus üyelikte'), findsOneWidget);
  });

  testWidgets('403 sonrası hata SnackBar\'ı, Oluştur kalır', (tester) async {
    await pump(
      tester,
      repo: _Repo(
        weeks: richWeeks,
        performance: richPerformance,
        generateError: const ApiException(
          message: 'Bu rapora erisim yetkiniz yok.',
          kind: ApiErrorKind.auth,
          statusCode: 403,
        ),
      ),
    );
    await tapText(tester, 'Oluştur');
    expect(find.text('Bu rapora erisim yetkiniz yok.'), findsOneWidget);
    expect(find.text("Plus'a geç"), findsNothing);
    expect(find.widgetWithText(FilledButton, 'Oluştur'), findsOneWidget);
  });

  testWidgets('en dili ve 320 genişlikte taşma yok', (tester) async {
    await pump(tester, locale: const Locale('en'), size: const Size(320, 3000));
    expect(tester.takeException(), isNull);
    expect(find.text('Net ratio by subject · November'), findsOneWidget);
    expect(find.text('This week (23–29 November)'), findsOneWidget);
    await tapText(tester, '6 months');
    expect(tester.takeException(), isNull);
  });

  testWidgets('yazı ölçeği 1.5 ve 360 genişlikte taşma yok', (tester) async {
    await pump(tester, size: const Size(360, 4000), textScale: 1.5);
    expect(tester.takeException(), isNull);
    await tapText(tester, '6 ay');
    expect(tester.takeException(), isNull);
  });

  testWidgets('çalışma gizli ve veri yok: "henüz kaydetmedi" denmez', (
    tester,
  ) async {
    await pump(tester, role: 'Teacher', repo: _Repo(isStudyShared: false));
    expect(
      find.text('Öğrenci çalışma süresini seninle paylaşmıyor.'),
      findsOneWidget,
    );
    expect(find.text('Öğrenci henüz çalışma kaydetmedi.'), findsNothing);
    expect(find.text('Öğrenci henüz test sonucu girmedi.'), findsOneWidget);
  });

  testWidgets('alt ekrandan dönünce tazelenir, seçimler korunur', (
    tester,
  ) async {
    final _Repo repo = await pump(tester);
    await tapText(tester, '6 ay');
    await tapText(tester, 'Kimya');
    await tapText(tester, 'Kimya konularına bak');
    expect(
      find.text('ROTA /student/progress?studentId=student-1'),
      findsOneWidget,
    );
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();

    expect(repo.froms, hasLength(2));
    expect(find.text('Kasım (sürüyor)'), findsOneWidget);
    expect(find.text('Kimya konularına bak'), findsOneWidget);
  });
}
