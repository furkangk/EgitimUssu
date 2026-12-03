import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/cubit/parent_cubit.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/payments/parent_payments_view.dart';
import 'package:egitim_ussu_mobile/features/payments/domain/payment_contracts.dart'
    show PaymentDeclaration, PaymentRepository;
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_parent_repository.dart';

/// Veli Ödemeler ÖM1+ÖM2+ÖM5 (2026-12-02). Bugün: 2 Aralık 2026 Çarşamba.
final _now = DateTime(2026, 12, 2, 15);

class _Payments implements PaymentRepository {
  final List<(String, int, String?)> declared = <(String, int, String?)>[];
  ApiException? failure;

  @override
  Future<PaymentDeclaration> declarePaid(
    String recordId,
    int amount, {
    String? note,
  }) async {
    if (failure != null) throw failure!;
    declared.add((recordId, amount, note));
    return PaymentDeclaration(
      id: 'd-$recordId',
      paymentRecordId: recordId,
      amount: amount,
      status: 'Declared',
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

ParentPaymentLine _line(
  String id,
  String title,
  int dueOffset,
  int expected,
  int collected,
  String status, {
  String currency = 'TRY',
  String? declaration,
  DateTime? declaredOn,
}) => ParentPaymentLine(
  id: id,
  description: title,
  currency: currency,
  expectedAmount: expected,
  collectedAmount: collected,
  status: status,
  dueDate: DateTime(2026, 12, 2 + dueOffset, 18),
  declarationStatus: declaration,
  declaredOn: declaredOn,
);

ChildDashboard _dashboard({
  List<ParentPaymentLine>? lines,
  List<PaymentSummary>? summaries,
}) => ChildDashboard(
  studentId: 'elif',
  linkStatus: 'Approved',
  study: const StudySummary(
    weeklyStudyMinutes: 0,
    streakDays: 0,
    hasData: false,
  ),
  lessons: const LessonSummary(completedLessonCount: 0, plannedLessonCount: 0),
  assignments: const AssignmentSummary(
    totalCount: 0,
    openCount: 0,
    completedCount: 0,
  ),
  payments: const PaymentSummary(
    currency: 'TRY',
    expectedTotal: 0,
    collectedTotal: 0,
    outstandingTotal: 0,
  ),
  paymentSummaries:
      summaries ??
      const <PaymentSummary>[
        PaymentSummary(
          currency: 'TRY',
          expectedTotal: 775000,
          collectedTotal: 450000,
          outstandingTotal: 325000,
        ),
        PaymentSummary(
          currency: 'USD',
          expectedTotal: 4000,
          collectedTotal: 0,
          outstandingTotal: 4000,
        ),
      ],
  paymentLines:
      lines ??
      <ParentPaymentLine>[
        _line('e1', 'Matematik dersi', 7, 75000, 0, 'Pending'),
        _line(
          'e2',
          'Matematik dersi',
          0,
          75000,
          0,
          'Pending',
          declaration: 'Declared',
          declaredOn: DateTime(2026, 12, 1, 10),
        ),
        _line(
          'e3',
          'Fizik · Kasım paketi',
          -2,
          200000,
          100000,
          'PartiallyPaid',
        ),
        _line('e4', 'Kimya dersi', -7, 75000, 0, 'Overdue'),
        _line('e5', 'Matematik dersi', -14, 75000, 75000, 'Paid'),
        _line('e8', 'Matematik dersi', -28, 75000, 0, 'Cancelled'),
        _line('e7', 'Fizik · Ekim paketi', -43, 200000, 200000, 'Paid'),
        _line(
          'u1',
          'İngilizce konuşma',
          3,
          4000,
          0,
          'Pending',
          currency: 'USD',
        ),
      ],
);

late FakeParentRepository _parents;
late _Payments _payments;

Future<ParentCubit> _pump(
  WidgetTester tester,
  ChildDashboard dashboard, {
  Size size = const Size(390, 900),
  double textScale = 1,
}) async {
  _parents = FakeParentRepository(
    children: <ChildLink>[
      ChildLink(
        id: 'link-elif',
        parentUserId: 'veli-1',
        studentId: 'elif',
        status: 'Approved',
        isPrimaryContact: false,
        requestedOnUtc: DateTime.utc(2026, 9, 1),
        childDisplayName: 'Elif Yılmaz',
      ),
    ],
  );
  _payments = _Payments();
  await injector.reset();
  injector.registerSingleton<PaymentRepository>(_payments);
  addTearDown(injector.reset);
  final cubit = ParentCubit(_parents);
  await cubit.load('veli-1');
  addTearDown(cubit.close);
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    BlocProvider<ParentCubit>.value(
      value: cubit,
      child: MaterialApp(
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
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              ParentPaymentsView(
                dashboard: dashboard,
                childName: 'Elif Yılmaz',
                now: _now,
              ),
            ],
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return cubit;
}

Future<void> _open(WidgetTester tester, String semanticsPrefix) async {
  final row = find.byWidgetPredicate(
    (w) =>
        w is Semantics &&
        (w.properties.label ?? '').startsWith(semanticsPrefix) &&
        w.properties.button == true,
  );
  await tester.ensureVisible(row.first);
  await tester.pumpAndSettle();
  await tester.tap(row.first);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Ödenecek kartı sunucu özetini, haplar satırları gösterir', (
    tester,
  ) async {
    await _pump(tester, _dashboard());

    expect(find.text('Ödenecek'), findsOneWidget);
    expect(find.text('3.250 ₺'), findsOneWidget);
    expect(find.text('2 gecikmiş ödeme'), findsOneWidget);
    expect(find.text('750 ₺ öğretmen onayında'), findsOneWidget);
    expect(find.text('Ödenen 4.500 ₺ / toplam 7.750 ₺'), findsOneWidget);
    expect(find.text('Ayrıca ödenecek'), findsOneWidget);
    expect(find.text('40 USD'), findsWidgets);
    for (final month in ['Aralık 2026', 'Kasım 2026', 'Ekim 2026']) {
      expect(find.text(month), findsOneWidget);
    }
    expect(find.text('Gecikti'), findsNWidgets(2));
    expect(find.text('Onayda'), findsOneWidget);
    expect(find.text('dün bildirildi'), findsOneWidget);
    expect(find.text('7 gün var'), findsOneWidget);
    expect(find.text('1.000 ₺ ödendi · 2 gün geçti'), findsOneWidget);
    expect(find.text('Ödendi'), findsNWidgets(2));
    expect(find.text('İptal'), findsOneWidget);
    expect(
      find.text('Son 20 kayıt gösteriliyor; toplamlar tüm kayıtları kapsar.'),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'detaydan kalan tutar notla bildirilir, panel sessizce yenilenir',
    (tester) async {
      await _pump(tester, _dashboard());
      final before = _parents.dashboardRequests.length;

      await _open(tester, 'Matematik dersi, son gün 9 Aralık');
      expect(find.text('Son gün 9 Aralık Çarşamba'), findsOneWidget);
      expect(find.text('Ödeme bekleniyor'), findsOneWidget);
      expect(
        find.text('Uygulama para çekmez; bu yalnızca bir bildirimdir.'),
        findsOneWidget,
      );
      await tester.enterText(find.byType(TextField), '  havale ile  ');
      await tester.tap(find.text('Ödedim, öğretmene bildir'));
      await tester.pumpAndSettle();

      expect(_payments.declared, [('e1', 75000, 'havale ile')]);
      expect(
        find.text('Öğretmene bildirildi. Onaylayınca ödendi sayılır.'),
        findsOneWidget,
      );
      expect(find.text('Ödedim, öğretmene bildir'), findsNothing);
      expect(_parents.dashboardRequests.length, before + 1);
    },
  );

  testWidgets('satır ekran okuyucuya dokunulabilir düğme olarak görünür', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, _dashboard());
    final row = find.bySemanticsLabel(
      RegExp(r'^Kimya dersi, son gün 25 Kasım'),
    );
    expect(row, findsOneWidget);
    expect(
      tester.getSemantics(row),
      matchesSemantics(
        isButton: true,
        hasTapAction: true,
        label:
            'Kimya dersi, son gün 25 Kasım Çarşamba, Gecikti, 7 gün geçti, 750 ₺',
      ),
    );
    handle.dispose();
  });

  testWidgets('çakışmada sayfa açık kalır, hata görünür ve panel yenilenir', (
    tester,
  ) async {
    await _pump(tester, _dashboard());
    _payments.failure = const ApiException(
      message: 'Bu ödeme için bekleyen bir beyan var.',
      statusCode: 409,
    );
    final before = _parents.dashboardRequests.length;

    await _open(tester, 'Kimya dersi');
    expect(find.text('7 gün gecikti'), findsOneWidget);
    await tester.tap(find.text('Ödedim, öğretmene bildir'));
    await tester.pumpAndSettle();

    expect(find.text('Bu ödeme için bekleyen bir beyan var.'), findsOneWidget);
    expect(find.text('Ödedim, öğretmene bildir'), findsNothing);
    expect(_parents.dashboardRequests.length, before + 1);
    expect(_payments.declared, isEmpty);
  });

  testWidgets('onay bekleyen ödemede yeniden bildirme yok', (tester) async {
    await _pump(tester, _dashboard());

    await _open(tester, 'Matematik dersi, son gün 2 Aralık');
    expect(find.text('Öğretmen onayı bekleniyor'), findsOneWidget);
    expect(
      find.text(
        'Dün bildirildi. Öğretmen onaylayınca ödendi sayılır ve bildirim gelir.',
      ),
      findsOneWidget,
    );
    expect(find.text('Öğretmene bildirildi'), findsOneWidget);
    expect(find.text('Ödedim, öğretmene bildir'), findsNothing);
  });

  testWidgets('reddedilen bildirim yeniden bildirilebilir', (tester) async {
    await _pump(
      tester,
      _dashboard(
        lines: <ParentPaymentLine>[
          _line(
            'a1',
            'Kimya dersi',
            -3,
            80000,
            0,
            'Overdue',
            declaration: 'Rejected',
          ),
        ],
        summaries: const <PaymentSummary>[
          PaymentSummary(
            currency: 'TRY',
            expectedTotal: 80000,
            collectedTotal: 0,
            outstandingTotal: 80000,
          ),
        ],
      ),
    );
    expect(find.text('Onaylanmadı'), findsOneWidget);
    expect(find.text('yeniden bildirebilirsin'), findsOneWidget);

    await _open(tester, 'Kimya dersi');
    expect(find.text('Öğretmen bildirimi onaylamadı'), findsOneWidget);
    await tester.tap(find.text('Yeniden bildir'));
    await tester.pumpAndSettle();
    expect(_payments.declared.single.$1, 'a1');
  });

  testWidgets('kayıt yoksa çocuğun adıyla boş durum', (tester) async {
    await _pump(tester, _dashboard(lines: const [], summaries: const []));
    expect(find.text('Elif Yılmaz için henüz ödeme kaydı yok'), findsOneWidget);
    expect(find.text('Ödenecek'), findsNothing);
  });

  testWidgets('hepsi ödendiyse kart "Hepsi ödendi" der; 20 satırda not çıkar', (
    tester,
  ) async {
    await _pump(
      tester,
      _dashboard(
        lines: <ParentPaymentLine>[
          for (var i = 0; i < 20; i++)
            _line('p$i', 'İngilizce dersi', -i * 7, 60000, 60000, 'Paid'),
        ],
        summaries: const <PaymentSummary>[
          PaymentSummary(
            currency: 'TRY',
            expectedTotal: 1500000,
            collectedTotal: 1500000,
            outstandingTotal: 0,
          ),
        ],
      ),
    );
    expect(find.text('Hepsi ödendi'), findsOneWidget);
    expect(find.text('Toplam 15.000 ₺ ödendi'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Son 20 kayıt gösteriliyor; toplamlar tüm kayıtları kapsar.'),
      300,
    );
    expect(
      find.text('Son 20 kayıt gösteriliyor; toplamlar tüm kayıtları kapsar.'),
      findsOneWidget,
    );
  });

  testWidgets('320 px ve 1.5 yazı ölçeğinde liste ve detay taşmaz', (
    tester,
  ) async {
    await _pump(
      tester,
      _dashboard(),
      size: const Size(320, 640),
      textScale: 1.5,
    );
    expect(tester.takeException(), isNull);
    await _open(tester, 'Fizik · Kasım paketi');
    expect(find.text('Tutar'), findsOneWidget);
    expect(find.text('Ödenen'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
