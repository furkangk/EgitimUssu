import 'dart:async';
import 'dart:typed_data';

import 'package:egitim_ussu_mobile/app/app.dart';
import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/core/push/push_service.dart';
import 'package:egitim_ussu_mobile/core/routing/app_router.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/membership/domain/membership_contracts.dart';
import 'package:egitim_ussu_mobile/features/membership/presentation/cubit/membership_cubit.dart';
import 'package:egitim_ussu_mobile/features/messaging/domain/messaging_contracts.dart';
import 'package:egitim_ussu_mobile/features/notifications/domain/notification_contracts.dart';
import 'package:egitim_ussu_mobile/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:egitim_ussu_mobile/features/students/domain/student_invitation_contracts.dart';
import 'package:egitim_ussu_mobile/features/teacher_profile/domain/teacher_profile_contracts.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fake_messaging_repository.dart';
import '../../../../helpers/screen_audit_fixture.dart';

/// Öğretmenlerim testlerinin ortak kurulumu: fixture öğrenci oturumu + gerçek kök
/// (`EgitimUssuApp`) + gerçek router. `configure`, depolar kaydedildikten sonra
/// ve uygulama kurulmadan önce çalışır (sahte depoları değiştirmek için).
Future<AppRouter> pumpStudentApp(
  WidgetTester tester,
  String location, {
  Object? extra,
  Future<void> Function()? configure,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final fakeAuth = registerAuditRepositories('Student');
  if (configure != null) await configure();
  final auth = AuthCubit(fakeAuth);
  await auth.restoreSession();
  final notifications = NotificationsCubit(injector<NotificationRepository>());
  final membership = MembershipCubit(injector<MembershipRepository>());
  final app = AppRouter(
    authCubit: auth,
    initialLocation: location,
    enablePreviewRoutes: false,
  );
  if (extra != null) app.router.go(location, extra: extra);
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    app.router.dispose();
    app.dispose();
    await auth.close();
    await notifications.close();
    await membership.close();
  });
  await tester.pumpWidget(
    EgitimUssuApp(
      authCubit: auth,
      appRouter: app,
      notificationsCubit: notifications,
      membershipCubit: membership,
      pushTaps: const Stream<PushTap>.empty(),
    ),
  );
  await tester.pumpAndSettle();
  return app;
}

/// Gerçekte görünen konum: imperatif `push` sonrası da güncel yolu verir.
String currentPath(AppRouter app) => app.router.state.uri.path;

/// Fixture'ın öğrenci sahte mesajlaşma deposu (bağ listesi buradan okunur).
FakeMessagingRepository get messagingFake =>
    injector<MessagingRepository>() as FakeMessagingRepository;

/// Fixture değerleriyle (branş, şehir, deneyim…) adı verilen bir öğretmen profili.
TeacherProfile teacherProfile(
  String userId,
  String fullName, {
  String? headline = 'Sınavlara planlı hazırlık',
  String? biography = 'Öğrencilerle düzenli ve planlı sınav hazırlığı.',
  int experienceYears = 7,
  String educationLevel = 'Lisans',
  double hourlyRateAmount = 1250,
  String city = 'İstanbul',
  String district = 'Kadıköy',
  bool isVerified = true,
}) => TeacherProfile(
  id: 'profile-$userId',
  userId: userId,
  fullName: fullName,
  subject: auditSubject,
  city: city,
  district: district,
  lessonFormat: 'Online',
  experienceYears: experienceYears,
  educationLevel: educationLevel,
  hourlyRateAmount: hourlyRateAmount,
  currency: 'TRY',
  availabilitySlots: const [],
  headline: headline,
  biography: biography,
  isVerified: isVerified,
);

/// Kimliğe göre profil döndüren sahte; listede olmayan kimlik 404 verir.
class ProfileDirectory extends Fake implements TeacherRepository {
  ProfileDirectory(
    this.profiles, {
    this.errors = const <String, ApiException>{},
  });

  final Map<String, TeacherProfile> profiles;
  final Map<String, ApiException> errors;
  final List<String> requested = <String>[];

  @override
  Future<TeacherProfile> getProfile(String userId) async {
    requested.add(userId);
    final error = errors[userId];
    if (error != null) throw error;
    final profile = profiles[userId];
    if (profile == null) {
      throw const ApiException(message: 'Not found', statusCode: 404);
    }
    return profile;
  }

  @override
  Future<Uint8List?> downloadProfilePhoto(String userId) async => null;
}

/// Kodla katılım sahtesi: başarıda bağ listesine yeni öğretmeni ekler;
/// [pending] verilirse claim o tamamlanana kadar bekler.
class ClaimingInvitations extends Fake implements StudentInvitationRepository {
  ClaimingInvitations({this.joined, this.pending});

  final StudentTeacher? joined;
  Completer<void>? pending;
  final List<String> claimed = <String>[];

  @override
  Future<void> claimStudentInvite(String code) async {
    claimed.add(code);
    final wait = pending;
    if (wait != null) await wait.future;
    final teacher = joined;
    if (teacher != null) {
      messagingFake.teachers = [...messagingFake.teachers, teacher];
    }
  }

  @override
  Future<List<StudentInvitation>> listInvitations(String teacherId) async =>
      const <StudentInvitation>[];
}

/// Fixture deposunu verilen sahteyle değiştirir.
Future<void> replaceSingleton<T extends Object>(T value) async {
  await injector.unregister<T>();
  injector.registerSingleton<T>(value);
}
