import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/routing/app_router.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/messaging/domain/messaging_contracts.dart';
import 'package:egitim_ussu_mobile/features/notifications/domain/notification_contracts.dart';
import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/cubit/parent_cubit.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/widgets/child_avatar_selector.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/widgets/parent_home_overview.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_messaging_repository.dart';
import '../../helpers/fake_notification_repository.dart';
import '../../helpers/fake_parent_repository.dart';

final _now = DateTime(2026, 11, 26, 9, 30);

ParentPaymentLine _line(
  String id,
  String description, {
  required DateTime due,
  String status = 'Pending',
}) => ParentPaymentLine(
  id: id,
  description: description,
  currency: 'TRY',
  expectedAmount: 75000,
  collectedAmount: 0,
  status: status,
  dueDate: due,
);

ChildDashboard _full() => ChildDashboard(
  studentId: 'elif',
  childDisplayName: 'Elif Yılmaz',
  linkStatus: 'Approved',
  study: const StudySummary(
    weeklyStudyMinutes: 245,
    streakDays: 6,
    hasData: true,
    isShared: true,
    subjectBreakdown: <ChildSubjectMinutes>[
      ChildSubjectMinutes(subject: 'Matematik', minutes: 95),
      ChildSubjectMinutes(subject: 'Fizik', minutes: 70),
    ],
  ),
  lessons: const LessonSummary(completedLessonCount: 12, plannedLessonCount: 3),
  assignments: const AssignmentSummary(
    totalCount: 9,
    openCount: 2,
    completedCount: 7,
  ),
  payments: const PaymentSummary(
    currency: 'TRY',
    expectedTotal: 0,
    collectedTotal: 0,
    outstandingTotal: 0,
  ),
  tests: ChildTests(
    isShared: true,
    items: <ChildTestItem>[
      ChildTestItem(
        title: 'TYT Genel',
        net: 78.5,
        takenOnUtc: DateTime.utc(2026, 11, 22),
      ),
      ChildTestItem(
        title: 'TYT Genel',
        net: 74,
        takenOnUtc: DateTime.utc(2026, 11, 8),
      ),
    ],
  ),
  upcomingLessons: <ChildUpcomingLesson>[
    ChildUpcomingLesson(
      id: 'l1',
      subject: 'Matematik',
      startAtUtc: DateTime(2026, 11, 26, 17).toUtc(),
      endAtUtc: DateTime(2026, 11, 26, 18).toUtc(),
    ),
    ChildUpcomingLesson(
      id: 'l2',
      subject: 'Fizik',
      startAtUtc: DateTime(2026, 11, 28, 11).toUtc(),
      endAtUtc: DateTime(2026, 11, 28, 12).toUtc(),
    ),
  ],
  teacherNotes: <ChildTeacherNote>[
    ChildTeacherNote(
      id: 'n1',
      content: 'Zincir kuralını kavradı.',
      createdOnUtc: DateTime.utc(2026, 11, 24, 12),
    ),
  ],
  paymentSummaries: const <PaymentSummary>[
    PaymentSummary(
      currency: 'TRY',
      expectedTotal: 300000,
      collectedTotal: 150000,
      outstandingTotal: 150000,
    ),
  ],
  paymentLines: <ParentPaymentLine>[
    _line('p2', 'Matematik dersi · 24 Kas', due: DateTime(2026, 12, 1)),
    _line('p1', 'Matematik dersi · 18 Kas', due: DateTime(2026, 11, 25)),
  ],
);

ChildDashboard _empty() => const ChildDashboard(
  studentId: 'can',
  childDisplayName: 'Can Yılmaz',
  linkStatus: 'Approved',
  study: StudySummary(weeklyStudyMinutes: 0, streakDays: 0, hasData: false),
  lessons: LessonSummary(completedLessonCount: 0, plannedLessonCount: 0),
  assignments: AssignmentSummary(
    totalCount: 0,
    openCount: 0,
    completedCount: 0,
  ),
  payments: PaymentSummary(
    currency: 'TRY',
    expectedTotal: 0,
    collectedTotal: 0,
    outstandingTotal: 0,
  ),
);

