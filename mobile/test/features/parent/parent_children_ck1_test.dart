import 'dart:async';

import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/pages/parent_children_page.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_parent_repository.dart';

/// Veli Çocuklarım ÇK1 (`/parent/children`).
class _Repo extends FakeParentRepository {
  _Repo(List<ChildLink> children) : super(children: children);
  int listCalls = 0;
  Completer<void>? hold;

  @override
  Future<List<ChildLink>> listChildren(String parentUserId) async {
    listCalls++;
    if (hold != null) await hold!.future;
    return children;
  }
}

ChildLink _link(
  String id,
  String name,
  String status, {
  ChildProgressSummary? progress,
}) => ChildLink(
  id: 'link-$id',
  parentUserId: 'veli-1',
  studentId: 'student-$id',
  childDisplayName: name,
  relationship: 'Anne',
  status: status,
  isPrimaryContact: false,
  requestedOnUtc: DateTime.utc(2026, 11, 20, 12),
  progress: progress,
);

final _elif = _link(
  'elif',
  'Elif Yılmaz',
  'Approved',
  progress: ChildProgressSummary(
    completedLessonCount: 12,
    openAssignmentCount: 2,
    weeklyStudyMinutes: 245,
    lastLessonCompletedAtUtc: DateTime.utc(2026, 11, 28, 12),
    isStudyShared: true,
  ),
);
final _can = _link(
  'can',
  'Can Yılmaz',
  'Approved',
  progress: const ChildProgressSummary(
    completedLessonCount: 3,
    openAssignmentCount: 0,
    weeklyStudyMinutes: 0,
  ),
);
final _deniz = _link('deniz', 'Deniz Yılmaz', 'Pending');
final _zeynep = _link('zeynep', 'Zeynep Yılmaz', 'Revoked');

class _Host {
  _Host(this.router, this.repo);
  final GoRouter router;
  final _Repo repo;
  final List<Object?> detailExtras = <Object?>[];
  String get path => router.state.uri.path;
}

