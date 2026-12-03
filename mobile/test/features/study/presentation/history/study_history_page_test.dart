import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/membership/domain/membership_contracts.dart';
import 'package:egitim_ussu_mobile/features/membership/presentation/cubit/membership_cubit.dart';
import 'package:egitim_ussu_mobile/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/pages/study_history_page.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/timer/timer_form_parts.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/fake_auth_repository.dart';
import '../../../../helpers/fake_membership_repository.dart';
import '../../../../helpers/fake_notification_repository.dart';
import '../../../../helpers/semantics_audit.dart';

final DateTime _now = DateTime(2026, 11, 26, 15, 40);

StudySession _s(
  String id,
  String subject,
  String? topic,
  DateTime startLocal,
  int minutes, {
  int breakMinutes = 0,
  String source = 'Stopwatch',
  String? note,
}) => StudySession(
  id: id,
  studentId: 'st',
  subject: subject,
  topic: topic,
  status: 'Completed',
  source: source,
  effectiveMinutes: minutes,
  breakMinutes: breakMinutes,
  startedAtUtc: startLocal.toUtc(),
  endedAtUtc: startLocal.add(Duration(minutes: minutes + breakMinutes)).toUtc(),
  personalNote: note,
);

TestResult _t(
  String id,
  String subject,
  String topic,
  DateTime takenLocal,
  double net, {
  int correct = 15,
  int wrong = 4,
  int blank = 1,
}) => TestResult(
  id: id,
  subject: subject,
  topic: topic,
  testType: 'Topic',
  totalQuestions: correct + wrong + blank,
  correct: correct,
  wrong: wrong,
  blank: blank,
  net: net,
  durationMinutes: 25,
  takenOnUtc: takenLocal.toUtc(),
);