Future<void> _pumpOverview(
  WidgetTester tester,
  ChildDashboard dashboard,
  String name, {
  VoidCallback? onLessons,
  VoidCallback? onPayments,
}) async {
  await initializeDateFormatting('tr');
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('tr'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: BlocProvider<ParentCubit>(
        create: (_) => ParentCubit(FakeParentRepository(children: const [])),
        child: Scaffold(
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              ParentHomeOverview(
                dashboard: dashboard,
                childName: name,
                colorIndex: 0,
                now: _now,
                onDetail: () {},
                onLessons: onLessons ?? () {},
                onPayments: onPayments ?? () {},
              ),
            ],
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

ChildLink _child(String id, String name) => ChildLink(
  id: 'link-$id',
  parentUserId: 'test-user',
  studentId: id,
  status: 'Approved',
  isPrimaryContact: false,
  requestedOnUtc: DateTime.utc(2026),
  childDisplayName: name,
);

Future<FakeParentRepository> _pumpHome(
  WidgetTester tester,
  List<ChildLink> children,
) async {
  final repo = FakeParentRepository(children: children);
  injector.registerSingleton<ParentRepository>(repo);
  injector.registerSingleton<MessagingRepository>(FakeMessagingRepository());
  injector.registerSingleton<NotificationRepository>(
    FakeNotificationRepository(),
  );
  final auth = AuthCubit(
    FakeAuthRepository(
      session: FakeAuthRepository.defaultSession(roles: ['Parent']),
    ),
  );
  await auth.restoreSession();
  final app = AppRouter(
    authCubit: auth,
    initialLocation: '/parent',
    enablePreviewRoutes: false,
  );
  addTearDown(() async {
    app.router.dispose();
    app.dispose();
    await auth.close();
    await injector.reset();
  });
  await tester.pumpWidget(
    BlocProvider.value(
      value: auth,
      child: MaterialApp.router(
        locale: const Locale('tr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: app.router,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return repo;
}

void main() {
  testWidgets('full child card, lessons, payments and teacher note', (
    tester,
  ) async {
    await _pumpOverview(tester, _full(), 'Elif Yılmaz');

    expect(find.text('Elif Yılmaz'), findsOneWidget);
    expect(find.text('Son 7 günde 4 sa 5 dk çalıştı'), findsOneWidget);
    expect(find.text('6 gün seri'), findsOneWidget);
    expect(find.text('Bugün · Matematik'), findsOneWidget);
    expect(find.text('7 tamamlandı'), findsOneWidget);
    expect(find.text('78,5 net'), findsOneWidget);
    expect(find.text('+4,5 net'), findsOneWidget);
    expect(find.text('Son 7 gün derslere göre'), findsOneWidget);
    expect(find.text('Yaklaşan dersler'), findsOneWidget);
    expect(find.text('Fizik'), findsWidgets);
    // Ödeme: gecikmiş satır önce, Ödedim onunla.
    expect(find.text('1 gecikmiş · 1 bekliyor'), findsOneWidget);
    expect(find.text('Matematik dersi · 18 Kas'), findsOneWidget);
    expect(find.textContaining('1 gün gecikti'), findsOneWidget);
    expect(find.text('Ödedim'), findsOneWidget);
    expect(find.text('Matematik dersi · 24 Kas'), findsNothing);
    expect(find.text('Zincir kuralını kavradı.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('nothing shared, no lessons and no payments', (tester) async {
    await _pumpOverview(tester, _empty(), 'Can Yılmaz');

    expect(find.text('Can çalışma süresini paylaşmıyor'), findsOneWidget);
    expect(find.text('Gizli'), findsOneWidget);
    expect(find.text('Ödev yok'), findsOneWidget);
    expect(find.text('Plan yok'), findsOneWidget);
    expect(
      find.text(
        'Planlanmış ders yok. Öğretmen ders planladığında burada görünür.',
      ),
      findsOneWidget,
    );
    expect(find.text('Ödeme kaydı yok.'), findsOneWidget);
    expect(find.text('Ödedim'), findsNothing);
    expect(find.text('Son 7 gün derslere göre'), findsNothing);
    expect(find.text('Öğretmen notu'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('"Tümü" and "Tüm ödemeler" call their callbacks', (tester) async {
    var lessons = 0, payments = 0;
    await _pumpOverview(
      tester,
      _full(),
      'Elif Yılmaz',
      onLessons: () => lessons++,
      onPayments: () => payments++,
    );
    await tester.tap(find.bySemanticsLabel('Tüm dersler'));
    await tester.ensureVisible(find.text('Tüm ödemeler'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tüm ödemeler'));
    expect((lessons, payments), (1, 1));
  });

  testWidgets('Ödedim opens the shared payment sheet for the urgent line', (
    tester,
  ) async {
    await _pumpOverview(tester, _full(), 'Elif Yılmaz');
    await tester.ensureVisible(find.text('Ödedim'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ödedim'));
    await tester.pumpAndSettle();
    expect(find.text('Ödedim, öğretmene bildir'), findsOneWidget);
    expect(find.text('Matematik dersi · 18 Kas'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('one child: no avatar strip on the home page', (tester) async {
    await _pumpHome(tester, [_child('ada', 'Ada Yılmaz')]);
    expect(find.text('Detaylı gelişim'), findsOneWidget);
    expect(find.byType(ChildAvatarSelector), findsNothing);
    expect(find.text('Ada Yılmaz'), findsOneWidget);
  });

  testWidgets('six children: strip shows and a tap loads that child', (
    tester,
  ) async {
    final names = ['Elif', 'Can', 'Zeynep', 'Ali', 'Defne', 'Mert'];
    final repo = await _pumpHome(tester, [
      for (final n in names) _child(n.toLowerCase(), '$n Yılmaz'),
    ]);
    expect(find.byType(ChildAvatarSelector), findsOneWidget);
    expect(find.text('Elif'), findsOneWidget);
    expect(find.text('Can'), findsOneWidget);
    await tester.tap(find.text('Can'));
    await tester.pumpAndSettle();
    expect(repo.dashboardRequests.last, 'can');
    expect(find.text('Can Yılmaz'), findsOneWidget);
  });
}
