import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/core/routing/app_router.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/membership/domain/membership_contracts.dart';
import 'package:egitim_ussu_mobile/features/membership/presentation/cubit/membership_cubit.dart';
import 'package:egitim_ussu_mobile/features/messaging/domain/messaging_contracts.dart';
import 'package:egitim_ussu_mobile/features/notifications/domain/notification_contracts.dart';
import 'package:egitim_ussu_mobile/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:egitim_ussu_mobile/features/students/domain/student_contracts.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fake_membership_repository.dart';
import '../../../helpers/fake_messaging_repository.dart';
import '../../../helpers/fake_parent_repository.dart';
import '../../../helpers/screen_audit_fixture.dart';

ChildLink _link(
  String id,
  String status,
  String name, {
  String studentId = 'student',
}) => ChildLink(
  id: id,
  parentUserId: 'parent-$id',
  studentId: studentId,
  status: status,
  isPrimaryContact: false,
  requestedOnUtc: DateTime.utc(2026, 11, 20),
  parentDisplayName: name,
);

ConversationSummary _conversation(String id, int unread) => ConversationSummary(
  id: id,
  counterpartUserId: 'teacher-$id',
  counterpartRole: 'Teacher',
  studentId: auditStudent.id,
  lastMessageOnUtc: DateTime.utc(2026, 12, 1),
  lastMessagePreview: 'Merhaba',
  unreadCount: unread,
  isBlocked: false,
);

class _Parents extends FakeParentRepository {
  _Parents(List<ChildLink> links, {this.fail = false})
    : _links = List<ChildLink>.of(links),
      super(children: const <ChildLink>[]);

  final List<ChildLink> _links;
  final bool fail;
  final List<String> approved = <String>[];
  final List<String> rejected = <String>[];

  @override
  Future<List<ChildLink>> listStudentLinks(String studentId) async {
    if (fail) throw const ApiException(message: 'Veliler okunamadı');
    return _links.where((ChildLink l) => l.studentId == studentId).toList();
  }

  ChildLink _set(String id, String status) {
    final int i = _links.indexWhere((ChildLink l) => l.id == id);
    final ChildLink old = _links[i];
    final ChildLink next = _link(
      old.id,
      status,
      old.parentDisplayName ?? '',
      studentId: old.studentId,
    );
    _links[i] = next;
    return next;
  }

  @override
  Future<ChildLink> approveLink(String linkId) async {
    approved.add(linkId);
    return _set(linkId, 'Approved');
  }

  @override
  Future<ChildLink> rejectLink(String linkId) async {
    rejected.add(linkId);
    return _set(linkId, 'Rejected');
  }
}

/// Öğretmen koduyla katılım profili birleştirince `getByUser` yeni kimliği döner.
class _MergingStudents extends Fake implements StudentRepository {
  String id = 'student';
  @override
  Future<StudentProfile?> getByUser(String userId) async => StudentProfile(
    id: id,
    fullName: auditName,
    gradeLevel: '12. Sınıf',
    origin: 'SelfRegistered',
    subjects: const <StudentSubjectTarget>[],
  );
}

class _Harness {
  _Harness(this.app, this.auth, this.membership);
  final AppRouter app;
  final AuthCubit auth;
  final MembershipCubit membership;

  String get location =>
      app.router.routerDelegate.currentConfiguration.last.matchedLocation;

  Future<void> dispose() async {
    app.dispose();
    await auth.close();
    await membership.close();
  }
}

