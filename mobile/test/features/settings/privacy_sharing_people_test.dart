import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/core/routing/app_router.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/membership/domain/membership_contracts.dart';
import 'package:egitim_ussu_mobile/features/membership/presentation/cubit/membership_cubit.dart';
import 'package:egitim_ussu_mobile/features/notifications/domain/notification_contracts.dart';
import 'package:egitim_ussu_mobile/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:egitim_ussu_mobile/features/students/domain/student_contracts.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_parent_repository.dart';
import '../../helpers/screen_audit_fixture.dart';

/// Oturum kullanıcısı `test-user`; öğrenci profili (varsa) `student`.
class _Profiles extends Fake implements StudentRepository {
  _Profiles({this.profileId, this.failure});

  final String? profileId;
  final ApiException? failure;
  final List<String> lookups = <String>[];
  int created = 0;

  @override
  Future<StudentProfile?> getByUser(String userId) async {
    lookups.add(userId);
    if (failure != null) throw failure!;
    if (profileId == null) return null;
    return StudentProfile(
      id: profileId!,
      fullName: auditName,
      gradeLevel: '9',
      origin: 'SelfRegistered',
      subjects: const [],
    );
  }

  @override
  Future<StudentProfile> createSelfProfile({
    required String userId,
    required String fullName,
    required String gradeLevel,
  }) async {
    created++;
    throw UnimplementedError('Gizlilik sayfası profil oluşturmamalı');
  }
}

Future<void> _pump(
  WidgetTester tester, {
  required String role,
  required _Profiles profiles,
}) async {
  tester.view.physicalSize = const Size(390, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final fakeAuth = registerAuditRepositories(role);
  await injector.unregister<StudentRepository>();
  injector.registerSingleton<StudentRepository>(profiles);
  await injector.unregister<ParentRepository>();
  injector.registerSingleton<ParentRepository>(
    FakeParentRepository(
      children: <ChildLink>[
        ChildLink(
          id: 'link',
          parentUserId: 'parent-user',
          studentId: 'student',
          status: 'Approved',
          isPrimaryContact: true,
          requestedOnUtc: DateTime.utc(2026, 11, 1),
          parentDisplayName: 'Ayşe Yılmaz',
        ),
      ],
    ),
  );
  final auth = AuthCubit(fakeAuth);
  await auth.restoreSession();
  final membership = MembershipCubit(injector<MembershipRepository>());
  final notifications = NotificationsCubit(injector<NotificationRepository>());
  final app = AppRouter(
    authCubit: auth,
    initialLocation: '/settings/privacy',
    enablePreviewRoutes: false,
  );
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider<AuthCubit>.value(value: auth),
        BlocProvider<NotificationsCubit>.value(value: notifications),
        BlocProvider<MembershipCubit>.value(value: membership),
      ],
      child: MaterialApp.router(
        locale: const Locale('tr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: app.router,
      ),
    ),
  );
  await tester.pumpAndSettle();
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    app.dispose();
    await auth.close();
    await notifications.close();
    await membership.close();
  });
}

void main() {
  tearDown(injector.reset);

  testWidgets('öğrencide veli adları profil kimliğiyle yüklenir', (
    tester,
  ) async {
    final profiles = _Profiles(profileId: 'student');
    await _pump(tester, role: 'Student', profiles: profiles);

    expect(profiles.lookups, contains('test-user'));
    expect(profiles.created, 0);
    expect(find.text('Ayşe Yılmaz · ikisini de görür'), findsOneWidget);
  });

  testWidgets('öğrenci profili olmayan rolde kart boş kişilerle çalışır', (
    tester,
  ) async {
    final profiles = _Profiles();
    await _pump(tester, role: 'Teacher', profiles: profiles);

    expect(profiles.created, 0);
    expect(find.text('Kimler görebilir?'), findsOneWidget);
    expect(
      find.text('Henüz bağlı velin yok · ikisini de görür'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('profil sorgusu hata verirse kart boş kişilerle çalışır', (
    tester,
  ) async {
    final profiles = _Profiles(
      failure: const ApiException(message: 'Yetkisiz', statusCode: 403),
    );
    await _pump(tester, role: 'Parent', profiles: profiles);

    expect(find.text('Kimler görebilir?'), findsOneWidget);
    expect(
      find.text('Henüz bağlı velin yok · ikisini de görür'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
