import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/pages/student_teacher_detail_page.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/teachers/my_teachers.dart';
import 'package:egitim_ussu_mobile/features/teacher_profile/domain/teacher_profile_contracts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/screen_audit_fixture.dart';
import 'teacher_pages_harness.dart';

/// Ayrıntı gövdesindeki metin (rol başlığındaki oturum adıyla karışmasın).
Finder inDetailBody(String text) => find.descendant(
  of: find.byType(CustomScrollView),
  matching: find.text(text),
);

void main() {
  tearDown(injector.reset);

  testWidgets(
    'profile person tap opens full-page detail and system back returns to profile',
    (tester) async {
      final app = await pumpStudentApp(
        tester,
        '/student/profile',
        configure: () => replaceSingleton<TeacherRepository>(
          ProfileDirectory({'teacher': teacherProfile('teacher', 'Ayşe Kaya')}),
        ),
      );

      // Profil kişiler kartı kısa ad gösterir.
      await tester.tap(find.text('Ayşe K.'));
      await tester.pumpAndSettle();

      expect(find.byType(StudentTeacherDetailPage), findsOneWidget);
      expect(currentPath(app), '/student/teacher/teacher');
      for (final label in [
        'Deneyim',
        'Eğitim',
        'Saatlik',
        'Konum',
        'Ders biçimi',
        'Mesaj gönder',
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(find.text('İstanbul · Kadıköy'), findsOneWidget);
      expect(find.byType(BackButton), findsNothing);
      expect(find.byType(AppBar), findsNothing);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.byType(StudentTeacherDetailPage), findsNothing);
      expect(currentPath(app), '/student/profile');
      expect(
        app.router.routeInformationProvider.value.uri.path,
        '/student/profile',
      );
      expect(find.text('Ayşe K.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('detail renders from id alone', (tester) async {
    await pumpStudentApp(tester, '/student/teacher/teacher');

    expect(find.byType(StudentTeacherDetailPage), findsOneWidget);
    expect(inDetailBody(auditName), findsOneWidget);
    expect(find.text('Deneyim'), findsOneWidget);
    expect(find.text('7 yıl'), findsOneWidget);
    expect(find.text('Mesaj gönder'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sparse profile hides empty parts', (tester) async {
    await pumpStudentApp(
      tester,
      '/student/teacher/teacher',
      configure: () => replaceSingleton<TeacherRepository>(
        ProfileDirectory({
          'teacher': teacherProfile(
            'teacher',
            'Ayşe Kaya',
            headline: null,
            biography: null,
            experienceYears: 0,
            educationLevel: '',
            hourlyRateAmount: 0,
          ),
        }),
      ),
    );

    expect(inDetailBody('Ayşe Kaya'), findsOneWidget);
    expect(find.text('—'), findsNWidgets(3));
    expect(find.text('Sınavlara planlı hazırlık'), findsNothing);
    expect(
      find.text('Öğrencilerle düzenli ve planlı sınav hazırlığı.'),
      findsNothing,
    );
    expect(find.text('Konum'), findsOneWidget);
    expect(find.text('Ders biçimi'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('profile 404 shows name and message only', (tester) async {
    await pumpStudentApp(
      tester,
      '/student/teacher/x',
      extra: const MyTeacher(teacherUserId: 'x', displayName: 'Zeynep Arslan'),
      configure: () => replaceSingleton<TeacherRepository>(
        ProfileDirectory(const <String, TeacherProfile>{}),
      ),
    );

    expect(inDetailBody('Zeynep Arslan'), findsOneWidget);
    expect(find.text('Mesaj gönder'), findsOneWidget);
    expect(find.text('Deneyim'), findsNothing);
    expect(find.text('Konum'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
