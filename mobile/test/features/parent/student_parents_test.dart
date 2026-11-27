import 'dart:async';

import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/cubit/student_parents_cubit.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/pages/student_parents_page.dart';
import 'package:egitim_ussu_mobile/features/students/domain/student_invitation_contracts.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/screen_audit_fixture.dart';

class Parents extends Fake implements ParentRepository {
  int reads = 0, writes = 0;
  String status = 'Pending';
  ApiException? error;
  Completer<ChildLink>? pending;
  ChildLink get link => ChildLink(
    id: 'link',
    parentUserId: 'parent',
    studentId: 'profile',
    status: status,
    parentDisplayName: 'Veli',
    isPrimaryContact: true,
    requestedOnUtc: DateTime.utc(2026),
  );
  @override
  Future<List<ChildLink>> listStudentLinks(String id) async {
    reads++;
    return [link];
  }

  @override
  Future<ChildLink> approveLink(String id) async {
    writes++;
    if (error != null) throw error!;
    if (pending != null) return pending!.future;
    status = 'Approved';
    return link;
  }

  @override
  Future<ChildLink> rejectLink(String id) async {
    status = 'Rejected';
    return link;
  }

  @override
  Future<ChildLink> revokeLink(String id) async {
    status = 'Revoked';
    return link;
  }
}

class Invites extends Fake implements StudentInvitationRepository {
  int calls = 0;
  @override
  Future<StudentInvitation> createSelfParentInvite(String studentId) async {
    calls++;
    return StudentInvitation(
      id: 'invite',
      studentId: studentId,
      kind: 'Parent',
      status: 'Pending',
      code: 'ABCD2345',
    );
  }
}

void main() {
  tearDown(injector.reset);
  testWidgets(
    'parent approval needs confirmation and refreshes visible status in tr/en',
    (tester) async {
      final authRepo = registerAuditRepositories('Student');
      await injector.unregister<ParentRepository>();
      final parents = Parents();
      injector.registerSingleton<ParentRepository>(parents);
      final auth = AuthCubit(authRepo);
      await auth.restoreSession();
      for (final lang in ['tr', 'en']) {
        parents.status = 'Pending';
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          BlocProvider.value(
            value: auth,
            child: MaterialApp(
              locale: Locale(lang),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const StudentParentsPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final approve = lang == 'tr' ? 'Onayla' : 'Approve';
        final before = parents.writes;
        await tester.tap(find.text(approve));
        await tester.pumpAndSettle();
        expect(parents.writes, before);
        expect(find.byType(AlertDialog), findsOneWidget);
        await tester.tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text(approve),
          ),
        );
        await tester.pumpAndSettle();
        expect(parents.writes, before + 1);
        expect(find.text(lang == 'tr' ? 'Onaylı' : 'Approved'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
      await tester.pumpWidget(const SizedBox());
      await auth.close();
    },
  );
  test(
    'load pending, approve and revoke reread server, self invitation',
    () async {
      final parents = Parents();
      final invites = Invites();
      final cubit = StudentParentsCubit(parents, invites, 'profile');
      await cubit.load();
      expect(cubit.state.links.single.isPending, true);
      await cubit.respond('link', 'approve');
      expect(cubit.state.links.single.isApproved, true);
      await cubit.respond('link', 'revoke');
      expect(cubit.state.links.single.status, 'Revoked');
      await cubit.createInvite();
      expect(cubit.state.invitation?.code, 'ABCD2345');
      expect(invites.calls, 1);
      expect(parents.reads, 3);
      await cubit.close();
    },
  );
  test(
    '409 rereads and only says already approved when server confirms',
    () async {
      final parents = Parents()
        ..error = const ApiException(message: 'Conflict', statusCode: 409);
      final cubit = StudentParentsCubit(parents, Invites(), 'profile');
      await cubit.respond('link', 'approve');
      expect(cubit.state.error, 'Conflict');
      expect(cubit.state.alreadyApproved, false);
      parents.status = 'Approved';
      await cubit.respond('link', 'approve');
      expect(cubit.state.alreadyApproved, true);
      expect(cubit.state.error, isNull);
      parents.error = const ApiException(message: 'Network', statusCode: 500);
      await cubit.respond('link', 'approve');
      expect(cubit.state.error, 'Network');
      await cubit.close();
    },
  );
  test(
    'double taps are single flight and closing ignores delayed results',
    () async {
      final parents = Parents()..pending = Completer<ChildLink>();
      final cubit = StudentParentsCubit(parents, Invites(), 'profile');
      final first = cubit.respond('link', 'approve');
      await cubit.respond('link', 'approve');
      expect(parents.writes, 1);
      await cubit.close();
      parents.pending!.complete(parents.link);
      await first;
    },
  );
}