Future<_Harness> _pump(
  WidgetTester tester, {
  List<StudentTeacher> teachers = const <StudentTeacher>[
    StudentTeacher('teacher-1', 'Ayşe Kaya'),
  ],
  _Parents? parents,
  List<ConversationSummary>? inbox,
  ApiException? inboxError,
  MembershipSnapshot? membership,
  bool loadMembership = true,
  StudentRepository? students,
}) async {
  tester.view.physicalSize = const Size(390, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final fakeAuth = registerAuditRepositories('Student');
  await injector.unregister<MessagingRepository>();
  injector.registerSingleton<MessagingRepository>(
    FakeMessagingRepository(
      inbox: inbox ?? <ConversationSummary>[_conversation('a', 2)],
      inboxError: inboxError,
    )..teachers = teachers,
  );
  await injector.unregister<ParentRepository>();
  injector.registerSingleton<ParentRepository>(
    parents ??
        _Parents(<ChildLink>[
          _link('approved', 'Approved', 'Ayşe Yılmaz'),
          _link('pending', 'Pending', 'Murat Yılmaz'),
        ]),
  );
  if (students != null) {
    await injector.unregister<StudentRepository>();
    injector.registerSingleton<StudentRepository>(students);
  }
  if (membership != null) {
    await injector.unregister<MembershipRepository>();
    injector.registerSingleton<MembershipRepository>(
      FakeMembershipRepository(snapshot: membership),
    );
  }

  final auth = AuthCubit(fakeAuth);
  await auth.restoreSession();
  final membershipCubit = MembershipCubit(injector<MembershipRepository>());
  if (loadMembership) await membershipCubit.load(role: 'Student');
  final app = AppRouter(authCubit: auth, initialLocation: '/student/profile');
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider.value(value: auth),
        BlocProvider(
          create: (_) => NotificationsCubit(injector<NotificationRepository>()),
        ),
        BlocProvider.value(value: membershipCubit),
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
  return _Harness(app, auth, membershipCubit);
}

void main() {
  tearDown(injector.reset);

  testWidgets('hedef kartı, kişiler, ayar karoları; eski bölümler yok', (
    tester,
  ) async {
    final h = await _pump(tester);

    // Hedef kartı: fikstürde hedef sınav seçilmemiş, hedef metni yok.
    expect(find.text('Hedef sınavın seçilmedi'), findsOneWidget);
    expect(find.text('Hedef sınavını ve hedefini ekle'), findsOneWidget);
    expect(find.text('Serin'), findsOneWidget);
    expect(find.text('3 gün'), findsOneWidget);
    expect(find.text('En uzun seri'), findsOneWidget);
    expect(find.text('7 gün'), findsOneWidget);
    expect(find.text('Çalıştığın gün'), findsOneWidget);
    expect(find.text('15'), findsOneWidget);
    expect(find.text('1 / 1 rozet kazandın'), findsOneWidget);

    // Kişiler: öğretmen (profil adı + branş), onaylı veli, bekleyen veli.
    expect(find.text('Zeynep Y.'), findsOneWidget);
    expect(find.text(auditSubject), findsOneWidget);
    expect(find.text('Ayşe Y.'), findsOneWidget);
    expect(find.text('Velin'), findsOneWidget);
    expect(find.text('Murat Y.'), findsOneWidget);
    expect(find.text('Onay bekliyor'), findsOneWidget);
    expect(find.text('Ekle'), findsOneWidget);
    expect(find.text('Mesajlar'), findsOneWidget);
    expect(find.text('2 yeni'), findsOneWidget);

    // Ayar karoları + çıkış.
    for (final String text in <String>[
      'Üyeliğim',
      'Ücretsiz · Plus\'a geç',
      'Bildirimler',
      'Gizlilik',
      'Hesap',
      'Çıkış yap',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }

    // Kalkanlar.
    for (final String text in <String>[
      'Toplam net',
      'Toplam çalışma',
      'Hedef ekle',
      'Ayarlar',
      'Rozetler',
      'Velim',
      'Öğretmenlerim',
    ]) {
      expect(find.text(text), findsNothing, reason: text);
    }
    expect(tester.takeException(), isNull);
    await h.dispose();
  });

  testWidgets('bekleyen veli talebi profilde onaylanır', (tester) async {
    final parents = _Parents(<ChildLink>[
      _link('pending', 'Pending', 'Murat Yılmaz'),
    ]);
    final h = await _pump(tester, parents: parents);

    await tester.tap(find.text('Murat Y.'));
    await tester.pumpAndSettle();
    expect(find.text('Murat Yılmaz velin olmak istiyor'), findsOneWidget);

    await tester.tap(find.text('Onayla'));
    await tester.pumpAndSettle();
    expect(parents.approved, <String>['pending']);
    expect(find.text('Murat Yılmaz artık velin.'), findsOneWidget);
    expect(find.text('Onay bekliyor'), findsNothing);
    expect(find.text('Velin'), findsOneWidget);
    await h.dispose();
  });

  testWidgets('bekleyen veli talebi reddedilir', (tester) async {
    final parents = _Parents(<ChildLink>[
      _link('pending', 'Pending', 'Murat Yılmaz'),
    ]);
    final h = await _pump(tester, parents: parents);

    await tester.tap(find.text('Murat Y.'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reddet'));
    await tester.pumpAndSettle();
    expect(parents.rejected, <String>['pending']);
    expect(find.text('Veli talebi reddedildi.'), findsOneWidget);
    expect(find.text('Murat Y.'), findsNothing);
    await h.dispose();
  });

  testWidgets('kimse yoksa boş durum ve iki ekleme düğmesi', (tester) async {
    final h = await _pump(
      tester,
      teachers: const <StudentTeacher>[],
      parents: _Parents(const <ChildLink>[]),
      inbox: const <ConversationSummary>[],
    );
    expect(find.text('Öğretmenin ve velin burada görünür.'), findsOneWidget);
    expect(find.text('Öğretmen ekle'), findsOneWidget);
    expect(find.text('Veli davet et'), findsOneWidget);
    expect(find.text('Ekle'), findsNothing);
    expect(find.textContaining('yeni'), findsNothing);

    await tester.tap(find.text('Öğretmen ekle'));
    await tester.pumpAndSettle();
    expect(h.location, '/student/teacher/join');
    await h.dispose();
  });

  testWidgets('yan veriler okunamazsa sayfa yine açılır', (tester) async {
    final h = await _pump(
      tester,
      parents: _Parents(const <ChildLink>[], fail: true),
      inboxError: const ApiException(message: 'Gelen kutusu yok'),
      loadMembership: false,
    );
    expect(find.text('1 / 1 rozet kazandın'), findsOneWidget);
    expect(find.text('Mesajlar'), findsOneWidget);
    expect(find.textContaining('yeni'), findsNothing);
    // Veliler okunamadı: yanlış "kimse yok" demez, kişi çizilmez; "+ Ekle"
    // kalır ki öğretmen ekleme ve veli daveti yine açılabilsin.
    expect(find.text('Öğretmenin ve velin burada görünür.'), findsNothing);
    expect(find.text('Zeynep Y.'), findsNothing);
    expect(find.text('Ekle'), findsOneWidget);
    expect(find.text('Haklarını gör'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await h.dispose();
  });

  testWidgets('Plus üyede üyelik karosu', (tester) async {
    final h = await _pump(
      tester,
      membership: const MembershipSnapshot(
        tier: kMembershipTierPremium,
        effectiveUntilUtc: null,
        planCode: null,
        subscriptionStatus: null,
        entitlement: MembershipEntitlement.free,
      ),
    );
    expect(find.text('Plus üyesin'), findsOneWidget);
    await h.dispose();
  });

  testWidgets('ekle sayfası ve çıkış onayı', (tester) async {
    final h = await _pump(tester);

    await tester.tap(find.text('Ekle'));
    await tester.pumpAndSettle();
    expect(find.text('Kimi eklemek istiyorsun?'), findsOneWidget);
    await tester.tap(find.text('Veli davet et'));
    await tester.pumpAndSettle();
    expect(h.location, '/student/parents');

    h.app.router.go('/student/profile');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Çıkış yap'));
    await tester.pumpAndSettle();
    expect(find.text('Çıkış yapılsın mı?'), findsOneWidget);
    await tester.tap(find.text('Vazgeç'));
    await tester.pumpAndSettle();
    expect(find.text('Çıkış yapılsın mı?'), findsNothing);
    expect(h.auth.state.session, isNotNull);
    await h.dispose();
  });

  testWidgets('öğretmen katılımından dönünce öğrenci kimliği yeniden çözülür', (
    tester,
  ) async {
    final students = _MergingStudents();
    final h = await _pump(
      tester,
      teachers: const <StudentTeacher>[],
      parents: _Parents(<ChildLink>[
        _link('merged-link', 'Approved', 'Ayşe Yılmaz', studentId: 'merged'),
      ]),
      inbox: const <ConversationSummary>[],
      students: students,
    );
    expect(find.text('Öğretmenin ve velin burada görünür.'), findsOneWidget);

    await tester.tap(find.text('Öğretmen ekle'));
    await tester.pumpAndSettle();
    expect(h.location, '/student/teacher/join');

    // Katılım profilleri birleştirdi: kanonik kimlik değişti.
    students.id = 'merged';
    h.app.router.pop();
    await tester.pumpAndSettle();
    expect(h.location, '/student/profile');
    expect(find.text('Ayşe Y.'), findsOneWidget);
    expect(find.text('Öğretmenin ve velin burada görünür.'), findsNothing);
    await h.dispose();
  });
}
