import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:egitim_ussu_mobile/core/config/app_config.dart';
import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_client.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart'
    show ParentPaymentLine;
import 'package:egitim_ussu_mobile/features/payments/data/repositories/payment_repository_impl.dart';
import 'package:egitim_ussu_mobile/features/payments/domain/payment_contracts.dart';
import 'package:egitim_ussu_mobile/features/payments/presentation/cubit/payment_declarations_cubit.dart';
import 'package:egitim_ussu_mobile/features/payments/presentation/widgets/declare_paid_sheet.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';

class DeclarationAdapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  final row = {
    'id': 'd',
    'paymentRecordId': 'r',
    'declaredAmount': 1500.25,
    'status': 'Declared',
  };
  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    requests.add(o);
    return ResponseBody.fromString(
      jsonEncode(o.path.contains('/teachers/') ? [row] : row),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  flowTests();
  test(
    'declarations use persisted state, minor unit payload and idempotent writes',
    () async {
      final adapter = DeclarationAdapter();
      final dio = Dio(BaseOptions(baseUrl: 'https://test'))
        ..httpClientAdapter = adapter;
      final api = ApiClient(dio: dio, tokenStorage: InMemoryTokenStorage());
      addTearDown(api.dispose);
      final repo = PaymentRepositoryImpl(
        apiClient: api,
        config: const AppConfig(
          apiBaseUrl: 'https://test',
          appEnvironment: 'test',
          useMockFallback: false,
          mockFallbackFeatures: {},
        ),
        localCache: InMemoryLocalCache(),
      );
      expect(
        (await repo.declarePaid('r', 150025, note: 'paid')).amount,
        150025,
      );
      expect(adapter.requests.last.data['declaredAmount'], 1500.25);
      expect(adapter.requests.last.headers['Idempotency-Key'], isNotEmpty);
      expect((await repo.getMyDeclaration('r'))!.status, 'Declared');
      expect(
        adapter.requests.last.path,
        '/api/payments/records/r/my-declaration',
      );
      expect((await repo.listTeacherDeclarations('t')).single.id, 'd');
      await repo.confirmDeclaration('d');
      expect(
        adapter.requests.last.path,
        '/api/payments/payment-declarations/d/confirm',
      );
      await repo.rejectDeclaration('d');
      expect(adapter.requests.last.headers['Idempotency-Key'], isNotEmpty);
    },
  );
}

class PaymentFlowFake implements PaymentRepository {
  PaymentDeclaration? declaration;
  int reads = 0, writes = 0;
  Completer<void>? pending;
  ApiException? failure;
  @override
  Future<PaymentDeclaration?> getMyDeclaration(String id) async {
    reads++;
    if (failure != null) throw failure!;
    return declaration;
  }

  @override
  Future<PaymentDeclaration> declarePaid(
    String id,
    int amount, {
    String? note,
  }) async {
    writes++;
    await pending?.future;
    return declaration = PaymentDeclaration(
      id: 'd',
      paymentRecordId: id,
      amount: amount,
      status: 'Declared',
    );
  }

  @override
  Future<List<PaymentDeclaration>> listTeacherDeclarations(
    String id, {
    bool onlyPending = true,
  }) async {
    reads++;
    return declaration == null ? [] : [declaration!];
  }

  @override
  Future<List<PaymentRecord>> listTeacherRecords(String id) async => [];
  @override
  Future<void> confirmDeclaration(String id) async {
    writes++;
    await pending?.future;
    declaration = null;
    if (failure != null) throw failure!;
  }

  @override
  Future<void> rejectDeclaration(String id) => confirmDeclaration(id);
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void flowTests() {
  test(
    'teacher confirms once and reloads conflicting server state without false success',
    () async {
      final repo = PaymentFlowFake()
        ..declaration = const PaymentDeclaration(
          id: 'd',
          paymentRecordId: 'r',
          amount: 150025,
          status: 'Declared',
        )
        ..pending = Completer<void>();
      final cubit = PaymentDeclarationsCubit(repo);
      addTearDown(cubit.close);
      await cubit.load('t');
      final first = cubit.resolve('t', 'd', confirm: true);
      expect(await cubit.resolve('t', 'd', confirm: true), false);
      expect(repo.writes, 1);
      repo.failure = const ApiException(
        message: 'already resolved',
        statusCode: 409,
      );
      repo.pending!.complete();
      expect(await first, false);
      expect(repo.reads, 2);
      expect(cubit.state.items, isEmpty);
      expect(cubit.state.error, 'already resolved');
      expect(cubit.state.saving, false);
    },
  );
  for (final locale in ['tr', 'en']) {
    testWidgets(
      'parent reads persisted status, exact EUR cents, single flight $locale',
      (tester) async {
        final repo = PaymentFlowFake()..pending = Completer<void>();
        injector.registerSingleton<PaymentRepository>(repo);
        addTearDown(injector.reset);
        const line = ParentPaymentLine(
          id: 'r',
          description: 'Lesson',
          currency: 'EUR',
          expectedAmount: 150025,
          collectedAmount: 0,
          status: 'Pending',
        );
        Future<void> open() async {
          await tester.pumpWidget(
            MaterialApp(
              locale: Locale(locale),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: Builder(
                  builder: (context) => TextButton(
                    onPressed: () => showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      builder: (_) => const DeclarePaidSheet(line: line),
                    ),
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
          );
          await tester.tap(find.text('open'));
          await tester.pumpAndSettle();
        }

        await open();
        expect(find.text('1.500,25'), findsOneWidget);
        expect(find.text('EUR'), findsOneWidget);
        expect(repo.reads, 1);
        await tester.tap(find.byType(FilledButton));
        await tester.pump();
        expect(repo.writes, 1);
        expect(
          tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
          isNull,
        );
        repo.pending!.complete();
        await tester.pumpAndSettle();
        expect(repo.reads, 2);
        expect(repo.declaration!.amount, 150025);
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        expect(
          find.text(
            locale == 'tr'
                ? 'Öğretmen onayı bekleniyor'
                : 'Awaiting teacher approval',
          ),
          findsOneWidget,
        );
        expect(find.byType(TextFormField), findsNothing);
        expect(repo.reads, 3);
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets('failed status read blocks declaration and supports retry', (
    tester,
  ) async {
    final repo = PaymentFlowFake()
      ..failure = const ApiException(message: 'offline');
    injector.registerSingleton<PaymentRepository>(repo);
    addTearDown(injector.reset);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(
          body: DeclarePaidSheet(
            line: ParentPaymentLine(
              id: 'r',
              description: 'Lesson',
              currency: 'TRY',
              expectedAmount: 10000,
              collectedAmount: 0,
              status: 'Pending',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('offline'), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    repo.failure = null;
    await tester.tap(find.byType(OutlinedButton));
    await tester.pumpAndSettle();
    expect(repo.reads, 2);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNotNull,
    );
  });
}
