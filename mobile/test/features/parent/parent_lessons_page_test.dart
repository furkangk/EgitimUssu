import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/routing/app_router.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/messaging/domain/messaging_contracts.dart';
import 'package:egitim_ussu_mobile/features/notifications/domain/notification_contracts.dart';
import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/widgets/child_avatar_selector.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_messaging_repository.dart';
import '../../helpers/fake_notification_repository.dart';
import '../../helpers/fake_parent_repository.dart';

ChildLink _child(String id, String name) => ChildLink(
  id: 'link-$id',
  parentUserId: 'test-user',
  studentId: id,
  status: 'Approved',
  isPrimaryContact: true,
  requestedOnUtc: DateTime.utc(2026),
  childDisplayName: name,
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
  late FakeParentRepository repo;

  setUp(() {
    repo = FakeParentRepository(
      children: [_child('elif', 'Elif Yılmaz'), _child('can', 'Can Yılmaz')],
    );
    injector.registerSingleton<ParentRepository>(repo);
    injector.registerSingleton<MessagingRepository>(FakeMessagingRepository());
    injector.registerSingleton<NotificationRepository>(
      FakeNotificationRepository(),
    );
  });
  tearDown(injector.reset);

  testWidgets('iki çocukta seçici görünür ve ?child= çocuğu seçili açar', (
    tester,
  ) async {
    await _pump(tester, '/parent/lessons?child=can');

    expect(find.byType(ChildAvatarSelector), findsOneWidget);
    expect(find.text('Elif'), findsOneWidget);
    expect(find.text('Can'), findsOneWidget);
    expect(repo.dashboardRequests.last, 'can');
    expect(find.text('Planlanmış ders yok'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('seçicide başka çocuğa geçince onun panosu yüklenir', (
    tester,
  ) async {
    await _pump(tester, '/parent/lessons');
    expect(repo.dashboardRequests.last, 'elif');

    await tester.tap(find.text('Can'));
    await tester.pumpAndSettle();

    expect(repo.dashboardRequests.last, 'can');
    expect(tester.takeException(), isNull);
  });
}
