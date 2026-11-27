import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/core/theme/app_theme.dart';
import 'package:egitim_ussu_mobile/features/scheduling/domain/scheduling_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/cubit/study_timer_state.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/pages/study_timer_page.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/timer/discard_confirm_sheet.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/timer/timer_records_view.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/timer/timer_running_view.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/timer/timer_summary_view.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/role_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../helpers/fake_scheduling_repository.dart';

StudySession _session({
  String id = 'run1',
  String status = 'Running',
  String subject = 'Matematik',
  String? topic = 'Türev',
  Duration ago = Duration.zero,
}) => StudySession(
  id: id,
  studentId: 'student',
  subject: subject,
  topic: topic,
  status: status,
  source: 'Stopwatch',
  effectiveMinutes: 0,
  breakMinutes: 0,
  startedAtUtc: DateTime.now().toUtc().subtract(ago),
);

StudyTimerState _state({
  bool running = true,
  int elapsed = 1350,
  int breakSeconds = 0,
  int breakCount = 0,
  int? target = 45,
  String subject = 'Matematik',
  String? topic = 'Türev',
}) => StudyTimerState(
  session: _session(
    status: running ? 'Running' : 'Paused',
    subject: subject,
    topic: topic,
  ),
  elapsedSeconds: elapsed,
  breakSeconds: breakSeconds,
  breakCount: breakCount,
  targetMinutes: target,
);

Widget _host(Widget child, {String locale = 'tr', double scale = 1}) =>
    MaterialApp(
      theme: AppTheme.lightTheme,
      locale: Locale(locale),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, c) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(scale)),
        child: c!,
      ),
      home: Scaffold(body: child),
    );

class _Calls {
  int pause = 0;
  int resume = 0;
  int finish = 0;
  int discard = 0;
}

Widget _running(StudyTimerState state, _Calls calls) => TimerRunningView(
  state: state,
  onPause: () => calls.pause++,
  onResume: () => calls.resume++,
  onFinish: () => calls.finish++,
  onDiscard: () => calls.discard++,
);

int _ticksOf(WidgetTester tester, Color color) => tester
    .widgetList<Container>(find.byKey(const ValueKey<String>('tick')))
    .where((c) => (c.decoration! as BoxDecoration).color == color)
    .length;

