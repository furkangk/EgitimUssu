import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/pages/parent_child_detail_page.dart';
import 'package:egitim_ussu_mobile/features/progress/domain/progress_contracts.dart';
import 'package:egitim_ussu_mobile/features/progress/presentation/cubit/progress_cubit.dart';
import 'package:egitim_ussu_mobile/features/progress/presentation/pages/progress_overview_page.dart';
import 'package:egitim_ussu_mobile/features/reporting/domain/reporting_contracts.dart';
import 'package:egitim_ussu_mobile/features/reporting/presentation/pages/student_analysis_page.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/fake_parent_repository.dart';
import '../../helpers/fake_progress_repository.dart';
import '../../helpers/fake_reporting_repository.dart';
import '../../helpers/screen_audit_fixture.dart';

/// Hedefler + paylaşım: öğrenci bir veri türünü paylaşmadığında veli/öğretmen
/// ekranları o kartı "paylaşılmıyor" durumuyla değiştirir; "0 dk" gibi uydurma
/// değerler gösterilmez.
void main() {
  tearDown(injector.reset);

  Future<void> pumpDetail(
    WidgetTester tester, {
    bool studyShared = true,
    ChildTests tests = const ChildTests(
      isShared: true,
      items: <ChildTestItem>[],
    ),
    FakeReportingRepository? reporting,
  }) async {
    final auth = registerAuditRepositories('Parent');
    if (reporting != null) {
      injector.unregister<ReportingRepository>();
      injector.registerSingleton<ReportingRepository>(reporting);
    }
    injector.unregister<ParentRepository>();
    injector.registerSingleton<ParentRepository>(
      FakeParentRepository(
        children: <ChildLink>[
          ChildLink(
            id: 'link',
            parentUserId: 'test-user',
            studentId: 'student',
            status: 'Approved',
            isPrimaryContact: true,
            requestedOnUtc: DateTime.utc(2026),
            childDisplayName: 'Elif',
          ),
        ],
        studyShared: studyShared,
        tests: tests,
      ),
    );
    final cubit = AuthCubit(auth);
    await cubit.restoreSession();
    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: _app(const ParentChildDetailPage(studentId: 'student')),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('iki tür de kapalı: rapor hiç istenmez', (tester) async {
    final reporting = FakeReportingRepository();
    await pumpDetail(
      tester,
      studyShared: false,
      tests: const ChildTests(isShared: false, items: <ChildTestItem>[]),
      reporting: reporting,
    );

    expect(reporting.studyCalls, isEmpty);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('rapor hatası: Tekrar dene ikinci istek atar', (tester) async {
    final reporting = FakeReportingRepository(
      loadError: const ApiException(message: 'kapalı', statusCode: 503),
    );
    await pumpDetail(tester, reporting: reporting);

    expect(reporting.studyCalls, <String>['student']);
    await tester.ensureVisible(find.text('Tekrar dene'));
    await tester.tap(find.text('Tekrar dene'));
    await tester.pumpAndSettle();
    expect(reporting.studyCalls, <String>['student', 'student']);
  });

  // Veli Çocuk detayı ÇD1 (2026-12-03): paylaşılmayan tür tek satıra iner.
  testWidgets(
    'deneme kapalı: Başarı ve denemeler kartında paylaşmıyor satırı',
    (tester) async {
      await pumpDetail(
        tester,
        tests: const ChildTests(isShared: false, items: <ChildTestItem>[]),
      );

      expect(
        find.text('Elif deneme sonuçlarını seninle paylaşmıyor.'),
        findsOneWidget,
      );
      expect(find.text('Başarı ve denemeler'), findsOneWidget);
      expect(find.text('Derslere göre başarı'), findsNothing);
      expect(find.text('Son 5'), findsNothing);
      // Çalışma açık: son 7 gün görünür.
      expect(
        find.text('Elif çalışma süresini seninle paylaşmıyor.'),
        findsNothing,
      );
      expect(find.text('son 7 gün'), findsOneWidget);
    },
  );

  testWidgets(
    'çalışma kapalı: Çalışma kartında tek paylaşmıyor satırı, 0 dk yok',
    (tester) async {
      await pumpDetail(tester, studyShared: false);

      expect(
        find.text('Elif çalışma süresini seninle paylaşmıyor.'),
        findsOneWidget,
      );
      expect(find.text('Çalışma'), findsOneWidget);
      expect(find.text('son 7 gün'), findsNothing);
      expect(find.textContaining('0 dk'), findsNothing);
    },
  );

  testWidgets('hepsi açık: Deneme sonuçları en çok 5 satır, net ve tarih', (
    tester,
  ) async {
    await pumpDetail(
      tester,
      tests: ChildTests(
        isShared: true,
        items: <ChildTestItem>[
          for (var i = 0; i < 7; i++)
            ChildTestItem(
              title: 'Deneme $i',
              net: i == 0 ? 78.5 : 74,
              takenOnUtc: DateTime(2026, 11, 24 - i, 12).toUtc(),
            ),
        ],
      ),
    );

    expect(find.text('Son 5'), findsOneWidget);
    expect(find.text('Deneme 0'), findsOneWidget);
    expect(find.text('Deneme 4'), findsOneWidget);
    expect(find.text('Deneme 5'), findsNothing);
    expect(find.text('24 Kas Salı'), findsOneWidget);
    expect(find.text('78,5 net'), findsOneWidget);
    expect(find.text('74 net'), findsWidgets);
  });

  testWidgets('hepsi açık ama deneme yok: boş durum metni', (tester) async {
    await pumpDetail(tester);

    expect(
      find.text(
        'Henüz deneme sonucu yok. Elif deneme girdikçe burada görünür.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('çalışma kapalı, deneme açık ama veri yok: iki ayrı satır', (
    tester,
  ) async {
    await pumpDetail(tester, studyShared: false);

    expect(
      find.text('Elif çalışma süresini seninle paylaşmıyor.'),
      findsOneWidget,
    );
    expect(
      find.text(
        'Henüz deneme sonucu yok. Elif deneme girdikçe burada görünür.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('bağlantılar sekmeleri aynı çocuk seçili açar', (tester) async {
    final auth = registerAuditRepositories('Parent');
    injector.unregister<ParentRepository>();
    injector.registerSingleton<ParentRepository>(
      FakeParentRepository(
        children: <ChildLink>[
          ChildLink(
            id: 'link',
            parentUserId: 'test-user',
            studentId: 'student',
            status: 'Approved',
            isPrimaryContact: true,
            requestedOnUtc: DateTime.utc(2026),
            childDisplayName: 'Elif',
          ),
        ],
      ),
    );
    final cubit = AuthCubit(auth);
    await cubit.restoreSession();
    final router = GoRouter(
      routes: <RouteBase>[
        GoRoute(
          path: '/',
          builder: (_, _) => const ParentChildDetailPage(studentId: 'student'),
        ),
        for (final path in <String>[
          '/parent/lessons',
          '/parent/assignments',
          '/parent/payments',
        ])
          GoRoute(
            path: path,
            builder: (_, state) => Scaffold(body: Text('at:${state.uri}')),
          ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: MaterialApp.router(
          locale: const Locale('tr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    for (final entry in <String, String>{
      'Dersler': '/parent/lessons?child=student',
      'Ödevler': '/parent/assignments?child=student',
      'Ödemeler': '/parent/payments?child=student',
    }.entries) {
      await tester.ensureVisible(find.text(entry.key));
      await tester.pumpAndSettle();
      await tester.tap(find.text(entry.key));
      await tester.pumpAndSettle();
      expect(find.text('at:${entry.value}'), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
    }
  });

  group('StudentAnalysisPage', () {
    Future<void> pumpAnalysis(
      WidgetTester tester,
      FakeReportingRepository repo,
    ) async {
      registerAuditRepositories('Teacher');
      injector.unregister<ReportingRepository>();
      injector.registerSingleton<ReportingRepository>(repo);
      await tester.pumpWidget(
        _app(const StudentAnalysisPage(studentId: 'student')),
      );
      await tester.pumpAndSettle();
    }

    // AN3 (2026-12-02): iki tür de kapalıyken grafik yerine tek "paylaşmıyor" kartı.
    testWidgets(
      'ikisi de kapalı: tek paylaşılmıyor kartı ve devre dışı rapor düğmesi',
      (tester) async {
        await pumpAnalysis(
          tester,
          FakeReportingRepository(isStudyShared: false, isTestsShared: false),
        );

        expect(
          find.text('Öğrenci çalışma ve deneme verisini seninle paylaşmıyor.'),
          findsOneWidget,
        );
        expect(
          find.text('Öğrenci çalışma süresini seninle paylaşmıyor.'),
          findsNothing,
        );
        expect(
          find.text('Paylaşılan veri olmadığı için oluşturulamaz'),
          findsOneWidget,
        );
        final button = tester.widget<FilledButton>(find.byType(FilledButton));
        expect(button.onPressed, isNull);
      },
    );

    testWidgets('deneme kapalı, çalışma açık ama veri yok: kart + boş durum', (
      tester,
    ) async {
      await pumpAnalysis(tester, FakeReportingRepository(isTestsShared: false));

      expect(
        find.text('Öğrenci deneme sonuçlarını seninle paylaşmıyor.'),
        findsOneWidget,
      );
      expect(find.text('Öğrenci henüz çalışma kaydetmedi.'), findsOneWidget);
      expect(find.text('Rapora girecek veri yok'), findsOneWidget);
    });

    testWidgets('yalnız deneme kapalı: rapor düğmesi etkin kalır', (
      tester,
    ) async {
      await pumpAnalysis(
        tester,
        FakeReportingRepository(
          isTestsShared: false,
          weeks: <StudentStudyWeek>[
            StudentStudyWeek(
              year: 2026,
              weekOfYear: 47,
              weekStart: DateTime.utc(2026, 11, 16),
              studyMinutes: 120,
              sessionCount: 3,
              testCount: 0,
            ),
          ],
        ),
      );

      expect(
        find.text('Öğrenci deneme sonuçlarını seninle paylaşmıyor.'),
        findsOneWidget,
      );
      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNotNull);
    });
  });

  group('ProgressOverviewPage', () {
    Future<void> pumpProgress(
      WidgetTester tester,
      ProgressOverview overview, {
      ProgressScope scope = ProgressScope.parent,
    }) async {
      registerAuditRepositories('Parent');
      injector.unregister<ProgressRepository>();
      injector.registerSingleton<ProgressRepository>(
        FakeProgressRepository(overview: overview),
      );
      await tester.pumpWidget(
        _app(
          ProgressOverviewPage(
            studentId: 'student',
            scope: scope,
            viewerUserId: 'viewer',
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets(
      'deneme kapalı: konu bölümleri tek Konu gelişimi kartına iner',
      (tester) async {
        await pumpProgress(
          tester,
          const ProgressOverview(
            masteredCount: 0,
            proficientCount: 0,
            developingCount: 0,
            weakCount: 0,
            notStartedCount: 0,
            activeGoalCount: 0,
            weakSpots: <TopicMastery>[],
            strengths: <TopicMastery>[],
            isShared: false,
          ),
        );

        expect(find.text('Konu gelişimi'), findsOneWidget);
        expect(
          find.textContaining(
            'Öğrenci deneme sonuçlarını seninle paylaşmıyor.',
          ),
          findsOneWidget,
        );
        expect(find.text('Konu dağılımı'), findsNothing);
        expect(find.text('Çalışma analizi ve PDF rapor'), findsOneWidget);
      },
    );
  });
}

Widget _app(Widget home) => MaterialApp(
  locale: const Locale('tr'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: home,
);
