import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/performance/net_line_chart.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/performance/perf_period_segment.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/performance/perf_subject_card.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/performance/perf_summary_card.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/performance/performance_logic.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final DateTime now = DateTime(2026, 11, 26, 15);

TestResult result(
  String subject,
  String type,
  DateTime takenLocal,
  double net, {
  int total = 40,
  int correct = 0,
  int wrong = 0,
  int blank = 0,
  String? topic,
}) => TestResult(
  id: '$subject-$type-${takenLocal.day}-$topic',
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

StudySession session(String subject, int day, int minutes, {String? topic}) =>
    StudySession(
      id: '$subject-$day-$topic-$minutes',
      studentId: 'student',
      subject: subject,
      topic: topic,
      status: 'Completed',
      source: 'Stopwatch',
      effectiveMinutes: minutes,
      breakMinutes: 0,
      startedAtUtc: DateTime(2026, 11, day, 18).toUtc(),
    );

final List<TestResult> branch = <TestResult>[
  result(
    'Matematik',
    'Branch',
    DateTime(2026, 11, 2, 19),
    21,
    correct: 24,
    wrong: 12,
    blank: 4,
  ),
  result(
    'Matematik',
    'Branch',
    DateTime(2026, 11, 16, 20),
    22.5,
    correct: 25,
    wrong: 10,
    blank: 5,
  ),
  result(
    'Matematik',
    'Branch',
    DateTime(2026, 11, 25, 17),
    26,
    correct: 28,
    wrong: 8,
    blank: 4,
  ),
];

final List<TestResult> allTests = <TestResult>[
  ...branch,
  result(
    'Matematik',
    'Topic',
    DateTime(2026, 11, 9, 20),
    11.75,
    total: 20,
    correct: 13,
    wrong: 5,
    blank: 2,
    topic: 'Türev',
  ),
  result(
    'Matematik',
    'Topic',
    DateTime(2026, 11, 24, 21),
    14,
    total: 20,
    correct: 15,
    wrong: 4,
    blank: 1,
    topic: 'Türev',
  ),
  result(
    'Kimya',
    'Topic',
    DateTime(2026, 11, 21, 17),
    9.25,
    total: 15,
    correct: 10,
    wrong: 3,
    blank: 2,
    topic: 'Mol kavramı',
  ),
  result(
    'Geometri',
    'Practice',
    DateTime(2026, 11, 20, 17),
    22.5,
    correct: 25,
    wrong: 10,
    blank: 5,
  ),
];

final List<StudySession> allSessions = <StudySession>[
  session('Matematik', 3, 65, topic: 'Fonksiyonlar'),
  session('Matematik', 8, 60, topic: 'Fonksiyonlar'),
  session('Matematik', 12, 60, topic: 'Fonksiyonlar'),
  session('Matematik', 15, 70, topic: 'Fonksiyonlar'),
  session('Matematik', 18, 60, topic: 'Limit'),
  session('Matematik', 22, 55, topic: 'İntegral'),
  session('Matematik', 25, 45, topic: 'Türev'),
  session('Matematik', 25, 25, topic: 'İntegral'),
  session('Matematik', 26, 45, topic: 'Türev'),
  session('Fizik', 24, 30, topic: 'Newton yasaları'),
];

PerfSubject subject(String name) => buildPerformance(
  sessions: allSessions,
  tests: allTests,
  period: PerfPeriod.month,
  now: now,
).subjects.firstWhere((PerfSubject s) => s.name == name);

Widget host(Widget child, {Locale locale = const Locale('tr')}) => MaterialApp(
  locale: locale,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(
    body: SingleChildScrollView(
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    ),
  ),
);

class _CardHarness extends StatelessWidget {
  const _CardHarness({
    required this.subject,
    this.expanded = true,
    this.seriesKey,
    this.showFreeNote = false,
    this.log,
  });

  final PerfSubject subject;
  final bool expanded;
  final String? seriesKey;
  final bool showFreeNote;
  final List<String>? log;

  @override
  Widget build(BuildContext context) => PerfSubjectCard(
    subject: subject,
    maxMinutes: 485,
    period: PerfPeriod.month,
    expanded: expanded,
    onToggle: () => log?.add('toggle'),
    seriesKey: seriesKey,
    onSeries: (String key) => log?.add('series:$key'),
    pointIndex: null,
    onPoint: (int i) => log?.add('point:$i'),
    targetFor: (PerfSeries s) => null,
    showFreeNote: showFreeNote,
    onStudy: () => log?.add('study'),
    onAddTest: () => log?.add('test'),
    onPlus: () => log?.add('plus'),
  );
}

void main() {
  // Kart açıkken uzundur; tüm eylemler aynı anda görünsün.
  setUp(() {
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    binding.platformDispatcher.views.first.physicalSize = const Size(600, 3000);
    binding.platformDispatcher.views.first.devicePixelRatio = 1;
  });
  tearDown(() {
    final binding = TestWidgetsFlutterBinding.ensureInitialized();
    binding.platformDispatcher.views.first.resetPhysicalSize();
    binding.platformDispatcher.views.first.resetDevicePixelRatio();
  });

  group('PerfSummaryCard', () {
    testWidgets('süre, soru, net oranı ve doğru/yanlış/boş dağılımını yazar', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(
          const PerfSummaryCard(
            summary: PerfSummary(
              minutes: 975,
              days: 20,
              sessionCount: 24,
              questions: 175,
              correct: 115,
              wrong: 42,
              blank: 18,
              netRatioPercent: 61,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Çalışma süresi'), findsOneWidget);
      expect(find.text('16 sa 15 dk'), findsOneWidget);
      expect(find.text('20 gün · 24 çalışma'), findsOneWidget);
      expect(find.text('Çözülen soru'), findsOneWidget);
      expect(find.text('175'), findsOneWidget);
      expect(find.text('Net oranı %61'), findsOneWidget);
      expect(find.text('115 doğru · 42 yanlış · 18 boş'), findsOneWidget);
      expect(find.byType(AnswerSplitBar), findsOneWidget);
    });

    testWidgets('dönemde test yoksa çubuk çizilmez', (tester) async {
      await tester.pumpWidget(
        host(
          const PerfSummaryCard(
            summary: PerfSummary(
              minutes: 200,
              days: 4,
              sessionCount: 6,
              questions: 0,
              correct: 0,
              wrong: 0,
              blank: 0,
              netRatioPercent: null,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('0'), findsOneWidget);
      expect(find.text('Bu dönemde test sonucu yok'), findsOneWidget);
      expect(find.byType(AnswerSplitBar), findsNothing);
    });
  });

  testWidgets('PerfPeriodSegment dokunulan dönemi bildirir', (tester) async {
    PerfPeriod? picked;
    await tester.pumpWidget(
      host(
        PerfPeriodSegment(
          value: PerfPeriod.month,
          onChanged: (PerfPeriod p) => picked = p,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bu hafta'));
    expect(picked, PerfPeriod.week);
  });

  group('NetLineChart', () {
    testWidgets('her sonuç dokunulabilir, seçilinin değeri yazılır', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      int? picked;
      await tester.pumpWidget(
        host(
          NetLineChart(
            points: branch,
            maxQuestions: 40,
            selected: 2,
            onSelect: (int i) => picked = i,
            seriesLabel: 'Branş denemesi',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('2 Kas, 21 net'), findsOneWidget);
      expect(find.bySemanticsLabel('16 Kas, 22,5 net'), findsOneWidget);
      expect(find.bySemanticsLabel('25 Kas, 26 net'), findsOneWidget);
      expect(find.text('26'), findsOneWidget);
      expect(find.text('Hedef 30'), findsNothing);

      await tester.tap(find.bySemanticsLabel('2 Kas, 21 net'));
      expect(picked, 0);
      handle.dispose();
    });

    testWidgets('hedef verilince etiketi görünür', (tester) async {
      await tester.pumpWidget(
        host(
          NetLineChart(
            points: branch,
            maxQuestions: 40,
            selected: 2,
            onSelect: (_) {},
            seriesLabel: 'Branş denemesi',
            target: 30,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Hedef 30'), findsOneWidget);
    });

    testWidgets('aralık dışı netlerle çökmez', (tester) async {
      await tester.pumpWidget(
        host(
          NetLineChart(
            points: <TestResult>[
              result(
                'Fizik',
                'Topic',
                DateTime(2026, 11, 20, 10),
                -2,
                total: 20,
              ),
              result(
                'Fizik',
                'Topic',
                DateTime(2026, 11, 21, 10),
                30,
                total: 20,
              ),
            ],
            maxQuestions: 20,
            selected: 1,
            onSelect: (_) {},
            seriesLabel: 'Konu testi',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('PerfSubjectCard', () {
    testWidgets('kapalıyken süre, son test ve farkı gösterir', (tester) async {
      final log = <String>[];
      await tester.pumpWidget(
        host(
          _CardHarness(
            subject: subject('Matematik'),
            expanded: false,
            log: log,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Matematik'), findsOneWidget);
      expect(find.text('Ma'), findsOneWidget);
      expect(find.text('8 sa 5 dk'), findsOneWidget);
      expect(find.text('9 çalışma · son test 26 net'), findsOneWidget);
      expect(find.text('+3,5'), findsOneWidget);
      expect(find.text('Çalış'), findsNothing);

      await tester.tap(find.text('Matematik'));
      expect(log, <String>['toggle']);
    });

    testWidgets('açıkken seri çipleri, grafik, konular ve eylemler görünür', (
      tester,
    ) async {
      final log = <String>[];
      final math = subject('Matematik');
      await tester.pumpWidget(
        host(_CardHarness(subject: math, showFreeNote: true, log: log)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Branş denemesi'), findsOneWidget);
      expect(find.text('Türev · Konu testi'), findsOneWidget);
      expect(find.byType(NetLineChart), findsOneWidget);
      expect(find.text('25 Kas · 26 net'), findsOneWidget);
      expect(find.text('Öncekinden +3,5'), findsOneWidget);
      expect(
        find.text('40 soru · 28 doğru · 8 yanlış · 4 boş'),
        findsOneWidget,
      );
      expect(find.text('Konulara göre süre · bu ay'), findsOneWidget);
      expect(find.text('Fonksiyonlar'), findsOneWidget);
      expect(find.text('4 sa 15 dk'), findsOneWidget);
      expect(
        find.text('Ücretsiz üyelikte son 30 günün sonuçları görünür.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Türev · Konu testi'));
      await tester.tap(find.text('Çalış'));
      await tester.tap(find.text('Test sonucu gir'));
      await tester.tap(find.text('Plus\'a geç'));
      expect(log, <String>[
        'series:${math.series.last.key}',
        'study',
        'test',
        'plus',
      ]);
    });

    testWidgets('seçili seri verilince onun sonuçları gösterilir', (
      tester,
    ) async {
      final math = subject('Matematik');
      await tester.pumpWidget(
        host(_CardHarness(subject: math, seriesKey: math.series.last.key)),
      );
      await tester.pumpAndSettle();
      expect(find.text('24 Kas · 14 net'), findsOneWidget);
      expect(find.text('Öncekinden +2,25'), findsOneWidget);
    });

    testWidgets('tek sonuçlu seride grafik yerine ipucu çıkar', (tester) async {
      await tester.pumpWidget(host(_CardHarness(subject: subject('Kimya'))));
      await tester.pumpAndSettle();
      expect(find.byType(NetLineChart), findsNothing);
      expect(find.text('Mol kavramı · Konu testi'), findsOneWidget);
      expect(find.text('21 Kas · 9,25 net'), findsOneWidget);
      expect(
        find.text('Gelişimi görmek için aynı testten bir sonuç daha gir.'),
        findsOneWidget,
      );
      expect(
        find.text('Ücretsiz üyelikte son 30 günün sonuçları görünür.'),
        findsNothing,
      );
    });

    testWidgets('testi olmayan derste açıklama çıkar', (tester) async {
      await tester.pumpWidget(host(_CardHarness(subject: subject('Fizik'))));
      await tester.pumpAndSettle();
      expect(find.text('1 çalışma · test yok'), findsOneWidget);
      expect(
        find.text('Bu dersten henüz test sonucu girmedin.'),
        findsOneWidget,
      );
      expect(find.text('Newton yasaları'), findsOneWidget);
    });

    testWidgets('bilinmeyen test türü "Test" adıyla gösterilir', (
      tester,
    ) async {
      await tester.pumpWidget(host(_CardHarness(subject: subject('Geometri'))));
      await tester.pumpAndSettle();
      expect(find.text('Test'), findsOneWidget);
      expect(find.text('0 çalışma · son test 22,5 net'), findsOneWidget);
    });

    testWidgets('süre ve fark hapı satırın sağına yaslanır', (tester) async {
      await tester.pumpWidget(
        host(_CardHarness(subject: subject('Matematik'))),
      );
      await tester.pumpAndSettle();
      final double barRight = tester
          .getTopRight(find.byType(AnswerSplitBar))
          .dx;
      // Kapalı satırdaki "+3,5" hapı içerik sütununun sağ kenarındadır.
      final double columnRight = tester
          .getTopRight(find.byType(PerfDiffPill).first)
          .dx;
      expect(
        tester.getTopRight(find.text('8 sa 5 dk')).dx,
        moreOrLessEquals(columnRight, epsilon: 1),
      );
      expect(
        tester.getTopRight(find.byType(PerfDiffPill).last).dx,
        moreOrLessEquals(barRight, epsilon: 1),
      );
    });

    testWidgets('dar alanda iki eylem alt alta dizilir, genişte yan yana', (
      tester,
    ) async {
      Future<void> pumpAt(double width) async {
        await tester.pumpWidget(
          host(
            Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: width,
                child: _CardHarness(subject: subject('Fizik')),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await pumpAt(290);
      expect(
        tester.getTopLeft(find.text('Test sonucu gir')).dy,
        greaterThan(tester.getBottomLeft(find.text('Çalış')).dy),
      );
      // Tek satır: düğme yazısı kelime kelime bölünmez.
      expect(tester.getSize(find.text('Test sonucu gir')).height, lessThan(24));

      await pumpAt(360);
      expect(
        tester.getCenter(find.text('Test sonucu gir')).dy,
        moreOrLessEquals(tester.getCenter(find.text('Çalış')).dy, epsilon: 1),
      );
    });

    testWidgets('İngilizcede metinler çevrilir', (tester) async {
      await tester.pumpWidget(
        host(
          _CardHarness(subject: subject('Matematik')),
          locale: const Locale('en'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Branch exam'), findsOneWidget);
      expect(find.text('Study'), findsOneWidget);
      expect(find.text('Çalış'), findsNothing);
    });
  });

  group('gözden geçirme düzeltmeleri', () {
    List<TestResult> six({double lastTwo = 20}) => <TestResult>[
      for (int i = 0; i < 6; i++)
        result(
          'Fizik',
          'Branch',
          DateTime(2026, 11, 10 + i, 10),
          i < 4 ? 10.0 + i : lastTwo,
          correct: 20,
          wrong: 10,
          blank: 10,
        ),
    ];

    Widget chart(
      List<TestResult> points, {
      required double width,
      ValueChanged<int>? onSelect,
    }) => host(
      Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: width,
          child: NetLineChart(
            points: points,
            maxQuestions: 40,
            selected: points.length - 1,
            onSelect: onSelect ?? (_) {},
            seriesLabel: 'Branş denemesi',
          ),
        ),
      ),
    );

    testWidgets('360 genişlikteki kartta (298) altı sonucun altısı da çizilir', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(chart(six(), width: 298));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel(RegExp(r' net$')), findsNWidgets(6));
      expect(
        find.bySemanticsLabel('Branş denemesi net grafiği, 6 sonuç'),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('dar alanda grafiğin adı çizilen sonuç sayısını söyler', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(chart(six(), width: 200));
      await tester.pumpAndSettle();
      final int drawn = find
          .bySemanticsLabel(RegExp(r' net$'))
          .evaluate()
          .length;
      expect(drawn, lessThan(6));
      expect(
        find.bySemanticsLabel('Branş denemesi net grafiği, $drawn sonuç'),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('seçili değerin etiketi komşu noktanın dokunuşunu yutmaz', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      int? picked;
      await tester.pumpWidget(
        chart(six(), width: 328, onSelect: (int i) => picked = i),
      );
      await tester.pumpAndSettle();
      // Son iki sonuç aynı nette: seçili (6.) noktanın değer etiketi 5. noktanın
      // 44px'lik dokunma alanının üstüne taşar.
      final Offset last = tester.getCenter(
        find.bySemanticsLabel('15 Kas, 20 net'),
      );
      await tester.tapAt(last + const Offset(-34, -18));
      expect(picked, 4);
      handle.dispose();
    });

    testWidgets('ücretsiz üyelikte testsiz ders "hiç girmedin" demez', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(_CardHarness(subject: subject('Fizik'), showFreeNote: true)),
      );
      await tester.pumpAndSettle();
      expect(find.text('1 çalışma · son 30 günde test yok'), findsOneWidget);
      expect(
        find.text('Son 30 günde bu dersten test sonucu yok.'),
        findsOneWidget,
      );
      expect(find.text('Bu dersten henüz test sonucu girmedin.'), findsNothing);
      expect(
        find.text('Ücretsiz üyelikte son 30 günün sonuçları görünür.'),
        findsOneWidget,
      );
      expect(find.text('Plus\'a geç'), findsOneWidget);
    });
  });
}