void main() {
  tearDown(injector.reset);

  group('TimerRunningView', () {
    testWidgets('çalışırken: 60 çentik, hedefe oranla teal; Mola ver + Bitir', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(400, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final _Calls calls = _Calls();
      await tester.pumpWidget(_host(_running(_state(), calls)));

      expect(find.byKey(const ValueKey<String>('tick')), findsNWidgets(60));
      expect(_ticksOf(tester, AppColors.accentTeal), 30);
      expect(_ticksOf(tester, AppColors.border), 30);
      expect(find.text('Çalışıyor · Matematik · Türev'), findsOneWidget);
      // Kadran ve Toplam süre (mola yokken) aynı değeri gösterir.
      expect(find.text('22:30'), findsNWidgets(2));
      expect(find.text('hedef 45 dk'), findsOneWidget);
      expect(find.text('22 dk 30 sn kaldı'), findsOneWidget);
      expect(find.text('Mola ver'), findsOneWidget);
      expect(find.text('Bitir'), findsOneWidget);
      expect(find.text('Devam et'), findsNothing);
      expect(find.text('Toplam süre'), findsOneWidget);
      expect(find.text('0 kez · 00:00'), findsOneWidget);

      await tester.tap(find.text('Mola ver'));
      await tester.tap(find.text('Bitir'));
      expect(calls.pause, 1);
      expect(calls.finish, 1);
    });

    testWidgets('molada: yalnız Devam et, "Molada", turuncu çentikler', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(400, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final _Calls calls = _Calls();
      await tester.pumpWidget(
        _host(
          _running(
            _state(running: false, breakSeconds: 125, breakCount: 2),
            calls,
          ),
        ),
      );

      expect(find.text('Devam et'), findsOneWidget);
      expect(find.text('Mola ver'), findsNothing);
      expect(find.text('Bitir'), findsNothing);
      expect(find.textContaining('Molada'), findsOneWidget);
      expect(find.text('Mola 02:05'), findsOneWidget);
      expect(find.text('2 kez · 02:05'), findsOneWidget);
      expect(_ticksOf(tester, AppColors.accentOrange), 30);
      // Toplam = net + mola.
      expect(find.text('24:35'), findsOneWidget);

      await tester.tap(find.text('Devam et'));
      expect(calls.resume, 1);
    });

    testWidgets('hedefe ulaşınca "Hedefe ulaştın" ve tüm çentikler dolu', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(400, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_host(_running(_state(elapsed: 2760), _Calls())));
      expect(find.text('Hedefe ulaştın'), findsOneWidget);
      expect(_ticksOf(tester, AppColors.accentTeal), 60);
    });

    testWidgets(
      'hedef yoksa (geri yüklenmiş seans) hedef satırı yok, kadran boş',
      (tester) async {
        tester.view.physicalSize = const Size(400, 1000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          _host(_running(_state(target: null), _Calls())),
        );
        expect(find.textContaining('hedef'), findsNothing);
        expect(find.textContaining('kaldı'), findsNothing);
        expect(_ticksOf(tester, AppColors.border), 60);
      },
    );

    testWidgets('meşgulken düğmeler ve × devre dışı', (tester) async {
      tester.view.physicalSize = const Size(400, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final _Calls calls = _Calls();
      await tester.pumpWidget(
        _host(_running(_state().copyWith(isBusy: true), calls)),
      );
      await tester.tap(find.text('Mola ver'));
      await tester.tap(find.text('Bitir'));
      await tester.tap(find.byTooltip('Seansı iptal et'));
      await tester.pumpAndSettle();
      expect(calls.pause + calls.finish, 0);
      expect(find.text('Seans iptal edilsin mi?'), findsNothing);
    });

    testWidgets(
      '×: önce onay; "Çalışmaya dön" iptal etmez, "İptal et" bir kez',
      (tester) async {
        tester.view.physicalSize = const Size(400, 1000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final _Calls calls = _Calls();
        await tester.pumpWidget(_host(_running(_state(), calls)));

        await tester.tap(find.byTooltip('Seansı iptal et'));
        await tester.pumpAndSettle();
        expect(find.text('Seans iptal edilsin mi?'), findsOneWidget);
        expect(
          find.text("23 dk'lık çalışma kaydedilmeyecek. Bunu geri alamazsın."),
          findsOneWidget,
        );
        expect(calls.discard, 0);

        await tester.tap(find.text('Çalışmaya dön'));
        await tester.pumpAndSettle();
        expect(find.text('Seans iptal edilsin mi?'), findsNothing);
        expect(calls.discard, 0);

        // Dışarı dokunmak (barrier) da iptal etmez.
        await tester.tap(find.byTooltip('Seansı iptal et'));
        await tester.pumpAndSettle();
        await tester.tapAt(const Offset(200, 20));
        await tester.pumpAndSettle();
        expect(find.text('Seans iptal edilsin mi?'), findsNothing);
        expect(calls.discard, 0);

        await tester.tap(find.byTooltip('Seansı iptal et'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('İptal et'));
        await tester.pumpAndSettle();
        expect(calls.discard, 1);
      },
    );

    testWidgets('showDiscardConfirm: sistem geri false döner', (tester) async {
      bool? result;
      await tester.pumpWidget(
        _host(
          Builder(
            builder: (context) => TextButton(
              onPressed: () async =>
                  result = await showDiscardConfirm(context, elapsedMinutes: 5),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(
        find.text("5 dk'lık çalışma kaydedilmeyecek. Bunu geri alamazsın."),
        findsOneWidget,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(result, isFalse);
    });
  });

  group('TimerSummaryView', () {
    testWidgets('satırlar ve hedef yüzdesi; Kayıtlarıma git', (tester) async {
      tester.view.physicalSize = const Size(400, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var tapped = 0;
      await tester.pumpWidget(
        _host(
          TimerSummaryView(
            summary: _session(status: 'Completed'),
            netSeconds: 1350,
            breakSeconds: 125,
            breakCount: 1,
            targetMinutes: 45,
            onGoToRecords: () => tapped++,
          ),
        ),
      );
      expect(find.text('Çalışma kaydedildi'), findsOneWidget);
      expect(find.text('Matematik · Türev'), findsOneWidget);
      expect(find.text('Net çalışma'), findsOneWidget);
      expect(find.text('22:30'), findsOneWidget);
      expect(find.text('24:35'), findsOneWidget);
      expect(find.text('1 kez · 02:05'), findsOneWidget);
      expect(find.text('%50'), findsOneWidget);
      await tester.tap(find.text('Kayıtlarıma git'));
      expect(tapped, 1);
    });

    testWidgets('hedefe ulaşıldıysa "Ulaşıldı"; hedef yoksa Hedef satırı yok', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(400, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      Widget summary(int? target) => _host(
        TimerSummaryView(
          summary: _session(status: 'Completed', topic: null),
          netSeconds: 2700,
          breakSeconds: 0,
          breakCount: 0,
          targetMinutes: target,
          onGoToRecords: () {},
        ),
      );
      await tester.pumpWidget(summary(45));
      expect(find.text('Ulaşıldı'), findsOneWidget);
      await tester.pumpWidget(summary(null));
      expect(find.text('Hedef'), findsNothing);
    });
  });

  group('StudyTimerPage aktif seans', () {
    Future<_Repo> pumpPage(
      WidgetTester tester, {
      Size size = const Size(400, 1000),
      double scale = 1,
      String locale = 'tr',
      EdgeInsets padding = EdgeInsets.zero,
      Map<String, Object> prefs = const <String, Object>{
        'krono_target_run1': 45,
      },
      Duration ago = const Duration(minutes: 10),
      String subject = 'Matematik',
      bool failComplete = false,
    }) async {
      SharedPreferences.setMockInitialValues(prefs);
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final _Repo repo = _Repo(_session(ago: ago, subject: subject))
        ..failComplete = failComplete;
      injector.registerSingleton<StudyRepository>(repo);
      injector.registerSingleton<SchedulingRepository>(
        FakeSchedulingRepository(),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          locale: Locale(locale),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(scale),
              padding: padding,
              viewPadding: padding,
            ),
            child: child!,
          ),
          home: const StudyTimerPage(studentId: 'student'),
        ),
      );
      await tester.pumpAndSettle();
      return repo;
    }

    /// Cubit'in saniye sayacını kapatır (bekleyen zamanlayıcı kalmasın).
    Future<void> unmount(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    }

    testWidgets('restore: saklı hedefle kadran; üst sekmeler gizli', (
      tester,
    ) async {
      await pumpPage(tester);
      expect(find.byType(TimerRunningView), findsOneWidget);
      expect(find.text('hedef 45 dk'), findsOneWidget);
      expect(find.text('Kayıtlarım'), findsNothing);
      expect(find.text('Çalışmayı başlat'), findsNothing);
      expect(find.byType(BackButton), findsNothing);
      await unmount(tester);
    });

    testWidgets('üst boşluk eklenmez: kart başlığın 16px altında', (
      tester,
    ) async {
      await pumpPage(tester, padding: const EdgeInsets.only(top: 40));
      final double headerBottom = tester
          .getBottomLeft(find.byType(RoleHeader))
          .dy;
      final double cardTop = tester
          .getTopLeft(find.byKey(const Key('krono-run-card')))
          .dy;
      expect(cardTop - headerBottom, 16);
      await unmount(tester);
    });

    testWidgets('× → İptal et: discard bir kez, hazırlığa döner', (
      tester,
    ) async {
      final _Repo repo = await pumpPage(tester);
      await tester.tap(find.byTooltip('Seansı iptal et'));
      await tester.pumpAndSettle();
      expect(repo.discarded, 0);
      await tester.tap(find.text('Çalışmaya dön'));
      await tester.pumpAndSettle();
      expect(repo.discarded, 0);
      expect(find.byType(TimerRunningView), findsOneWidget);

      await tester.tap(find.byTooltip('Seansı iptal et'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('İptal et'));
      await tester.pumpAndSettle();
      expect(repo.discarded, 1);
      expect(find.text('Çalışmayı başlat'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets(
      'başarısız Bitir: hata bir kez gösterilir, kadran saymayı sürdürür',
      (tester) async {
        await pumpPage(tester, failComplete: true);
        final String clockBefore = tester
            .widget<Text>(find.textContaining(RegExp(r'^\d\d:\d\d$')).first)
            .data!;
        await tester.tap(find.text('Bitir'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Sunucu hatası'), findsOneWidget);
        expect(find.byType(TimerRunningView), findsOneWidget);

        // Birkaç saniye (tik) boyunca hep aynı tek bildirim; sonra kapanır ve
        // kuyrukta yenisi yoktur.
        for (int i = 0; i < 3; i++) {
          await tester.pump(const Duration(seconds: 1));
          expect(find.text('Sunucu hatası'), findsOneWidget);
        }
        for (int i = 0; i < 6; i++) {
          await tester.pump(const Duration(seconds: 1));
        }
        expect(find.text('Sunucu hatası'), findsNothing);

        // Sayaç durmadı: saat ilerledi.
        final String clockAfter = tester
            .widget<Text>(find.textContaining(RegExp(r'^\d\d:\d\d$')).first)
            .data!;
        expect(clockAfter, isNot(clockBefore));
        await unmount(tester);
      },
    );

    testWidgets(
      'Bitir → özet → Kayıtlarıma git: Kayıtlarım açılır, liste yeniden yüklenir',
      (tester) async {
        await pumpPage(tester);
        await tester.tap(find.text('Bitir'));
        await tester.pumpAndSettle();
        expect(find.byType(TimerSummaryView), findsOneWidget);
        expect(find.text('Çalışma kaydedildi'), findsOneWidget);
        expect(find.text('Kayıtlarım'), findsNothing);

        await tester.tap(find.text('Kayıtlarıma git'));
        await tester.pumpAndSettle();
        expect(find.byType(TimerSummaryView), findsNothing);
        expect(find.byType(TimerRecordsView), findsOneWidget);
        expect(find.text('Unuttuğun bir çalışmayı ekle'), findsOneWidget);
        // Yeni kayıt listede: Kayıtlarım listesi yalnız bu dokunuşta
        // yeniden yüklenir (özet açılınca yükleme yok).
        expect(find.text('Matematik · Türev'), findsOneWidget);
        await unmount(tester);
      },
    );

    group('küçük ekran 320×568 @1.5', () {
      setUpAll(() async {
        for (final MapEntry<String, String> font in <String, String>{
          'Inter': 'assets/fonts/inter/Inter.ttf',
          'MaterialIcons': 'fonts/MaterialIcons-Regular.otf',
        }.entries) {
          await (FontLoader(
            font.key,
          )..addFont(rootBundle.load(font.value))).load();
        }
      });

      for (final String locale in <String>['tr', 'en']) {
        testWidgets('$locale: çalışırken, molada, onay ve özet taşmaz', (
          tester,
        ) async {
          // Taşma (RenderFlex overflow) hataları testi kendiliğinden düşürür.
          await pumpPage(
            tester,
            size: const Size(320, 568),
            scale: 1.5,
            locale: locale,
            ago: const Duration(hours: 2, minutes: 3),
            subject: 'Matematik ve Geometri Problemleri Uzun Ders Adı',
          );
          expect(find.byType(TimerRunningView), findsOneWidget);
          expect(find.textContaining('02:03:'), findsOneWidget);

          Future<void> tapKey(String key) async {
            await tester.ensureVisible(find.byKey(Key(key)));
            await tester.pumpAndSettle();
            await tester.tap(find.byKey(Key(key)));
            await tester.pumpAndSettle();
          }

          // ListView alt öğeleri tembel kurulur: önce kaydırarak bul.
          Future<void> scrollTo(String key) => tester.scrollUntilVisible(
            find.byKey(Key(key)),
            100,
            scrollable: find.byType(Scrollable).first,
          );

          await tapKey('krono-cancel');
          expect(
            find.byKey(const Key('krono-confirm-discard')),
            findsOneWidget,
          );
          await tapKey('krono-confirm-back');

          await scrollTo('krono-stats');
          await tapKey('krono-pause');
          expect(find.byKey(const Key('krono-resume')), findsOneWidget);
          await scrollTo('krono-stats');
          await tapKey('krono-resume');
          await tapKey('krono-finish');
          expect(find.byType(TimerSummaryView), findsOneWidget);
          await scrollTo('krono-go-records');
          await unmount(tester);
        });
      }
    });
  });
}

class _Repo implements StudyRepository {
  _Repo(StudySession active) : _sessions = <StudySession>[active];

  List<StudySession> _sessions;
  int discarded = 0;
  bool failComplete = false;

  @override
  Future<List<StudySession>> listSessions(String studentId) async {
    return _sessions;
  }

  @override
  Future<List<SubjectCatalog>> listSubjects(String studentId) async =>
      const <SubjectCatalog>[];

  StudySession _with(String status) {
    final StudySession s = _sessions.first;
    return StudySession(
      id: s.id,
      studentId: s.studentId,
      subject: s.subject,
      topic: s.topic,
      status: status,
      source: s.source,
      effectiveMinutes: 10,
      breakMinutes: 0,
      startedAtUtc: s.startedAtUtc,
    );
  }

  @override
  Future<StudySession> pauseSession(String sessionId) async =>
      (_sessions = <StudySession>[_with('Paused')]).first;

  @override
  Future<StudySession> resumeSession(String sessionId) async =>
      (_sessions = <StudySession>[_with('Running')]).first;

  @override
  Future<StudySession> completeSession(
    String sessionId, {
    String? personalNote,
  }) async {
    if (failComplete) throw const ApiException(message: 'Sunucu hatası');
    return (_sessions = <StudySession>[_with('Completed')]).first;
  }

  @override
  Future<void> discardSession(String sessionId) async {
    discarded++;
    _sessions = <StudySession>[_with('Discarded')];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