Future<_Host> _pump(
  WidgetTester tester,
  List<ChildLink> children, {
  double textScale = 1,
}) async {
  final repo = _Repo(children);
  injector.registerSingleton<ParentRepository>(repo);
  final auth = AuthCubit(
    FakeAuthRepository(
      session: FakeAuthRepository.defaultSession(roles: ['Parent']),
    ),
  );
  await auth.restoreSession();
  addTearDown(auth.close);
  late final _Host host;
  final router = GoRouter(
    initialLocation: '/parent/children',
    routes: <RouteBase>[
      GoRoute(
        path: '/parent/children',
        builder: (context, state) => const ParentChildrenPage(),
      ),
      GoRoute(
        path: '/parent/children/add',
        builder: (context, state) => Scaffold(
          body: TextButton(
            onPressed: () => context.pop(true),
            child: const Text('fake-add-done'),
          ),
        ),
      ),
      GoRoute(
        path: '/parent/child-detail',
        builder: (context, state) {
          host.detailExtras.add(state.extra);
          return const Scaffold(body: Text('fake-detail'));
        },
      ),
    ],
  );
  host = _Host(router, repo);
  await tester.pumpWidget(
    BlocProvider.value(
      value: auth,
      child: MaterialApp.router(
        locale: const Locale('tr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return host;
}

void main() {
  tearDown(injector.reset);

  testWidgets('approved card shows name, last 7 days and counts', (
    tester,
  ) async {
    await _pump(tester, <ChildLink>[_elif]);
    expect(find.text('Elif Yılmaz'), findsOneWidget);
    expect(find.textContaining('Son ders'), findsOneWidget);
    expect(find.text('4 sa 5 dk'), findsOneWidget);
    expect(find.text('Son 7 gün'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('Açık ödev'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('Biten ders'), findsOneWidget);
    expect(find.text('Onaylı'), findsNothing);
    expect(find.text('Anne'), findsNothing);
  });

  testWidgets('not shared study shows Paylaşmıyor', (tester) async {
    await _pump(tester, <ChildLink>[_can]);
    expect(find.text('Paylaşmıyor'), findsOneWidget);
    expect(find.text('Çalışma bilgisi'), findsOneWidget);
    expect(find.text('Son 7 gün'), findsNothing);
    expect(find.text('Henüz ders yok'), findsOneWidget);
  });

  testWidgets('pending card explains approval and is not tappable', (
    tester,
  ) async {
    final host = await _pump(tester, <ChildLink>[_elif, _deniz]);
    expect(find.text('Onay bekliyor'), findsOneWidget);
    expect(
      find.text(
        'Deniz Yılmaz onaylayınca çalışmasını, derslerini ve ödevlerini '
        'burada görürsün.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('tarihinde istendi'), findsOneWidget);
    await tester.tap(find.text('Deniz Yılmaz'));
    await tester.pumpAndSettle();
    expect(host.path, '/parent/children');
  });

  testWidgets('tapping an approved card opens child detail', (tester) async {
    final host = await _pump(tester, <ChildLink>[_elif]);
    await tester.tap(find.text('Elif Yılmaz'));
    await tester.pumpAndSettle();
    expect(host.path, '/parent/child-detail');
    expect(host.detailExtras.last, 'student-elif');
  });

  testWidgets('add row opens the add page and reloads on success', (
    tester,
  ) async {
    final host = await _pump(tester, <ChildLink>[_elif]);
    expect(find.byKey(const Key('invite-code')), findsNothing);
    final before = host.repo.listCalls;
    await tester.tap(find.text('Çocuk ekle'));
    await tester.pumpAndSettle();
    expect(host.path, '/parent/children/add');
    await tester.tap(find.text('fake-add-done'));
    await tester.pumpAndSettle();
    expect(host.path, '/parent/children');
    expect(host.repo.listCalls, greaterThan(before));
  });

  testWidgets('history is collapsed until its row is tapped', (tester) async {
    await _pump(tester, <ChildLink>[_elif, _zeynep]);
    expect(find.text('Zeynep Yılmaz'), findsNothing);
    expect(find.text('Geçmiş bağlantılar'), findsOneWidget);
    await tester.tap(find.text('Geçmiş bağlantılar'));
    await tester.pumpAndSettle();
    expect(find.text('Zeynep Yılmaz'), findsOneWidget);
    expect(find.text('Erişim kaldırıldı'), findsOneWidget);
  });

  testWidgets('only history links shows the inline empty form', (tester) async {
    await _pump(tester, <ChildLink>[_zeynep]);
    expect(find.text('Çocuğunu ekle'), findsOneWidget);
    expect(find.byKey(const Key('invite-code')), findsOneWidget);
    expect(find.text('Kodla bağlan'), findsOneWidget);
    expect(find.text('Çocuk ekle'), findsNothing);
    expect(find.text('Geçmiş bağlantılar'), findsOneWidget);
  });

  testWidgets('narrow screen with large text does not overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final longName = _link(
      'long',
      'Ayşegül Nur Karadeniz Büyükçekmeceli Yılmazoğlu',
      'Approved',
      progress: const ChildProgressSummary(
        completedLessonCount: 128,
        openAssignmentCount: 14,
        weeklyStudyMinutes: 1385,
        isStudyShared: true,
      ),
    );
    final pendingLong = _link(
      'plong',
      'Mehmet Ali Karadeniz Büyükçekmeceli Yılmazoğlu',
      'Pending',
    );
    await _pump(tester, <ChildLink>[
      longName,
      _can,
      pendingLong,
      _zeynep,
    ], textScale: 1.5);
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(
      find.text('Geçmiş bağlantılar'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Geçmiş bağlantılar'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('history header stays on one line on a 420 dp phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _pump(tester, <ChildLink>[_elif, _zeynep]);
    final header = tester.getSize(find.text('Geçmiş bağlantılar'));
    expect(header.height, lessThan(25));
  });

  testWidgets('returning from add keeps cards visible and history open', (
    tester,
  ) async {
    final host = await _pump(tester, <ChildLink>[_elif, _zeynep]);
    await tester.tap(find.text('Geçmiş bağlantılar'));
    await tester.pumpAndSettle();
    expect(find.text('Zeynep Yılmaz'), findsOneWidget);

    host.repo.hold = Completer<void>();
    await tester.tap(find.text('Çocuk ekle'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('fake-add-done'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // Yenileme sürerken eski kartlar ve açık geçmiş yerinde kalır.
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.text('Elif Yılmaz'), findsOneWidget);
    expect(find.text('Zeynep Yılmaz'), findsOneWidget);

    host.repo.hold!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Elif Yılmaz'), findsOneWidget);
    expect(find.text('Zeynep Yılmaz'), findsOneWidget);
  });
}
