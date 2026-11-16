import 'dart:async';

import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/core/routing/app_router.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/more/domain/account_contracts.dart';
import 'package:egitim_ussu_mobile/features/more/presentation/cubit/account_cubit.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/screen_audit_fixture.dart';

class AccountFake implements AccountRepository {
  int requests = 0, cancels = 0;
  bool fail = false;
  Completer<AccountDeletion>? gate;
  AccountDeletion deletion = const AccountDeletion();
  @override
  Future<AccountInfo> getAccount() async => AccountInfo(
    userId: 'u',
    fullName: 'Gerçek Hesap',
    email: 'real@test.com',
    roles: ['Student'],
    status: 'Active',
    emailConfirmed: true,
    createdOnUtc: DateTime.utc(2026, 7, 1),
  );
  @override
  Future<AccountDeletion> getDeletion() async => deletion;
  @override
  Future<AccountDeletion> requestDeletion() async {
    requests++;
    if (fail) throw const ApiException(message: 'offline');
    deletion = gate != null
        ? await gate!.future
        : AccountDeletion(
            pending: true,
            requestedOnUtc: DateTime.utc(2026, 11, 17),
            scheduledForUtc: DateTime.utc(2026, 12, 17),
          );
    return deletion;
  }

  @override
  Future<void> cancelDeletion() async {
    cancels++;
    if (fail) throw const ApiException(message: 'offline');
    deletion = const AccountDeletion();
  }
}

void main() {
  for (final role in ['Teacher', 'Student', 'Parent']) {
    testWidgets(
      'production account route shows persisted data and deletion for $role',
      (tester) async {
        final authRepo = registerAuditRepositories(role);
        addTearDown(injector.reset);
        final repo = AccountFake();
        await injector.unregister<AccountRepository>();
        injector.registerSingleton<AccountRepository>(repo);
        final auth = AuthCubit(authRepo);
        await auth.restoreSession();
        addTearDown(auth.close);
        final app = AppRouter(
          authCubit: auth,
          initialLocation: '/account-info',
          enablePreviewRoutes: false,
        );
        addTearDown(app.dispose);
        await tester.pumpWidget(
          BlocProvider.value(
            value: auth,
            child: MaterialApp.router(
              routerConfig: app.router,
              locale: const Locale('tr'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('real@test.com'), findsOneWidget);
        expect(find.textContaining('18 gün'), findsNothing);
        expect(find.textContaining('14:20'), findsNothing);
        final button = find.widgetWithText(FilledButton, 'Hesabımı sil');
        await tester.scrollUntilVisible(button, 300);
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(repo.requests, 0);
        await tester.tap(find.widgetWithText(FilledButton, 'Devam et'));
        await tester.pumpAndSettle();
        expect(repo.requests, 1);
        expect(find.text('Hesap silme talebiniz bekliyor'), findsOneWidget);
        final cancel = find.widgetWithText(
          OutlinedButton,
          'Silme talebini iptal et',
        );
        await tester.scrollUntilVisible(cancel, 200);
        await tester.ensureVisible(cancel);
        await tester.pumpAndSettle();
        await tester.tap(cancel);
        await tester.pumpAndSettle();
        expect(repo.cancels, 1);
        expect(tester.takeException(), isNull);
      },
    );
  }

  test(
    'real account and persisted deletion load without static fallback',
    () async {
      final repo = AccountFake();
      final c = AccountCubit(repo);
      await c.load();
      expect(c.state.account?.email, 'real@test.com');
      expect(c.state.account?.createdOnUtc, DateTime.utc(2026, 7, 1));
      expect(await c.requestDeletion(), true);
      final reopened = AccountCubit(repo);
      await reopened.load();
      expect(
        reopened.state.deletion?.scheduledForUtc,
        DateTime.utc(2026, 12, 17),
      );
      expect(await reopened.cancelDeletion(), true);
      expect(reopened.state.deletion?.pending, false);
      await c.close();
      await reopened.close();
    },
  );
  test(
    'deletion double tap single flight and failure is not success',
    () async {
      final repo = AccountFake()..gate = Completer<AccountDeletion>();
      final c = AccountCubit(repo);
      await c.load();
      final first = c.requestDeletion();
      await c.requestDeletion();
      expect(repo.requests, 1);
      repo.gate!.complete(const AccountDeletion(pending: true));
      expect(await first, true);
      repo.fail = true;
      expect(await c.cancelDeletion(), false);
      expect(c.state.error, 'offline');
      expect(c.state.deletion?.pending, true);
      await c.close();
    },
  );
  test('closed account ignores late writes', () async {
    final repo = AccountFake()..gate = Completer<AccountDeletion>();
    final c = AccountCubit(repo);
    await c.load();
    final first = c.requestDeletion();
    expect(repo.requests, 1);
    await c.close();
    repo.gate!.complete(const AccountDeletion(pending: true));
    expect(await first, false);
  });
}
