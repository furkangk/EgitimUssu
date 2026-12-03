import 'dart:async';

import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/core/routing/route_access.dart';
import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/cubit/parent_claim_cubit.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/pages/parent_add_child_page.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/fake_parent_repository.dart';

/// Veli Çocuklarım ÇK1: tam sayfa "Çocuk ekle" (`/parent/children/add`).
class _ClaimRepo extends FakeParentRepository {
  _ClaimRepo() : super(children: <ChildLink>[]);

  final List<String> codes = <String>[];
  ApiException? error;
  Completer<void>? wait;

  @override
  Future<ChildLink> claimInvite(String inviteCode) async {
    codes.add(inviteCode);
    if (wait != null) await wait!.future;
    if (error != null) throw error!;
    return ChildLink(
      id: 'link-new',
      parentUserId: 'veli-1',
      studentId: 'child-new',
      status: 'Approved',
      isPrimaryContact: true,
      requestedOnUtc: DateTime.utc(2026, 12, 2),
    );
  }
}

Future<List<Object?>> _pumpHost(WidgetTester tester, _ClaimRepo repo) async {
  injector.registerSingleton<ParentRepository>(repo);
  final results = <Object?>[];
  final router = GoRouter(
    routes: <RouteBase>[
      GoRoute(
        path: '/',
        builder: (context, state) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () async =>
                  results.add(await context.push<bool>('/parent/children/add')),
              child: const Text('open-add'),
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/parent/children/add',
        builder: (context, state) => const ParentAddChildPage(),
      ),
    ],
  );
  await tester.pumpWidget(
    MaterialApp.router(
      locale: const Locale('tr'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
    ),
  );
  await tester.tap(find.text('open-add'));
  await tester.pumpAndSettle();
  return results;
}

void main() {
  tearDown(injector.reset);

  group('ParentClaimCubit', () {
    test('normalizes the code and returns true on success', () async {
      final repo = _ClaimRepo();
      final cubit = ParentClaimCubit(repo);
      expect(await cubit.claim(' abcd2345 '), isTrue);
      expect(repo.codes, <String>['ABCD2345']);
      expect(cubit.state.saving, isFalse);
      expect(cubit.state.error, isNull);
      await cubit.close();
    });

    test('a second call while saving is ignored', () async {
      final repo = _ClaimRepo()..wait = Completer<void>();
      final cubit = ParentClaimCubit(repo);
      final first = cubit.claim('ABCD2345');
      expect(await cubit.claim('ABCD2345'), isFalse);
      repo.wait!.complete();
      expect(await first, isTrue);
      expect(repo.codes, hasLength(1));
      await cubit.close();
    });

    test('ApiException keeps the message in state', () async {
      final repo = _ClaimRepo()
        ..error = const ApiException(message: 'kod-410', statusCode: 410);
      final cubit = ParentClaimCubit(repo);
      expect(await cubit.claim('ABCD2345'), isFalse);
      expect(cubit.state.error, 'kod-410');
      expect(cubit.state.saving, isFalse);
      await cubit.close();
    });
  });

  testWidgets('add page shows title, help, hint and button', (tester) async {
    await _pumpHost(tester, _ClaimRepo());
    expect(find.text('Çocuk ekle'), findsOneWidget);
    expect(
      find.text(
        'Çocuğunun ya da öğretmeninin paylaştığı 8 karakterlik davet kodunu '
        'yaz. Kod doğruysa bağlantı hemen kurulur.',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        'Çocuğun kodu kendi uygulamasındaki Velilerim bölümünden '
        'oluşturabilir.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('invite-code')), findsOneWidget);
    expect(find.text('Kodla bağlan'), findsOneWidget);
    expect(find.byType(AppBar), findsNothing);
  });

  testWidgets('success pops with true and shows the snackbar', (tester) async {
    final repo = _ClaimRepo();
    final results = await _pumpHost(tester, repo);
    await tester.enterText(find.byKey(const Key('invite-code')), 'abcd2345');
    await tester.tap(find.text('Kodla bağlan'));
    await tester.pumpAndSettle();
    expect(repo.codes, <String>['ABCD2345']);
    expect(results, <Object?>[true]);
    expect(find.byType(ParentAddChildPage), findsNothing);
    expect(find.text('Çocuğunla bağlantın kuruldu.'), findsOneWidget);
  });

  testWidgets('failure keeps the page open and shows the error', (
    tester,
  ) async {
    final repo = _ClaimRepo()
      ..error = const ApiException(message: 'kod-410', statusCode: 410);
    final results = await _pumpHost(tester, repo);
    await tester.enterText(find.byKey(const Key('invite-code')), 'ABCD2345');
    await tester.tap(find.text('Kodla bağlan'));
    await tester.pumpAndSettle();
    expect(find.byType(ParentAddChildPage), findsOneWidget);
    expect(find.text('kod-410'), findsOneWidget);
    expect(results, isEmpty);
  });

  testWidgets('short code is rejected by the field without a request', (
    tester,
  ) async {
    final repo = _ClaimRepo();
    await _pumpHost(tester, repo);
    await tester.enterText(find.byKey(const Key('invite-code')), 'ABC');
    await tester.tap(find.text('Kodla bağlan'));
    await tester.pumpAndSettle();
    expect(find.text('8 karakterli davet kodunu gir.'), findsOneWidget);
    expect(repo.codes, isEmpty);
  });

  test('route is parent-only', () {
    expect(
      RouteAccess.canAccess('/parent/children/add', AppRole.parent),
      isTrue,
    );
    expect(
      RouteAccess.canAccess('/parent/children/add', AppRole.student),
      isFalse,
    );
  });
}
