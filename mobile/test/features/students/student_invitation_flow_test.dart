import 'dart:async';

import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/students/domain/student_contracts.dart';
import 'package:egitim_ussu_mobile/features/students/domain/student_invitation_contracts.dart';
import 'package:egitim_ussu_mobile/features/students/presentation/cubit/student_invitations_cubit.dart';
import 'package:egitim_ussu_mobile/features/students/presentation/pages/student_invitations_page.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_repository.dart';

class InvitationFake implements StudentInvitationRepository {
  @override
  Future<StudentInvitation> createSelfParentInvite(String studentId) =>
      throw UnimplementedError();
  int creates = 0, reads = 0, claims = 0;
  ApiException? error;
  Completer<StudentInvitation>? pending;
  String? claimedCode;
  static const invitation = StudentInvitation(
    id: 'link',
    studentId: 'student',
    kind: 'Student',
    status: 'InviteSent',
    code: 'ABCD2345',
  );
  @override
  Future<StudentInvitation> inviteStudent(
    String teacherId,
    String studentId,
  ) async {
    creates++;
    if (error != null) throw error!;
    return pending == null ? invitation : pending!.future;
  }

  @override
  Future<StudentInvitation> createParentInvite(
    String teacherId,
    String studentId,
  ) => inviteStudent(teacherId, studentId);
  @override
  Future<List<StudentInvitation>> listInvitations(String teacherId) async {
    reads++;
    return [invitation];
  }

  @override
  Future<void> cancelParentInvite(String id) async {}
  @override
  Future<void> cancelStudentInvite(String id) async {}
  @override
  Future<void> claimStudentInvite(String code) async {
    claims++;
    claimedCode = code;
    if (error != null) throw error!;
  }
}

class StudentsFake implements StudentRepository {
  @override
  Future<void> setRate(
    String studentId,
    String teacherUserId,
    int amountMinor,
    String currency,
  ) async => throw UnimplementedError();
  @override
  Future<void> archive(String studentId, String teacherUserId) async =>
      throw UnimplementedError();
  @override
  Future<void> unarchive(String studentId, String teacherUserId) async =>
      throw UnimplementedError();

  @override
  Future<StudentProfile> updateOwnProfile(StudentProfile profile) =>
      throw UnimplementedError();
  @override
  Future<List<StudentProfile>> listByTeacher(
    String teacherId, {
    bool includeArchived = false,
  }) async => [];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  tearDown(injector.reset);
  testWidgets('empty student selection disables creation in both languages', (
    tester,
  ) async {
    final repo = InvitationFake();
    injector.registerSingleton<StudentInvitationRepository>(repo);
    injector.registerSingleton<StudentRepository>(StudentsFake());
    final auth = AuthCubit(
      FakeAuthRepository(session: FakeAuthRepository.defaultSession()),
    );
    await auth.restoreSession();
    for (final locale in ['tr', 'en']) {
      await tester.pumpWidget(
        BlocProvider.value(
          value: auth,
          child: MaterialApp(
            locale: Locale(locale),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const StudentInvitationsPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton).first).onPressed,
        isNull,
      );
      expect(repo.creates, 0);
    }
    await tester.pumpWidget(const SizedBox());
    await auth.close();
  });
  test('create is single flight and rereads only after success', () async {
    final repo = InvitationFake()..pending = Completer<StudentInvitation>();
    final cubit = StudentInvitationsCubit(repo, 'teacher');
    final first = cubit.create('student', parent: false);
    expect(cubit.state.saving, isTrue);
    expect(await cubit.create('student', parent: false), isFalse);
    repo.pending!.complete(InvitationFake.invitation);
    expect(await first, isTrue);
    expect(repo.creates, 1);
    expect(repo.reads, 1);
    await cubit.close();
  });
  test('empty selection and failed writes never report success', () async {
    final repo = InvitationFake()
      ..error = const ApiException(message: 'Expired', statusCode: 410);
    final cubit = StudentInvitationsCubit(repo, 'teacher');
    expect(await cubit.create('', parent: true), isFalse);
    expect(repo.creates, 0);
    expect(await cubit.create('student', parent: true), isFalse);
    expect(cubit.state.error, 'Expired');
    expect(repo.reads, 0);
    await cubit.close();
  });
  test(
    'claim normalizes code; rate-limit is visible; disposal is safe',
    () async {
      final repo = InvitationFake()
        ..error = const ApiException(message: 'Try later', statusCode: 429);
      final cubit = StudentInvitationsCubit(repo, '');
      expect(await cubit.claim(' abcd2345 '), isFalse);
      expect(repo.claimedCode, 'ABCD2345');
      expect(cubit.state.error, 'Try later');
      repo.error = null;
      expect(await cubit.claim('abcd2345'), isTrue);
      await cubit.close();
      expect(await cubit.claim('abcd2345'), isFalse);
    },
  );
}
