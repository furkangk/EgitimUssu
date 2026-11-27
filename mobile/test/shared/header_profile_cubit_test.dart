import 'package:egitim_ussu_mobile/features/auth/domain/entities/user_session.dart';
import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:egitim_ussu_mobile/features/teacher_profile/domain/teacher_profile_contracts.dart';
import 'package:egitim_ussu_mobile/shared/role_header/header_profile_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

class _Teachers implements TeacherRepository {
  _Teachers({this.fail = false});
  final bool fail;
  int calls = 0;

  @override
  Future<TeacherProfile> getProfile(String userId) async {
    calls++;
    if (fail) throw Exception('boom');
    return TeacherProfile(
      id: 't',
      userId: userId,
      fullName: 'Ali',
      subject: 'Matematik',
      city: '',
      district: '',
      lessonFormat: 'Online',
      experienceYears: 1,
      educationLevel: '',
      hourlyRateAmount: 1,
      currency: 'TRY',
      availabilitySlots: const [],
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

UserSession _session(String id, List<String> roles) => UserSession(
  userId: id,
  email: 'a@b.c',
  fullName: 'Ad',
  roles: roles,
  accessToken: 't',
  expiresAtUtc: DateTime.utc(2099),
);

void main() {
  test('loadFor ogretmen: subject dolar', () async {
    final cubit = HeaderProfileCubit(teacherRepository: _Teachers());
    await cubit.loadFor(_session('u1', ['Teacher']));
    expect(cubit.state.role, HeaderRole.teacher);
    expect(cubit.state.subject, 'Matematik');
    await cubit.close();
  });

  test('repo hata firlatir: yalniz rol dolu', () async {
    final cubit = HeaderProfileCubit(teacherRepository: _Teachers(fail: true));
    await cubit.loadFor(_session('u1', ['Teacher']));
    expect(cubit.state.role, HeaderRole.teacher);
    expect(cubit.state.subject, isNull);
    expect(cubit.state.gradeLevel, isNull);
    await cubit.close();
  });

  test('ayni kullanici ikinci kez: tek ag cagrisi; reload zorlar', () async {
    final repo = _Teachers();
    final cubit = HeaderProfileCubit(teacherRepository: repo);
    final s = _session('u1', ['Teacher']);
    await cubit.loadFor(s);
    await cubit.loadFor(s);
    expect(repo.calls, 1);
    await cubit.reload();
    expect(repo.calls, 2);
    await cubit.close();
  });

  test('basarisiz yukleme ayni kullanici icin yeniden denenir', () async {
    final repo = _Teachers(fail: true);
    final cubit = HeaderProfileCubit(teacherRepository: repo);
    final s = _session('u1', ['Teacher']);
    await cubit.loadFor(s);
    await cubit.loadFor(s);
    expect(repo.calls, 2);
    await cubit.close();
  });

  test('null sonra veli: eski haplar kalmaz, childCount yeni', () async {
    final cubit = HeaderProfileCubit(
      teacherRepository: _Teachers(),
      parentRepository: _Parents(3),
    );
    await cubit.loadFor(_session('u1', ['Teacher']));
    await cubit.loadFor(null);
    expect(cubit.state.userId, isNull);
    await cubit.loadFor(_session('u2', ['Parent']));
    expect(cubit.state.role, HeaderRole.parent);
    expect(cubit.state.subject, isNull);
    expect(cubit.state.gradeLevel, isNull);
    expect(cubit.state.childCount, 3);
    await cubit.close();
  });

  test('headerRoleOf onceligi: Teacher > Student > Parent > other', () {
    expect(headerRoleOf(['Parent', 'Student']), HeaderRole.student);
    expect(headerRoleOf(['Student', 'Teacher']), HeaderRole.teacher);
    expect(headerRoleOf(['Admin']), HeaderRole.other);
  });
}

class _Parents implements ParentRepository {
  _Parents(this.n);
  final int n;
  @override
  Future<List<ChildLink>> listChildren(String parentUserId) async =>
      List<ChildLink>.generate(n, (_) => _link());

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

ChildLink _link() => ChildLink(
  id: 'l',
  parentUserId: 'p',
  studentId: 's',
  status: 'Approved',
  isPrimaryContact: true,
  requestedOnUtc: DateTime.utc(2026),
);
