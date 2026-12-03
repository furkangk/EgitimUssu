import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/child_detail/child_detail_view.dart';
import 'package:egitim_ussu_mobile/features/reporting/domain/reporting_contracts.dart';
import 'package:egitim_ussu_mobile/features/reporting/presentation/cubit/student_report_cubit.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Veli Çocuk detayı ÇD1 (2026-12-03): görünüm. Bugün 26 Kasım 2026 Perşembe;
/// 8 haftalık pencere 5 Ekim – 23 Kasım Pazartesileri.
final DateTime _now = DateTime(2026, 11, 26, 14);

ChildDashboard _dashboard({
  int last7 = 245,
  int streak = 6,
  bool studyShared = true,
  bool hasData = true,
  List<ChildSubjectMinutes> subjects = const <ChildSubjectMinutes>[],
  ChildTests tests = const ChildTests(isShared: true, items: <ChildTestItem>[]),
  List<ChildUpcomingLesson> upcoming = const <ChildUpcomingLesson>[],
  AssignmentSummary assignments = const AssignmentSummary(
    totalCount: 0,
    openCount: 0,
    completedCount: 0,
  ),
  List<PaymentSummary> paymentSummaries = const <PaymentSummary>[],
  List<ParentPaymentLine> paymentLines = const <ParentPaymentLine>[],
}) => ChildDashboard(
  studentId: 'elif',
  linkStatus: 'Approved',
  childDisplayName: 'Elif',
  study: StudySummary(
    weeklyStudyMinutes: last7,
    streakDays: streak,
    hasData: hasData,
    isShared: studyShared,
    subjectBreakdown: subjects,
  ),
  lessons: const LessonSummary(completedLessonCount: 0, plannedLessonCount: 0),
  assignments: assignments,
  payments: PaymentSummary(
    currency: 'TRY',
    expectedTotal: 0,
    collectedTotal: 0,
    outstandingTotal: 0,
  ),
  paymentSummaries: paymentSummaries,
  paymentLines: paymentLines,
  tests: tests,
  upcomingLessons: upcoming,
);

StudentStudyWeek _week(
  int month,
  int day,
  int minutes, [
  int sessions = 0,
  int tests = 0,
]) => StudentStudyWeek(
  year: 2026,
  weekOfYear: 0,
  weekStart: DateTime.utc(2026, month, day),
  studyMinutes: minutes,
  sessionCount: sessions,
  testCount: tests,
);

StudentPerformanceMonth _perf(
  String subject,
  int month,
  double ratio,
  int tests,
) => StudentPerformanceMonth(
  subject: subject,
  year: 2026,
  month: month,
  masteryScore: 0,
  averageNet: ratio,
  testCount: tests,
  delta: 0,
);

StudentReportState _report({
  ReportingStatus status = ReportingStatus.loaded,
  List<StudentStudyWeek> weeks = const <StudentStudyWeek>[],
  List<StudentPerformanceMonth> performance = const <StudentPerformanceMonth>[],
}) =>
    StudentReportState(status: status, weeks: weeks, performance: performance);

class _Calls {
  int retry = 0, lessons = 0, assignments = 0, payments = 0;
}

