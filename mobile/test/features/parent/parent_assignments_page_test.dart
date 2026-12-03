import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/routing/app_router.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/messaging/domain/messaging_contracts.dart';
import 'package:egitim_ussu_mobile/features/notifications/domain/notification_contracts.dart';
import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/pages/parent_assignments_page.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/widgets/child_avatar_selector.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_messaging_repository.dart';
import '../../helpers/fake_notification_repository.dart';
import '../../helpers/fake_parent_repository.dart';
import 'parent_assignments_fixtures.dart';

ChildLink _child(String id, String name) => ChildLink(
  id: 'link-$id',
  parentUserId: 'test-user',
  studentId: id,
  status: 'Approved',
  isPrimaryContact: true,
  requestedOnUtc: DateTime.utc(2026),
  childDisplayName: name,
);

const _names = <String, String>{
  'elif': 'Elif Yılmaz',
  'can': 'Can Yılmaz',
  'zeynep': 'Zeynep Yılmaz',
  'ali': 'Ali Yılmaz',
  'defne': 'Defne Yılmaz',
  'mert': 'Mert Yılmaz',
};

void _register(FakeParentRepository repo) {
  injector.registerSingleton<ParentRepository>(repo);
  injector.registerSingleton<MessagingRepository>(FakeMessagingRepository());
  injector.registerSingleton<NotificationRepository>(
    FakeNotificationRepository(),
  );
}

FakeParentRepository _repo(int count, {Object? failure}) =>
    FakeParentRepository(
      children: [
        for (final e in _names.entries.take(count)) _child(e.key, e.value),
      ],
      failure: failure,
      assignmentItems: elifAssignments(DateTime.now()),
    );

Future<AppRouter> _pump(WidgetTester tester, String location) async {
  final auth = AuthCubit(
    FakeAuthRepository(
      session: FakeAuthRepository.defaultSession(roles: ['Parent']),
    ),
  );
  await auth.restoreSession();
  final app = AppRouter(
    authCubit: auth,
    initialLocation: location,
    enablePreviewRoutes: false,
  );
  addTearDown(() async {
    app.router.dispose();
    app.dispose();
    await auth.close();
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
  return app;
}

void main() {
  tearDown(injector.reset);

  testWidgets('rota yeni sayfayı açar; tek çocukta seçici yok', (tester) async {
    _register(_repo(1));
    await _pump(tester, '/parent/assignments');

    expect(find.byType(ParentAssignmentsPage), findsOneWidget);
    expect(find.byType(ChildAvatarSelector), findsNothing);
    expect(find.text("Elif'in 9 ödevi"), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('iki çocukta seçici görünür ve ?child= çocuğu seçili açar', (
    tester,
  ) async {
    final repo = _repo(2);
    _register(repo);
    await _pump(tester, '/parent/assignments?child=can');

    expect(find.byType(ChildAvatarSelector), findsOneWidget);
    expect(repo.dashboardRequests.last, 'can');
    expect(find.text("Can'ın 9 ödevi"), findsOneWidget);
  });

  testWidgets('altı çocukta seçici taşmadan çizilir', (tester) async {
    _register(_repo(6));
    await _pump(tester, '/parent/assignments');

    expect(find.byType(ChildAvatarSelector), findsOneWidget);
    expect(find.text("Elif'in 9 ödevi"), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('çocuk değişince açık satır kapanır, yeni pano yüklenir', (
    tester,
  ) async {
    final repo = _repo(2);
    _register(repo);
    await _pump(tester, '/parent/assignments');
    const title = 'Türev alıştırmaları – 20 soru';
    const desc =
        'Kitaptaki 4. bölüm sonu sorularını çöz, çözümlerini fotoğraflayıp yükle.';
    await tester.ensureVisible(find.text(title));
    await tester.tap(find.text(title));
    await tester.pumpAndSettle();
    expect(find.text(desc), findsOneWidget);

    // Seçici listenin başında; aşağı kaydırınca tembel liste onu atar.
    await tester.scrollUntilVisible(
      find.text('Can'),
      -300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Can'));
    await tester.pumpAndSettle();

    expect(repo.dashboardRequests.last, 'can');
    expect(find.text("Can'ın 9 ödevi"), findsOneWidget);
    expect(find.text(desc), findsNothing);
  });

  testWidgets('yükleme hatasında tekrar dene', (tester) async {
    _register(_repo(1, failure: Exception('ağ')));
    await _pump(tester, '/parent/assignments');
    expect(find.text('Tekrar dene'), findsOneWidget);
  });

  testWidgets('tekrar dene ?child= ile gelen çocuğu korur', (tester) async {
    final repo = _repo(2, failure: Exception('ağ'));
    _register(repo);
    await _pump(tester, '/parent/assignments?child=can');
    expect(find.text('Tekrar dene'), findsOneWidget);

    repo.failure = null;
    await tester.tap(find.text('Tekrar dene'));
    await tester.pumpAndSettle();

    expect(repo.dashboardRequests, <String>['can']);
  });

  testWidgets('onaylı çocuk yoksa bağlama çağrısı', (tester) async {
    _register(_repo(0));
    await _pump(tester, '/parent/assignments');
    expect(find.text('Henüz onaylı çocuk yok'), findsOneWidget);
    expect(find.text('Çocuk bağla'), findsOneWidget);
  });
}
