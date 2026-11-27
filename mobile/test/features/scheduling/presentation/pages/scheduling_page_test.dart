import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:egitim_ussu_mobile/features/scheduling/domain/scheduling_contracts.dart';
import 'package:egitim_ussu_mobile/features/scheduling/presentation/pages/scheduling_page.dart';
import 'package:egitim_ussu_mobile/features/students/domain/student_contracts.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/role_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fake_notification_repository.dart';
import '../../../../helpers/fake_scheduling_repository.dart';

void main() {
  setUp(() {
    injector
      ..registerFactory<SchedulingRepository>(FakeSchedulingRepository.new)
      ..registerFactory<StudentRepository>(_FakeStudentRepository.new);
  });

  tearDown(injector.reset);

  testWidgets('renders calendar views with single add lesson FAB', (
    tester,
  ) async {
    await tester.pumpWidget(
      BlocProvider<NotificationsCubit>(
        create: (_) => NotificationsCubit(FakeNotificationRepository()),
        child: const MaterialApp(
          locale: Locale('tr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: SchedulingPage(),
        ),
      ),
    );

    // Sayfa adi artik gorunur metin degil; baslik RoleHeader'dadir.
    expect(find.byType(RoleHeader), findsOneWidget);
    expect(find.text('Aylık'), findsOneWidget);
    expect(find.text('Haftalık'), findsOneWidget);
    expect(find.text('Günlük'), findsOneWidget);
    // Eski "etkinlik ekle" menu chrome'u yok; tek ekleme girisi "Ders Ekle" FAB.
    expect(find.text('Etkinlik ekle'), findsNothing);
    expect(find.text('Ders Ekle'), findsOneWidget);
  });
}

class _FakeStudentRepository implements StudentRepository {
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
  Future<StudentProfile> createStudent(StudentProfile studentProfile) {
    throw UnimplementedError();
  }

  @override
  Future<StudentProfile> updateStudent(StudentProfile studentProfile) {
    throw UnimplementedError();
  }

  @override
  Future<StudentProfile> getStudent(String studentId) {
    throw UnimplementedError();
  }

  @override
  Future<StudentProfile?> getByUser(String userId) async => null;

  @override
  Future<StudentProfile> createSelfProfile({
    required String userId,
    required String fullName,
    required String gradeLevel,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<StudentSubjectTarget> addSubject({
    required String studentId,
    required String subject,
    String? targetLevel,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<void> removeSubject({
    required String studentId,
    required String subjectId,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<void> linkParent({
    required String studentId,
    required String parentUserId,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<List<StudentProfile>> listByTeacher(
    String teacherUserId, {
    bool includeArchived = false,
  }) async {
    return const <StudentProfile>[];
  }
}