void main() {
  tearDown(injector.reset);

  Future<_Repo> pump(
    WidgetTester tester, {
    bool narrow = false,
    MembershipSnapshot? membership,
  }) async {
    tester.view.physicalSize = narrow
        ? const Size(320, 4000)
        : const Size(1000, 6000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final _Repo repo = _Repo(
      sessions: <StudySession>[
        _s(
          's26a',
          'Matematik',
          'Türev',
          DateTime(2026, 11, 26, 14, 20),
          45,
          breakMinutes: 5,
          note: 'Zincir kuralı bitti.',
        ),
        _s(
          's24a',
          'Fizik',
          'Newton yasaları',
          DateTime(2026, 11, 24, 20, 15),
          25,
        ),
      ],
      tests: <TestResult>[
        _t('t9', 'Matematik', 'Türev', DateTime(2026, 11, 9, 20, 30), 11.75),
        _t('t24', 'Matematik', 'Türev', DateTime(2026, 11, 24, 21), 14),
        _t('t21', 'Kimya', 'Mol kavramı', DateTime(2026, 11, 21, 17, 10), 9.25),
      ],
    );
    injector.registerSingleton<StudyRepository>(repo);
    final AuthCubit auth = AuthCubit(
      FakeAuthRepository(
        session: FakeAuthRepository.defaultSession(roles: <String>['Student']),
      ),
    );
    await auth.restoreSession();
    addTearDown(auth.close);
    final NotificationsCubit notifications = NotificationsCubit(
      FakeNotificationRepository(),
    );
    addTearDown(notifications.close);
    MembershipCubit? membershipCubit;
    if (membership != null) {
      membershipCubit = MembershipCubit(
        FakeMembershipRepository(snapshot: membership),
      );
      addTearDown(membershipCubit.close);
      await membershipCubit.load();
    }
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: <BlocProvider<dynamic>>[
          BlocProvider<AuthCubit>.value(value: auth),
          BlocProvider<NotificationsCubit>.value(value: notifications),
          if (membershipCubit != null)
            BlocProvider<MembershipCubit>.value(value: membershipCubit),
        ],
        child: MaterialApp(
          locale: const Locale('tr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (BuildContext context, Widget? child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(narrow ? 1.5 : 1)),
            child: child!,
          ),
          home: StudyHistoryPage(studentId: 'st', clock: () => _now),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return repo;
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  testWidgets('takvim, ay toplamı ve bugünün kayıtları', (
    WidgetTester tester,
  ) async {
    await pump(tester);

    expect(find.text('Kasım 2026'), findsOneWidget);
    expect(find.text('1 sa 10 dk · 2 gün çalıştın'), findsOneWidget);
    expect(find.text('Matematik · Türev'), findsOneWidget);
    expect(find.text('14:20–15:10 · Kronometre'), findsOneWidget);
    expect(find.text('Bugün için çalışma ekle'), findsOneWidget);
    expect(find.text('Seanslar'), findsNothing);
    expect(find.text('Haftalık'), findsNothing);
    expect(find.text('Manuel seans'), findsNothing);
  });

  testWidgets('güne dokununca o günün kayıtları; boş gün mesajı', (
    WidgetTester tester,
  ) async {
    await pump(tester);

    await tapKey(tester, 'hist-day-2026-11-24');
    expect(find.text('Fizik · Newton yasaları'), findsOneWidget);
    expect(find.text('Matematik · Türev'), findsNothing);

    await tapKey(tester, 'hist-day-2026-11-23');
    expect(find.text('Bu gün çalışma kaydı yok.'), findsOneWidget);
    expect(find.text('23 Kasım için çalışma ekle'), findsOneWidget);

    // Gelecek gün seçilemez.
    await tapKey(tester, 'hist-day-2026-11-27');
    expect(find.text('23 Kasım için çalışma ekle'), findsOneWidget);
  });

  testWidgets('kart açılır, düzenle kartın içinde kaydeder', (
    WidgetTester tester,
  ) async {
    final _Repo repo = await pump(tester);

    await tapKey(tester, 'hist-session-s26a');
    expect(find.text('Mola'), findsOneWidget);
    expect(find.text('5 dk'), findsOneWidget);
    expect(find.text('Zincir kuralı bitti.'), findsOneWidget);

    await tapKey(tester, 'hist-edit');
    expect(
      find.text(
        'Gün değiştirilemez. Yanlış güne girdiysen kaydı silip doğru güne yeniden ekle.',
      ),
      findsOneWidget,
    );
    await tapKey(tester, 'hist-edit-plus');
    await tapKey(tester, 'hist-save');

    expect(repo.edits.single.$1, 's26a');
    expect(repo.edits.single.$4, 50);
    expect(find.text('Kayıt güncellendi'), findsOneWidget);
    expect(find.byKey(const Key('hist-save')), findsNothing);
    expect(find.text('50 dk'), findsWidgets);
  });

  testWidgets('gün değişince açık düzenleme formu kapanır', (
    WidgetTester tester,
  ) async {
    final _Repo repo = await pump(tester);

    await tapKey(tester, 'hist-session-s26a');
    await tapKey(tester, 'hist-edit');
    expect(find.byKey(const Key('hist-save')), findsOneWidget);

    await tapKey(tester, 'hist-day-2026-11-24');
    await tapKey(tester, 'hist-day-2026-11-26');

    expect(find.byKey(const Key('hist-save')), findsNothing);
    expect(find.text('Mola'), findsNothing);
    expect(repo.edits, isEmpty);
  });

  testWidgets(
    'açık kartta her düğme ekran okuyucuyla dokunulur; sil onay açar',
    (WidgetTester tester) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      await pump(tester);
      await tapKey(tester, 'hist-session-s26a');

      expect(untappableButtons(tester), isEmpty);
      final SemanticsNode delete = tester.getSemantics(
        find.byKey(const Key('hist-delete')),
      );
      expect(
        delete,
        isSemantics(label: 'Kaydı sil', isButton: true, hasTapAction: true),
      );
      delete.owner!.performAction(delete.id, SemanticsAction.tap);
      await tester.pumpAndSettle();
      expect(find.text('Bu kayıt silinsin mi?'), findsOneWidget);
      semantics.dispose();
    },
  );

  testWidgets('sil alttan onay ister, onaylanınca kayıt kalkar', (
    WidgetTester tester,
  ) async {
    final _Repo repo = await pump(tester);

    await tapKey(tester, 'hist-session-s26a');
    await tapKey(tester, 'hist-delete');
    expect(find.text('Bu kayıt silinsin mi?'), findsOneWidget);

    await tapKey(tester, 'hist-confirm-keep');
    expect(repo.deleted, isEmpty);

    await tapKey(tester, 'hist-delete');
    await tapKey(tester, 'hist-confirm-delete');
    expect(repo.deleted, <String>['s26a']);
    expect(find.text('Matematik · Türev'), findsNothing);
    expect(find.text('Kayıt silindi'), findsOneWidget);
  });

  testWidgets('seçili güne elle çalışma eklenir', (WidgetTester tester) async {
    final _Repo repo = await pump(tester);

    await tapKey(tester, 'hist-day-2026-11-23');
    await tapKey(tester, 'hist-add-open');
    await tester.enterText(
      find.descendant(
        of: find.byKey(const Key('hist-add-subject')),
        matching: find.byType(TextField),
      ),
      'Kimya',
    );
    await tapKey(tester, 'hist-add-submit');

    expect(repo.manual.single.$1, 'Kimya');
    expect(repo.manual.single.$3, 30);
    expect(repo.manual.single.$4, DateTime(2026, 11, 23, 12).toUtc());
    expect(find.text('30 dk eklendi'), findsOneWidget);
  });

  testWidgets(
    'testler: fark hapı, önceki net, D+Y soruyu aşınca kayıt kapalı',
    (WidgetTester tester) async {
      final _Repo repo = await pump(tester);

      await tapKey(tester, 'hist-tab-1');
      expect(find.text('+2,25 net'), findsOneWidget);
      expect(find.text('İlk sonuç'), findsNWidgets(2));
      expect(find.text('15 doğru · 4 yanlış · 1 boş'), findsNWidgets(3));
      expect(find.text('Test sonucu gir'), findsOneWidget);

      await tapKey(tester, 'hist-test-t24');
      expect(find.text('Önceki'), findsOneWidget);
      expect(find.text('11,75 net'), findsOneWidget);

      await tapKey(tester, 'hist-edit');
      await tapKey(tester, 'hist-step-correct-plus');
      expect(
        find.text('Boş: 0 · Net kaydedince yeniden hesaplanır.'),
        findsOneWidget,
      );
      await tapKey(tester, 'hist-step-correct-plus');
      expect(
        find.text('Doğru ve yanlış toplamı soru sayısını geçemez.'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<TimerPrimaryButton>(find.byKey(const Key('hist-save')))
            .onPressed,
        isNull,
      );

      await tapKey(tester, 'hist-step-correct-minus');
      await tapKey(tester, 'hist-save');
      expect(repo.testEdits.single, (20, 16, 4, 0));
      expect(find.text('Sonuç güncellendi'), findsOneWidget);
    },
  );

  testWidgets('ders hapı testleri süzer', (WidgetTester tester) async {
    await pump(tester);

    await tapKey(tester, 'hist-tab-1');
    await tapKey(tester, 'hist-subject-Kimya');

    expect(find.text('Kimya · Mol kavramı'), findsOneWidget);
    expect(find.text('Matematik · Türev'), findsNothing);
  });

  testWidgets('320 genişlik + 1,5 yazı ölçeğinde açık formlar taşmaz', (
    WidgetTester tester,
  ) async {
    await pump(tester, narrow: true);

    await tapKey(tester, 'hist-session-s26a');
    await tapKey(tester, 'hist-edit');
    await tapKey(tester, 'hist-add-open');
    expect(find.byKey(const Key('hist-add-submit')), findsOneWidget);
    await tapKey(tester, 'hist-compact');
    expect(find.text('Tüm ayı göster'), findsOneWidget);

    await tapKey(tester, 'hist-tab-1');
    await tapKey(tester, 'hist-test-t24');
    await tapKey(tester, 'hist-edit');
    expect(find.byKey(const Key('hist-step-wrong-plus')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ücretsiz üyelikte 30 günden eski ayda not çıkar', (
    WidgetTester tester,
  ) async {
    await pump(tester, membership: MembershipSnapshot.free);

    expect(find.byKey(const Key('hist-free-note')), findsNothing);
    await tapKey(tester, 'hist-prev-month');
    expect(find.text('Ekim 2026'), findsOneWidget);
    expect(find.byKey(const Key('hist-free-note')), findsOneWidget);
    expect(find.text("Plus'a geç"), findsOneWidget);
  });

  testWidgets('Premium üyelikte eski ayda not çıkmaz', (
    WidgetTester tester,
  ) async {
    await pump(
      tester,
      membership: MembershipSnapshot(
        tier: kMembershipTierPremium,
        effectiveUntilUtc: DateTime.utc(2027),
        planCode: 'student-premium-monthly',
        subscriptionStatus: 'Active',
        entitlement: const MembershipEntitlement(
          tier: kMembershipTierPremium,
          effectiveUntilUtc: null,
          maxStudents: 2147483647,
          canSeeAds: false,
          detailedAnalytics: true,
          pdfReports: true,
          richNotifications: true,
        ),
      ),
    );

    await tapKey(tester, 'hist-prev-month');
    expect(find.text('Ekim 2026'), findsOneWidget);
    expect(find.byKey(const Key('hist-free-note')), findsNothing);
  });
}

class _Repo implements StudyRepository {
  _Repo({required this.sessions, required this.tests});

  List<StudySession> sessions;
  List<TestResult> tests;
  final List<(String, String?, int, DateTime)> manual =
      <(String, String?, int, DateTime)>[];
  final List<(String, String, String?, int, String?)> edits =
      <(String, String, String?, int, String?)>[];
  final List<String> deleted = <String>[];
  final List<(int, int, int, int)> testEdits = <(int, int, int, int)>[];

  @override
  Future<List<StudySession>> listSessionsBetween(
    String studentId, {
    required DateTime fromUtc,
    required DateTime toUtc,
  }) async => sessions
      .where(
        (StudySession s) =>
            !s.startedAtUtc.isBefore(fromUtc) && s.startedAtUtc.isBefore(toUtc),
      )
      .toList();

  @override
  Future<List<TestResult>> listTests(String studentId) async =>
      List<TestResult>.of(tests);

  @override
  Future<StudySession> createManualSession(
    String studentId, {
    required String subject,
    String? topic,
    required int effectiveMinutes,
    required DateTime studiedOnUtc,
    String? personalNote,
  }) async {
    manual.add((subject, topic, effectiveMinutes, studiedOnUtc));
    final StudySession s = StudySession(
      id: 'n${manual.length}',
      studentId: studentId,
      subject: subject,
      topic: topic,
      status: 'Completed',
      source: 'Manual',
      effectiveMinutes: effectiveMinutes,
      breakMinutes: 0,
      startedAtUtc: studiedOnUtc,
    );
    sessions = <StudySession>[...sessions, s];
    return s;
  }

  @override
  Future<StudySession> editSession(
    String sessionId, {
    required String subject,
    String? topic,
    required int effectiveMinutes,
    String? personalNote,
  }) async {
    edits.add((sessionId, subject, topic, effectiveMinutes, personalNote));
    final StudySession old = sessions.firstWhere(
      (StudySession s) => s.id == sessionId,
    );
    return StudySession(
      id: old.id,
      studentId: old.studentId,
      subject: subject,
      topic: topic,
      status: old.status,
      source: old.source,
      effectiveMinutes: effectiveMinutes,
      breakMinutes: old.breakMinutes,
      startedAtUtc: old.startedAtUtc,
      endedAtUtc: old.endedAtUtc,
      personalNote: personalNote,
    );
  }

  @override
  Future<void> deleteSession(String sessionId) async {
    deleted.add(sessionId);
  }

  @override
  Future<TestResult> editTest(
    TestResult original, {
    required int totalQuestions,
    required int correct,
    required int wrong,
    required int blank,
  }) async {
    testEdits.add((totalQuestions, correct, wrong, blank));
    return TestResult(
      id: original.id,
      subject: original.subject,
      topic: original.topic,
      testType: original.testType,
      totalQuestions: totalQuestions,
      correct: correct,
      wrong: wrong,
      blank: blank,
      net: correct - wrong / 4,
      durationMinutes: original.durationMinutes,
      takenOnUtc: original.takenOnUtc,
    );
  }

  @override
  Future<void> deleteTest(String testResultId) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
