import 'dart:async';

import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/features/messaging/domain/messaging_contracts.dart';
import 'package:egitim_ussu_mobile/features/teacher_profile/domain/teacher_profile_contracts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fake_messaging_repository.dart';
import '../../../../helpers/screen_audit_fixture.dart';
import 'teacher_pages_harness.dart';

/// Bağ listesini [gate] tamamlanana kadar bekleten sahte (yavaş ağ).
class _GatedLinks extends FakeMessagingRepository {
  Completer<void>? gate;

  @override
  Future<List<StudentTeacher>> listStudentTeachers(String studentId) async {
    final wait = gate;
    if (wait != null) await wait.future;
    return super.listStudentTeachers(studentId);
  }
}

void main() {
  tearDown(injector.reset);

  testWidgets('shows a row per linked teacher with subject and format', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpStudentApp(
      tester,
      '/student/teacher',
      configure: () async {
        messagingFake.teachers = const [
          StudentTeacher('t2', 'Mehmet Öztürk'),
          StudentTeacher('t1', 'Ayşe Kaya'),
        ];
        await replaceSingleton<TeacherRepository>(
          ProfileDirectory({
            't1': teacherProfile('t1', 'Ayşe Kaya'),
            't2': teacherProfile('t2', 'Mehmet Öztürk'),
          }),
        );
      },
    );

    expect(find.text('Ayşe Kaya'), findsOneWidget);
    expect(find.text('Mehmet Öztürk'), findsOneWidget);
    expect(find.text('$auditSubject · Online'), findsNWidgets(2));
    expect(find.bySemanticsLabel('Ayşe Kaya ile mesajlaş'), findsOneWidget);
    expect(find.bySemanticsLabel('Mehmet Öztürk ile mesajlaş'), findsOneWidget);
    // Başlıktaki eski "Kodla katıl" eylemi ve öğretmen sayacı kaldırıldı.
    expect(find.byIcon(Icons.person_add_alt_1_rounded), findsNothing);
    expect(find.textContaining('öğretmenle çalışıyorsun'), findsNothing);
    expect(find.text('Öğretmen ekle'), findsOneWidget);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  testWidgets('teacher without profile shows link name and no-profile line', (
    tester,
  ) async {
    await pumpStudentApp(
      tester,
      '/student/teacher',
      configure: () async {
        messagingFake.teachers = const [
          StudentTeacher('t1', 'Ayşe Kaya'),
          StudentTeacher('t9', 'Zeynep Arslan'),
        ];
        await replaceSingleton<TeacherRepository>(
          ProfileDirectory({'t1': teacherProfile('t1', 'Ayşe Kaya')}),
        );
      },
    );

    expect(find.text('Zeynep Arslan'), findsOneWidget);
    expect(find.text('Profil henüz hazır değil'), findsOneWidget);
    expect(find.text('Ayşe Kaya'), findsOneWidget);
    expect(find.text('$auditSubject · Online'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty list still offers add teacher', (tester) async {
    await pumpStudentApp(
      tester,
      '/student/teacher',
      configure: () async {
        messagingFake.teachers = const <StudentTeacher>[];
      },
    );

    expect(find.text('Henüz öğretmenin yok'), findsOneWidget);
    expect(
      find.text('Öğretmeninden aldığın davet koduyla ekleyebilirsin.'),
      findsOneWidget,
    );
    expect(find.text('Öğretmen ekle'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('message buttons stay while the list reloads after returning', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final links = _GatedLinks()
      ..teachers = const [StudentTeacher('teacher', 'Ayşe Kaya')];
    await pumpStudentApp(
      tester,
      '/student/teacher',
      configure: () async {
        await replaceSingleton<MessagingRepository>(links);
        await replaceSingleton<TeacherRepository>(
          ProfileDirectory({'teacher': teacherProfile('teacher', 'Ayşe Kaya')}),
        );
      },
    );
    await tester.tap(find.text('Ayşe Kaya'));
    await tester.pumpAndSettle();

    // Dönüşteki yenileme yavaş: liste ve mesaj düğmesi yerinde kalmalı.
    links.gate = Completer<void>();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Ayşe Kaya'), findsOneWidget);
    expect(find.bySemanticsLabel('Ayşe Kaya ile mesajlaş'), findsOneWidget);

    links.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Ayşe Kaya ile mesajlaş'), findsOneWidget);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}