Future<_Calls> _pump(
  WidgetTester tester,
  ChildDashboard dashboard, {
  StudentReportState? report,
  String name = 'Elif',
  double textScale = 1,
  Widget? messageButton,
}) async {
  final calls = _Calls();
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('tr'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ParentChildDetailView(
            dashboard: dashboard,
            childName: name,
            colorIndex: 0,
            report: report ?? _report(),
            onRetryReport: () => calls.retry++,
            onLessons: () => calls.lessons++,
            onAssignments: () => calls.assignments++,
            onPayments: () => calls.payments++,
            messageButton: messageButton,
            now: _now,
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  return calls;
}

void main() {
  testWidgets('son 7 gün, kıyas ve 8 hafta', (tester) async {
    await _pump(
      tester,
      _dashboard(),
      report: _report(
        weeks: <StudentStudyWeek>[_week(11, 9, 250, 9, 3), _week(11, 16, 225)],
      ),
    );

    expect(find.text('Detaylı gelişim'), findsOneWidget);
    expect(find.text('6 gün seri'), findsOneWidget);
    expect(find.text('4 sa 5 dk'), findsOneWidget);
    expect(find.text('son 7 gün'), findsOneWidget);
    // biten çalışmalı haftalar: 250 ve 225 → ortalama 238
    expect(
      find.text('Önceki haftaların ortalamasından 7 dk fazla'),
      findsOneWidget,
    );
    for (var i = 0; i < 8; i++) {
      expect(find.byKey(ValueKey('child-detail-week-$i')), findsOneWidget);
    }
    expect(find.text('5 Eki'), findsOneWidget);
    expect(find.text('23 Kas'), findsOneWidget);
  });

  testWidgets('çubuğa dokununca hafta satırı değişir', (tester) async {
    await _pump(
      tester,
      _dashboard(),
      report: _report(
        weeks: <StudentStudyWeek>[_week(11, 9, 250, 9, 3), _week(11, 16, 225)],
      ),
    );

    expect(
      find.text('Bu hafta (sürüyor) · 0 dk · 0 oturum · 0 deneme'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('child-detail-week-5')));
    await tester.pump();

    expect(
      find.text('9 Kas haftası · 4 sa 10 dk · 9 oturum · 3 deneme'),
      findsOneWidget,
    );
    expect(
      find.text('Bu hafta (sürüyor) · 0 dk · 0 oturum · 0 deneme'),
      findsNothing,
    );
  });

  testWidgets(
    'deneme kapalı: hafta satırında deneme sayısı yok, tek Başarı ve denemeler kartı',
    (tester) async {
      await _pump(
        tester,
        _dashboard(
          tests: const ChildTests(isShared: false, items: <ChildTestItem>[]),
        ),
        report: _report(weeks: <StudentStudyWeek>[_week(11, 16, 225)]),
      );

      expect(find.text('Bu hafta (sürüyor) · 0 dk · 0 oturum'), findsOneWidget);
      expect(find.text('Başarı ve denemeler'), findsOneWidget);
      expect(
        find.text('Elif deneme sonuçlarını seninle paylaşmıyor.'),
        findsOneWidget,
      );
      expect(find.text('Derslere göre başarı'), findsNothing);
      expect(find.text('Deneme sonuçları'), findsNothing);
    },
  );

  testWidgets('çalışma kapalı: tek paylaşmıyor satırı, süre ve haftalar yok', (
    tester,
  ) async {
    await _pump(
      tester,
      _dashboard(studyShared: false, last7: 0, streak: 0, hasData: false),
    );

    expect(find.text('Çalışma'), findsOneWidget);
    expect(
      find.text('Elif çalışma süresini seninle paylaşmıyor.'),
      findsOneWidget,
    );
    expect(find.text('son 7 gün'), findsNothing);
    expect(find.textContaining('0 dk'), findsNothing);
    expect(find.byKey(const ValueKey('child-detail-week-0')), findsNothing);
  });

  testWidgets(
    'başarı satırı: net oranı yüzdesi, önceki aya göre fark, ay ve deneme sayısı',
    (tester) async {
      await _pump(
        tester,
        _dashboard(),
        report: _report(
          performance: <StudentPerformanceMonth>[
            _perf('Matematik', 11, 0.82, 4),
            _perf('Matematik', 10, 0.77, 3),
            _perf('Kimya', 11, 0.55, 2),
            _perf('Kimya', 10, 0.57, 2),
          ],
        ),
      );

      expect(find.text('Derslere göre başarı'), findsOneWidget);
      expect(find.text('önceki aya göre'), findsOneWidget);
      expect(find.text('%82'), findsOneWidget);
      expect(find.text('+5'), findsOneWidget);
      expect(find.text('−2'), findsOneWidget);
      expect(find.text('Kasım · 4 deneme'), findsOneWidget);
      // Matematik (82) Kimya'dan (55) önce
      expect(
        tester.getTopLeft(find.text('Matematik')).dy,
        lessThan(tester.getTopLeft(find.text('Kimya')).dy),
      );
    },
  );

  testWidgets('deneme satırı ve öncekine göre fark', (tester) async {
    await _pump(
      tester,
      _dashboard(
        tests: ChildTests(
          isShared: true,
          items: <ChildTestItem>[
            ChildTestItem(
              title: 'TYT · Genel deneme',
              net: 74,
              takenOnUtc: DateTime.utc(2026, 11, 17, 12),
            ),
            ChildTestItem(
              title: 'TYT · Genel deneme',
              net: 78.5,
              takenOnUtc: DateTime.utc(2026, 11, 24, 12),
            ),
          ],
        ),
      ),
    );

    expect(find.text('Deneme sonuçları'), findsOneWidget);
    expect(find.text('Son 2'), findsOneWidget);
    expect(find.text('24 Kas Salı'), findsOneWidget);
    expect(find.text('78,5 net'), findsOneWidget);
    expect(find.text('74 net'), findsOneWidget);
    expect(find.text('+4,5 net · öncekine göre'), findsOneWidget);
    expect(find.text('Başarı ve denemeler'), findsNothing);
  });

  testWidgets('son 7 gün 0, eski haftalar var: grafik ve az kıyası', (
    tester,
  ) async {
    await _pump(
      tester,
      _dashboard(last7: 0, streak: 0, hasData: false),
      report: _report(weeks: <StudentStudyWeek>[_week(11, 16, 120)]),
    );

    expect(
      find.text('Önceki haftaların ortalamasından 2 sa az'),
      findsOneWidget,
    );
    expect(find.text('Son 7 günde çalışma yok'), findsNothing);
    expect(find.byKey(const ValueKey('child-detail-week-7')), findsOneWidget);
    expect(find.text('6 gün seri'), findsNothing);
  });

  testWidgets(
    'rapor yüklenirken: son 7 gün sayısı ve gösterge, boş durum yok',
    (tester) async {
      await _pump(
        tester,
        _dashboard(last7: 0, streak: 0, hasData: false),
        report: _report(status: ReportingStatus.loading),
      );

      expect(find.text('0 dk'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Son 7 günde çalışma yok'), findsNothing);
      expect(find.text('Başarı ve denemeler'), findsNothing);
    },
  );

  testWidgets('rapor hatası: hata satırı ve tekrar dene', (tester) async {
    final calls = await _pump(
      tester,
      _dashboard(),
      report: _report(status: ReportingStatus.failure),
    );

    expect(find.text('4 sa 5 dk'), findsOneWidget);
    expect(find.text('Haftalık veriler yüklenemedi.'), findsOneWidget);
    expect(find.textContaining('ortalamasından'), findsNothing);
    await tester.tap(find.text('Tekrar dene'));
    expect(calls.retry, 1);
  });

  testWidgets('veri yok durumu', (tester) async {
    await _pump(tester, _dashboard(last7: 0, streak: 0, hasData: false));

    expect(find.text('Son 7 günde çalışma yok'), findsOneWidget);
    expect(
      find.text(
        'Henüz çalışma kaydı yok. Elif çalıştıkça haftalar burada görünür.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('child-detail-week-0')), findsNothing);
    expect(
      find.text(
        'Henüz deneme sonucu yok. Elif deneme girdikçe burada görünür.',
      ),
      findsOneWidget,
    );
    expect(find.text('Planlanmış ders yok'), findsOneWidget);
    expect(find.text('Ödev yok'), findsOneWidget);
    expect(find.text('Ödeme kaydı yok'), findsOneWidget);
  });

  testWidgets('derslere göre dakika dağılımı', (tester) async {
    await _pump(
      tester,
      _dashboard(
        subjects: const <ChildSubjectMinutes>[
          ChildSubjectMinutes(subject: 'Fizik', minutes: 70),
          ChildSubjectMinutes(subject: 'Matematik', minutes: 95),
        ],
      ),
      report: _report(weeks: <StudentStudyWeek>[_week(11, 16, 225)]),
    );

    expect(find.text('Son 7 gün derslere göre'), findsOneWidget);
    expect(find.text('Matematik'), findsOneWidget);
    expect(find.text('95 dk'), findsOneWidget);
    expect(find.text('70 dk'), findsOneWidget);
  });

  testWidgets('bağlantılar: ders, ödev, ödeme satırları ve geri çağrılar', (
    tester,
  ) async {
    final start = DateTime(2026, 11, 26, 17).toUtc();
    final calls = await _pump(
      tester,
      _dashboard(
        upcoming: <ChildUpcomingLesson>[
          ChildUpcomingLesson(
            id: 'l1',
            subject: 'Matematik',
            startAtUtc: start,
            endAtUtc: start.add(const Duration(hours: 1)),
          ),
        ],
        assignments: const AssignmentSummary(
          totalCount: 9,
          openCount: 2,
          completedCount: 7,
        ),
        paymentSummaries: <PaymentSummary>[
          PaymentSummary(
            currency: 'TRY',
            expectedTotal: 300000,
            collectedTotal: 150000,
            outstandingTotal: 150000,
          ),
        ],
        paymentLines: <ParentPaymentLine>[
          ParentPaymentLine(
            id: 'p1',
            description: 'Kasım',
            currency: 'TRY',
            expectedAmount: 150000,
            collectedAmount: 0,
            status: 'Overdue',
            dueDate: DateTime(2026, 11, 10),
          ),
        ],
      ),
    );

    expect(find.text('Dersler, ödevler ve ödemeler'), findsOneWidget);
    expect(find.text('Sıradaki: Bugün 17:00 · Matematik'), findsOneWidget);
    expect(find.text('2 açık · 7 tamamlandı'), findsOneWidget);
    expect(find.text('1 gecikmiş · 1.500 ₺ kalan'), findsOneWidget);

    await tester.ensureVisible(find.text('Dersler'));
    await tester.tap(find.text('Dersler'));
    await tester.tap(find.text('Ödevler'));
    await tester.tap(find.text('Ödemeler'));
    expect(calls.lessons, 1);
    expect(calls.assignments, 1);
    expect(calls.payments, 1);
  });

  testWidgets('ödev ve ödeme satırının sakin durumları', (tester) async {
    await _pump(
      tester,
      _dashboard(
        assignments: const AssignmentSummary(
          totalCount: 4,
          openCount: 0,
          completedCount: 4,
        ),
        paymentSummaries: <PaymentSummary>[
          PaymentSummary(
            currency: 'TRY',
            expectedTotal: 150000,
            collectedTotal: 150000,
            outstandingTotal: 0,
          ),
        ],
      ),
    );

    expect(find.text('Açık ödev yok · 4 tamamlandı'), findsOneWidget);
    expect(find.text('Hepsi ödendi'), findsOneWidget);
  });

  testWidgets('dar ekran, büyük yazı: taşma yok', (tester) async {
    tester.view.physicalSize = const Size(960, 9000);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await _pump(
      tester,
      _dashboard(
        subjects: const <ChildSubjectMinutes>[
          ChildSubjectMinutes(subject: 'Matematik', minutes: 95),
          ChildSubjectMinutes(subject: 'Fizik', minutes: 70),
          ChildSubjectMinutes(subject: 'Kimya', minutes: 45),
          ChildSubjectMinutes(subject: 'Biyoloji', minutes: 35),
        ],
        tests: ChildTests(
          isShared: true,
          items: <ChildTestItem>[
            ChildTestItem(
              title: 'Matematik · Branş denemesi',
              net: 11.25,
              takenOnUtc: DateTime.utc(2026, 11, 24, 12),
            ),
            ChildTestItem(
              title: 'Matematik · Branş denemesi',
              net: 17.5,
              takenOnUtc: DateTime.utc(2026, 11, 20, 12),
            ),
          ],
        ),
      ),
      name: 'Elif Nur Yılmazoğlu Karadeniz',
      textScale: 1.3,
      messageButton: OutlinedButton.icon(
        onPressed: () {},
        icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
        label: const Text('Mesaj'),
      ),
      report: _report(
        weeks: <StudentStudyWeek>[_week(11, 9, 250, 9, 3), _week(11, 16, 225)],
        performance: <StudentPerformanceMonth>[_perf('Matematik', 11, 0.82, 4)],
      ),
    );

    expect(tester.takeException(), isNull);
  });
}
