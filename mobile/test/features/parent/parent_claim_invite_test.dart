import 'dart:async';

import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/parent/data/models/parent_models.dart';
import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/cubit/parent_cubit.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/pages/parent_children_page.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_repository.dart';
import '../../helpers/fake_parent_repository.dart';

class ClaimParents extends FakeParentRepository {
  ClaimParents() : super(children: []);
  int claims = 0;
  String? code;
  ApiException? claimError;
  Completer<void>? wait;
  @override
  Future<ChildLink> claimInvite(String inviteCode) async {
    claims++;
    code = inviteCode;
    if (wait != null) await wait!.future;
    if (claimError != null) throw claimError!;
    final link = ChildLink(
      id: 'link',
      parentUserId: 'parent',
      studentId: 'child',
      status: 'Approved',
      isPrimaryContact: true,
      requestedOnUtc: DateTime.utc(2026),
    );
    children.add(link);
    return link;
  }
}

void main() {
  tearDown(injector.reset);
  testWidgets(
    'empty state inline code field claims and shows the approved child',
    (tester) async {
      final repo = ClaimParents();
      injector.registerSingleton<ParentRepository>(repo);
      final auth = AuthCubit(
        FakeAuthRepository(
          session: FakeAuthRepository.defaultSession(roles: ['Parent']),
        ),
      );
      await auth.restoreSession();
      await tester.pumpWidget(
        BlocProvider.value(
          value: auth,
          child: MaterialApp(
            locale: const Locale('tr'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const ParentChildrenPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('invite-code')), findsOneWidget);
      expect(find.text('Öğrenci kimliği (ID)'), findsNothing);
      await tester.enterText(find.byKey(const Key('invite-code')), 'abcd2345');
      await tester.tap(find.text('Kodla bağlan'));
      await tester.pumpAndSettle();
      expect(repo.claims, 1);
      // ÇK1: onaylı çocuk kartı görünür, boş durum formu kalkar, bildirim çıkar.
      expect(find.text('Öğrenci'), findsOneWidget);
      expect(find.byKey(const Key('invite-code')), findsNothing);
      expect(find.text('Çocuğunla bağlantın kuruldu.'), findsOneWidget);
      expect(find.text('Onaylı'), findsNothing);
      expect(find.text('Onay bekliyor'), findsNothing);
      await auth.close();
    },
  );
  test('claim normalizes code and refreshes approved dashboard once', () async {
    final repo = ClaimParents()..wait = Completer<void>();
    final cubit = ParentCubit(repo);
    final claim = cubit.claimInvite('parent', ' abcd2345 ', fullName: 'Parent');
    await Future<void>.delayed(Duration.zero);
    expect(await cubit.claimInvite('parent', 'ABCD2345'), false);
    expect(repo.claims, 1);
    repo.wait!.complete();
    expect(await claim, true);
    expect(repo.code, 'ABCD2345');
    expect(cubit.state.approvedChildren.length, 1);
    expect(cubit.state.dashboard?.studentId, 'child');
    await cubit.close();
  });
  test(
    'expired used and rate limited codes remain errors, no success',
    () async {
      final repo = ClaimParents();
      final cubit = ParentCubit(repo);
      for (final status in [404, 410, 429]) {
        repo.claimError = ApiException(
          message: 'code-$status',
          statusCode: status,
        );
        expect(await cubit.claimInvite('parent', 'ABCD2345'), false);
        expect(cubit.state.errorMessage, 'code-$status');
        expect(cubit.state.children, isEmpty);
      }
      await cubit.close();
    },
  );
  test('sharing flag is mapped independently of data availability', () {
    final json = <String, dynamic>{
      'studentId': 'child',
      'study': {'hasData': false, 'isShared': true},
    };
    expect(ParentMappers.dashboard(json).study.isShared, true);
    json['study'] = {'hasData': true, 'isShared': false};
    expect(ParentMappers.dashboard(json).study.isShared, false);
  });
}
