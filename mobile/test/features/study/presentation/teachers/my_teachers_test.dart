import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/features/messaging/domain/messaging_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/teachers/my_teachers.dart';
import 'package:egitim_ussu_mobile/features/teacher_profile/domain/teacher_profile_contracts.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fake_messaging_repository.dart';
import 'teacher_pages_harness.dart';

void main() {
  test('loads linked teachers even when they have no lessons', () async {
    final links = FakeMessagingRepository()
      ..teachers = const [
        StudentTeacher('t2', 'Mehmet Öztürk'),
        StudentTeacher('t1', 'Ayşe Kaya'),
      ];
    final profiles = ProfileDirectory({
      't1': teacherProfile('t1', 'Ayşe Kaya'),
      't2': teacherProfile('t2', 'Mehmet Öztürk'),
    });

    final result = await loadMyTeachers(
      studentId: 'student',
      links: links,
      profiles: profiles,
    );

    expect(result.map((t) => t.teacherUserId), ['t1', 't2']);
    expect(result.every((t) => t.profile != null), isTrue);
    expect(result.first.displayName, 'Ayşe Kaya');
  });

  test('profile 404 keeps the row with the link display name', () async {
    final links = FakeMessagingRepository()
      ..teachers = const [
        StudentTeacher('t1', 'Ayşe Kaya'),
        StudentTeacher('t2', 'Mehmet Öztürk'),
      ];
    final profiles = ProfileDirectory({
      't1': teacherProfile('t1', 'Ayşe Kaya'),
    });

    final result = await loadMyTeachers(
      studentId: 'student',
      links: links,
      profiles: profiles,
    );

    final missing = result.singleWhere((t) => t.teacherUserId == 't2');
    expect(missing.displayName, 'Mehmet Öztürk');
    expect(missing.profile, isNull);
    expect(result, hasLength(2));
  });

  test('other profile errors propagate', () async {
    const failure = ApiException(message: 'Sunucu hatası', statusCode: 500);
    final links = FakeMessagingRepository()
      ..teachers = const [StudentTeacher('t1', 'Ayşe Kaya')];
    final profiles = ProfileDirectory(
      const <String, TeacherProfile>{},
      errors: {'t1': failure},
    );

    await expectLater(
      loadMyTeachers(studentId: 'student', links: links, profiles: profiles),
      throwsA(same(failure)),
    );
  });
}
