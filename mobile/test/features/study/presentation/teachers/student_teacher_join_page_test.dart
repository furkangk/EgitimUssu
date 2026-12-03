import 'dart:async';

import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/features/messaging/domain/messaging_contracts.dart';
import 'package:egitim_ussu_mobile/features/students/domain/student_invitation_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/pages/student_teacher_join_page.dart';
import 'package:egitim_ussu_mobile/features/teacher_profile/domain/teacher_profile_contracts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'teacher_pages_harness.dart';

const _intro =
    'Öğretmeninden aldığın 8 karakterlik davet kodunu yaz. '
    'Bağlantı kurulunca öğretmenin listende görünür.';

Future<void> _configure(ClaimingInvitations invitations) async {
  await replaceSingleton<StudentInvitationRepository>(invitations);
  await replaceSingleton<TeacherRepository>(
    ProfileDirectory({'teacher': teacherProfile('teacher', 'Ayşe Kaya')}),
  );
}

/// 2026-12-03 (karar 3A): eski `/student/teacher` listesi silindi; katılma formu
/// Profil'deki kişiler kartından açılır (Ekle → Öğretmen ekle).
Future<void> _openJoin(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Ekle'));
  await tester.tap(find.text('Ekle'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Öğretmen ekle'));
  await tester.pumpAndSettle();
}

void main() {
  tearDown(injector.reset);

  testWidgets('profile add opens full-page join form', (tester) async {
    final app = await pumpStudentApp(
      tester,
      '/student/profile',
      configure: () => _configure(ClaimingInvitations()),
    );

    await _openJoin(tester);

    expect(find.byType(StudentTeacherJoinPage), findsOneWidget);
    expect(currentPath(app), '/student/teacher/join');
    expect(find.text('Davet kodu'), findsOneWidget);
    expect(find.text(_intro), findsOneWidget);
    expect(find.text('Kodla katıl'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(BackButton), findsNothing);
    expect(find.byType(AppBar), findsNothing);
  });

  testWidgets('invalid code shows field error and stays', (tester) async {
    final invitations = ClaimingInvitations();
    final app = await pumpStudentApp(
      tester,
      '/student/profile',
      configure: () => _configure(invitations),
    );
    await _openJoin(tester);

    await tester.enterText(find.byKey(const Key('invite-code')), 'ABC');
    await tester.tap(find.text('Kodla katıl'));
    await tester.pumpAndSettle();

    expect(find.text('8 karakterli davet kodunu gir.'), findsOneWidget);
    expect(currentPath(app), '/student/teacher/join');
    expect(invitations.claimed, isEmpty);
  });

  testWidgets(
    'successful claim shows snackbar and returns to a reloaded profile',
    (tester) async {
      final invitations = ClaimingInvitations(
        joined: const StudentTeacher('t-new', 'Can Demir'),
      );
      final app = await pumpStudentApp(
        tester,
        '/student/profile',
        configure: () => _configure(invitations),
      );
      // Profil kişiler kartı kısa ad gösterir.
      expect(find.text('Can D.'), findsNothing);
      await _openJoin(tester);

      await tester.enterText(find.byKey(const Key('invite-code')), 'K7PX4M2Q');
      await tester.tap(find.text('Kodla katıl'));
      await tester.pumpAndSettle();

      expect(invitations.claimed, ['K7PX4M2Q']);
      expect(find.text('Öğretmen bağlantın kuruldu.'), findsOneWidget);
      expect(find.byType(StudentTeacherJoinPage), findsNothing);
      expect(currentPath(app), '/student/profile');
      expect(find.text('Can D.'), findsOneWidget);
      expect(find.text('Ayşe K.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('back during claim does not throw', (tester) async {
    final pending = Completer<void>();
    final invitations = ClaimingInvitations(
      joined: const StudentTeacher('t-new', 'Can Demir'),
      pending: pending,
    );
    final app = await pumpStudentApp(
      tester,
      '/student/profile',
      configure: () => _configure(invitations),
    );
    await _openJoin(tester);

    await tester.enterText(find.byKey(const Key('invite-code')), 'K7PX4M2Q');
    await tester.tap(find.text('Kodla katıl'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    // Kaydederken sistem geri engellenmez.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(StudentTeacherJoinPage), findsNothing);
    expect(currentPath(app), '/student/profile');

    pending.complete();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(currentPath(app), '/student/profile');
    expect(find.text('Öğretmen bağlantın kuruldu.'), findsNothing);
    expect(find.text('Ayşe K.'), findsOneWidget);
  });
}
