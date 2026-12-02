import 'dart:async';

import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/core/theme/app_theme.dart';
import 'package:egitim_ussu_mobile/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:egitim_ussu_mobile/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:egitim_ussu_mobile/features/students/domain/student_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/pages/test_entry_page.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/test_entry/test_entry_logic.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/shared/widgets/app_primary_button.dart';
import 'package:egitim_ussu_mobile/shared/widgets/state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../../../helpers/fake_auth_repository.dart';
import '../../../../helpers/fake_notification_repository.dart';

const _catalog = <SubjectCatalog>[
  SubjectCatalog(
    id: 'mat',
    studentId: 'student',
    name: 'Matematik',
    topics: [
      TopicCatalog(id: 't2', subjectId: 'mat', name: 'İntegral', orderIndex: 2),
      TopicCatalog(id: 't1', subjectId: 'mat', name: 'Türev', orderIndex: 1),
      TopicCatalog(
        id: 't3',
        subjectId: 'mat',
        name: 'Eski konu',
        orderIndex: 0,
        isActive: false,
      ),
    ],
  ),
  SubjectCatalog(id: 'fiz', studentId: 'student', name: 'Fizik', topics: []),
  SubjectCatalog(
    id: 'pas',
    studentId: 'student',
    name: 'Pasif ders',
    topics: [],
    isActive: false,
  ),
];

double _round2(double v) => (v * 100).round() / 100;

class _Study implements StudyRepository {
  _Study({this.subjectFailures = 0});

  int subjectFailures;
  final List<String> createdSubjects = <String>[];
  final List<(String, String)> addedTopics = <(String, String)>[];
  final List<Map<String, Object?>> recorded = <Map<String, Object?>>[];
  final List<Map<String, Object?>> mockExams = <Map<String, Object?>>[];
  final List<Map<String, Object?>> recentQueries = <Map<String, Object?>>[];
  final List<String?> mockListQueries = <String?>[];
  List<TestResult> recent = const <TestResult>[];
  List<MockExamSummary> previousExams = const <MockExamSummary>[];
  Completer<void>? saveGate;
  ApiException? saveError;

  @override
  Future<List<SubjectCatalog>> listSubjects(String studentId) async {
    if (subjectFailures > 0) {
      subjectFailures--;
      throw const ApiException(message: 'Dersler yüklenemedi.');
    }
    return _catalog;
  }

  @override
  Future<SubjectCatalog> createSubject(
    String studentId, {
    required String name,
    String? colorHex,
  }) async {
    createdSubjects.add(name);
    return SubjectCatalog(
      id: 'new-$name',
      studentId: studentId,
      name: name,
      topics: const <TopicCatalog>[],
    );
  }

  @override
  Future<TopicCatalog> addTopic(
    String subjectId, {
    required String name,
  }) async {
    addedTopics.add((subjectId, name));
    return TopicCatalog(
      id: 'topic-$name',
      subjectId: subjectId,
      name: name,
      orderIndex: 9,
    );
  }

  @override
  Future<TestResult> recordTest(
    String studentId, {
    required String subject,
    String? topic,
    required String testType,
    String? testName,
    required int totalQuestions,
    required int correct,
    required int wrong,
    required int blank,
    int? penaltyDivisor,
    int? durationMinutes,
    required DateTime takenOnUtc,
  }) async {
    recorded.add(<String, Object?>{
      'subject': subject,
      'topic': topic,
      'testType': testType,
      'testName': testName,
      'totalQuestions': totalQuestions,
      'correct': correct,
      'wrong': wrong,
      'blank': blank,
      'penaltyDivisor': penaltyDivisor,
      'durationMinutes': durationMinutes,
      'takenOnUtc': takenOnUtc,
    });
    final gate = saveGate;
    if (gate != null) await gate.future;
    final error = saveError;
    if (error != null) throw error;
    return TestResult(
      id: 'new',
      subject: subject,
      topic: topic,
      testName: testName,
      testType: testType,
      totalQuestions: totalQuestions,
      correct: correct,
      wrong: wrong,
      blank: blank,
      net: _round2(correct - wrong / penaltyDivisor!),
      durationMinutes: durationMinutes,
      takenOnUtc: takenOnUtc,
    );
  }

  @override
  Future<MockExamResult> createMockExam(
    String studentId, {
    required String examType,
    required DateTime takenOnUtc,
    required List<MockExamSectionInput> sections,
  }) async {
    mockExams.add(<String, Object?>{
      'examType': examType,
      'takenOnUtc': takenOnUtc,
      'sections': sections,
    });
    final error = saveError;
    if (error != null) throw error;
    final results = <TestResult>[
      for (final (i, s) in sections.indexed)
        TestResult(
          id: 'section-$i',
          subject: s.subject,
          testName: s.testName,
          testType: 'Subject',
          totalQuestions: s.totalQuestions,
          correct: s.correct,
          wrong: s.wrong,
          blank: s.blank,
          net: _round2(s.correct - s.wrong / s.penaltyDivisor),
          takenOnUtc: takenOnUtc,
        ),
    ];
    return MockExamResult(
      id: 'exam-new',
      examType: examType,
      takenOnUtc: takenOnUtc,
      totalNet: results.fold<double>(0, (a, r) => a + r.net),
      sections: results,
    );
  }

  @override
  Future<List<TestResult>> listRecentTests(
    String studentId, {
    String? subject,
    String? topic,
    int limit = 20,
  }) async {
    recentQueries.add(<String, Object?>{
      'subject': subject,
      'topic': topic,
      'limit': limit,
    });
    return recent;
  }

  @override
  Future<List<MockExamSummary>> listMockExams(
    String studentId, {
    String? examType,
    int limit = 5,
  }) async {
    mockListQueries.add(examType);
    return previousExams;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Students implements StudentRepository {
  _Students({this.targetExam = 'TYT', this.fail = false});

  final String targetExam;
  final bool fail;
  final List<String> requestedUsers = <String>[];

  @override
  Future<StudentProfile?> getByUser(String userId) async {
    requestedUsers.add(userId);
    if (fail) throw const ApiException(message: 'Profil yüklenemedi.');
    return StudentProfile(
      id: 'student',
      fullName: 'Öğrenci',
      gradeLevel: '12',
      origin: 'SelfRegistered',
      subjects: const <StudentSubjectTarget>[],
      targetExam: targetExam,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Harness {
  _Harness(this.study, this.students);
  final _Study study;
  final _Students students;
  Object? popped;
  bool closed = false;
}

TestResult _prev({
  required String id,
  required String type,
  required double net,
  String subject = 'Matematik',
  String? topic,
}) => TestResult(
  id: id,
  subject: subject,
  topic: topic,
  testType: type,
  totalQuestions: 20,
  correct: 10,
  wrong: 0,
  blank: 0,
  net: net,
  takenOnUtc: DateTime.utc(2026, 11, 1),
);

Finder _box(String id) => find.byKey(ValueKey<String>(id));

String _fieldText(WidgetTester tester, String id) => tester
    .widget<EditableText>(
      find.descendant(of: _box(id), matching: find.byType(EditableText)),
    )
    .controller
    .text;

String _textOf(WidgetTester tester, String key) =>
    tester.widget<Text>(find.byKey(ValueKey<String>(key))).data!;

Future<void> _tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).first);
  await tester.pumpAndSettle();
  await tester.tap(find.text(text).first);
  await tester.pumpAndSettle();
}

Future<void> _tapKey(WidgetTester tester, String key) async {
  await tester.ensureVisible(_box(key));
  await tester.pumpAndSettle();
  await tester.tap(_box(key));
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, String key, String text) async {
  await tester.enterText(_box(key), text);
  await tester.pump();
}

bool _saveEnabled(WidgetTester tester) =>
    tester.widget<AppPrimaryButton>(find.byType(AppPrimaryButton)).onPressed !=
    null;

Future<_Harness> _pump(
  WidgetTester tester, {
  String targetExam = 'TYT',
  bool profileFails = false,
  int subjectFailures = 0,
  String? initialSubject,
  String? initialType,
  Size size = const Size(390, 2600),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final study = _Study(subjectFailures: subjectFailures);
  final students = _Students(targetExam: targetExam, fail: profileFails);
  injector.registerSingleton<StudyRepository>(study);
  injector.registerSingleton<StudentRepository>(students);
  final harness = _Harness(study, students);
  final auth = AuthCubit(
    FakeAuthRepository(
      session: FakeAuthRepository.defaultSession(roles: ['Student']),
    ),
  );
  await auth.restoreSession();
  addTearDown(auth.close);
  final notifications = NotificationsCubit(FakeNotificationRepository());
  addTearDown(notifications.close);
  final router = GoRouter(
    routes: <RouteBase>[
      GoRoute(
        path: '/',
        builder: (context, _) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () async {
                harness.popped = await context.push<Object?>('/study/test');
                harness.closed = true;
              },
              child: const Text('aç'),
            ),
          ),
        ),
        routes: <RouteBase>[
          GoRoute(
            path: 'study/test',
            builder: (_, _) => TestEntryPage(
              studentId: 'student',
              initialSubject: initialSubject,
              initialType: initialType,
            ),
          ),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MultiBlocProvider(
      providers: [
        BlocProvider<AuthCubit>.value(value: auth),
        BlocProvider<NotificationsCubit>.value(value: notifications),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        theme: AppTheme.lightTheme,
        locale: const Locale('tr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('aç'));
  await tester.pumpAndSettle();
  return harness;
}

void main() {
  tearDown(injector.reset);

  testWidgets('varsayılan açılış: Konu testi, sayaçlar, Boş, net ve durum', (
    tester,
  ) async {
    final h = await _pump(tester);
    expect(h.students.requestedUsers, ['test-user']);
    expect(find.text('Deneme gir'), findsNothing);
    expect(
      tester.getSemantics(find.text('Konu testi')),
      isSemantics(isSelected: true),
    );
    expect(
      tester.getSemantics(find.text('Genel deneme')),
      isNot(isSemantics(isSelected: true)),
    );
    // Yalnız aktif dersler, katalog sırasıyla.
    expect(find.text('Matematik'), findsOneWidget);
    expect(find.text('Fizik'), findsOneWidget);
    expect(find.text('Pasif ders'), findsNothing);
    expect(find.text('Süre (dk)'), findsOneWidget);
    // İkon düğmeleri ve tarih alanı ekran okuyucuya dokunma eylemi verir.
    for (final label in <Pattern>[
      'Soru sayısı bir artır',
      'Yanlış bir azalt',
      RegExp('^Çözdüğün gün, '),
    ]) {
      expect(
        tester.getSemantics(find.bySemanticsLabel(label).first),
        isSemantics(isButton: true, hasTapAction: true),
        reason: '$label',
      );
    }

    await _tapText(tester, 'Matematik');
    // Aktif konular orderIndex sırasıyla; pasif konu yok.
    expect(find.text('Türev'), findsOneWidget);
    expect(find.text('İntegral'), findsOneWidget);
    expect(find.text('Eski konu'), findsNothing);
    expect(
      tester.getTopLeft(find.text('Türev')).dx,
      lessThan(tester.getTopLeft(find.text('İntegral')).dx),
    );

    await _type(tester, 'count-q', '20');
    await _type(tester, 'count-d', '15');
    await _type(tester, 'count-y', '3');
    expect(_textOf(tester, 'count-b'), '2');
    expect(_textOf(tester, 'entry-net'), '14,25');
    expect(find.text('4 yanlış 1 doğruyu götürür'), findsOneWidget);
    expect(
      _textOf(tester, 'entry-status'),
      '20 soru · 15 doğru · 3 yanlış · 2 boş',
    );
    expect(_saveEnabled(tester), isTrue);

    await _tapKey(tester, 'count-q-inc');
    expect(_fieldText(tester, 'count-q'), '21');
    await _tapKey(tester, 'count-q-dec');
    expect(_fieldText(tester, 'count-q'), '20');
    await _tapKey(tester, 'count-y-dec');
    expect(_fieldText(tester, 'count-y'), '2');
    expect(_textOf(tester, 'count-b'), '3');

    // Yalnız rakam, en çok 3 hane.
    await _type(tester, 'count-q', '12a3456');
    expect(_fieldText(tester, 'count-q'), '123');

    // Taşma: Boş "—", durum kırmızı ve Kaydet pasif.
    await _type(tester, 'count-q', '10');
    expect(_textOf(tester, 'count-b'), '—');
    expect(
      _textOf(tester, 'entry-status'),
      'Doğru ve yanlış toplamı soru sayısını geçemez.',
    );
    expect(_saveEnabled(tester), isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ders seçimi, Yeni ders ve Yeni konu katalogda oluşturulur', (
    tester,
  ) async {
    final h = await _pump(tester);
    expect(_textOf(tester, 'entry-status'), 'Dersi seç.');
    expect(_saveEnabled(tester), isFalse);

    await _tapText(tester, 'Yeni ders');
    await _type(tester, 'new-subject-field', 'Kimya');
    await _tapText(tester, 'Ekle');
    expect(h.study.createdSubjects, ['Kimya']);
    expect(
      tester.getSemantics(find.text('Kimya')),
      isSemantics(isSelected: true),
    );
    expect(_box('new-subject-field'), findsNothing);

    await _tapText(tester, 'Yeni konu');
    await _type(tester, 'new-topic-field', 'Organik');
    await _tapText(tester, 'Ekle');
    expect(h.study.addedTopics, [('new-Kimya', 'Organik')]);
    expect(
      tester.getSemantics(find.text('Organik')),
      isSemantics(isSelected: true),
    );

    // Seçili konuya tekrar dokununca seçim kalkar.
    await _tapText(tester, 'Organik');
    expect(
      tester.getSemantics(find.text('Organik')),
      isNot(isSemantics(isSelected: true)),
    );
  });

  testWidgets(
    'katalogda olmayan initialSubject seçili çip olur ve kaydedilir',
    (tester) async {
      final h = await _pump(tester, initialSubject: 'Geometri');
      expect(
        tester.getSemantics(find.text('Geometri')),
        isSemantics(isSelected: true),
      );
      // Katalogda olmayan derste "Yeni konu" yoktur.
      expect(find.text('Yeni konu'), findsNothing);
      expect(h.study.createdSubjects, isEmpty);
      await _type(tester, 'count-q', '10');
      await _type(tester, 'count-d', '8');
      await _tapText(tester, 'Kaydet');
      expect(h.study.recorded.single['subject'], 'Geometri');
      expect(h.study.recorded.single['topic'], isNull);
      expect(h.study.recorded.single['testType'], kTestTypeTopic);
    },
  );

  testWidgets('konu testi kaydı, önceki net hapı, çift dokunuş ve Tamam', (
    tester,
  ) async {
    final h = await _pump(tester);
    h.study.recent = <TestResult>[
      _prev(id: 'new', type: 'Topic', topic: 'Türev', net: 14.25),
      _prev(id: 'b1', type: 'Branch', net: 30),
      _prev(id: 's1', type: 'Subject', topic: 'Türev', net: 3),
      _prev(id: 'i1', type: 'Topic', topic: 'İntegral', net: 2),
      _prev(id: 'old', type: 'Topic', topic: 'Türev', net: 12.5),
      _prev(id: 'older', type: 'Topic', topic: 'Türev', net: 1),
    ];
    await _tapText(tester, 'Matematik');
    await _tapText(tester, 'Türev');
    await _type(tester, 'count-q', '20');
    await _type(tester, 'count-d', '15');
    await _type(tester, 'count-y', '3');

    h.study.saveGate = Completer<void>();
    await tester.ensureVisible(find.text('Kaydet'));
    await tester.pump();
    await tester.tap(find.text('Kaydet'));
    await tester.tap(find.text('Kaydet'), warnIfMissed: false);
    await tester.pump();
    expect(h.study.recorded, hasLength(1));
    h.study.saveGate!.complete();
    await tester.pumpAndSettle();

    final call = h.study.recorded.single;
    expect(call['testType'], 'Topic');
    expect(call['subject'], 'Matematik');
    expect(call['topic'], 'Türev');
    expect(call['testName'], isNull);
    expect(call['penaltyDivisor'], 4);
    expect(call['totalQuestions'], 20);
    expect(call['correct'], 15);
    expect(call['wrong'], 3);
    expect(call['blank'], 2);
    expect(call['durationMinutes'], isNull);
    expect(h.study.recentQueries.single['subject'], 'Matematik');

    expect(find.text('Test kaydedildi'), findsOneWidget);
    expect(find.text('Matematik · Türev · Konu testi'), findsOneWidget);
    expect(find.text('14,25'), findsOneWidget);
    expect(find.text('+1,75 net · önceki 12,5'), findsOneWidget);
    expect(find.text('Bugün'), findsOneWidget);
    expect(find.text('—'), findsOneWidget);

    await _tapText(tester, 'Tamam');
    expect(h.closed, isTrue);
    expect(h.popped, isTrue);
    expect(find.byType(TestEntryPage), findsNothing);
  });

  testWidgets('Genel deneme LGS: bölüm özeti, 3 yanlış kuralı, Süre yok', (
    tester,
  ) async {
    await _pump(tester, initialType: 'General', targetExam: 'LGS');
    expect(
      tester.getSemantics(find.text('Genel deneme')),
      isSemantics(isSelected: true),
    );
    expect(find.text('LGS'), findsOneWidget);
    expect(find.text('6 bölüm · 90 soru'), findsOneWidget);
    expect(find.text('90 soru · 3 yanlış 1 doğruyu götürür'), findsOneWidget);
    expect(find.text('Süre (dk)'), findsNothing);
    expect(find.text('Çözdüğün gün'), findsOneWidget);
    expect(_textOf(tester, 'entry-status'), 'Bölüm sonuçlarını gir.');
  });

  testWidgets('sınav listesi: arama, sonuçsuz arama, seçim ve değer koruma', (
    tester,
  ) async {
    await _pump(tester, initialType: 'Branch');
    expect(
      tester.getSemantics(find.text('Branş denemesi')),
      isSemantics(isSelected: true),
    );
    await _tapText(tester, 'Genel deneme');
    expect(find.text('TYT'), findsOneWidget);
    expect(find.text('4 bölüm · 120 soru'), findsOneWidget);
    await _type(tester, 'TYT-0-d', '30');
    expect(_fieldText(tester, 'TYT-0-q'), '40');

    await _tapKey(tester, 'exam-field');
    expect(find.text('Sınav ara'), findsOneWidget);
    await _type(tester, 'exam-search', 'kpss');
    await tester.pumpAndSettle();
    expect(find.text('KPSS Lisans · GY-GK'), findsOneWidget);
    expect(find.text('KPSS Önlisans'), findsOneWidget);
    expect(find.text('KPSS Ortaöğretim'), findsOneWidget);
    expect(find.text('TUS'), findsNothing);
    expect(find.text('Diğer'), findsOneWidget);

    await _type(tester, 'exam-search', 'xyz');
    await tester.pumpAndSettle();
    expect(
      find.text(
        '“xyz” listede yok. Diğer\'i seçip dersleri kendin ekleyebilirsin.',
      ),
      findsOneWidget,
    );
    expect(find.text('Diğer'), findsOneWidget);
    expect(
      find.text('Dersleri ve soru sayılarını sen belirlersin'),
      findsOneWidget,
    );

    await _type(tester, 'exam-search', '');
    await tester.pumpAndSettle();
    await _tapText(tester, 'TUS');
    expect(find.text('Sınav ara'), findsNothing);
    expect(find.text('TUS'), findsOneWidget);
    expect(find.text('2 bölüm · 200 soru'), findsOneWidget);
    expect(_fieldText(tester, 'TUS-0-q'), '100');

    await _tapKey(tester, 'exam-field');
    final tytRow = find.descendant(
      of: _box('exam-list'),
      matching: find.text('TYT'),
    );
    await tester.ensureVisible(tytRow);
    await tester.pumpAndSettle();
    await tester.tap(tytRow);
    await tester.pumpAndSettle();
    expect(find.text('Sınav ara'), findsNothing);
    expect(_fieldText(tester, 'TYT-0-d'), '30');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Diğer: ders ekle/çıkar, Götürmez ve kayıt (karşılaştırmasız)', (
    tester,
  ) async {
    final h = await _pump(tester, initialType: 'General', targetExam: 'None');
    expect(find.text('Diğer'), findsOneWidget);
    expect(
      find.text('Dersleri ve soru sayılarını sen belirle'),
      findsOneWidget,
    );
    expect(find.text('Denemedeki dersleri ekle'), findsOneWidget);
    expect(
      find.text(
        'Denemendeki dersleri seç ya da adını yaz; her birinin soru sayısını '
        'sen girersin.',
      ),
      findsOneWidget,
    );
    expect(_textOf(tester, 'entry-status'), 'Denemedeki en az bir dersi ekle.');
    expect(find.text('Fizik'), findsOneWidget);

    await _tapText(tester, 'Matematik');
    expect(find.text('Başka ders ekle'), findsOneWidget);
    expect(find.text('Bitti'), findsOneWidget);
    // Eklenen ders çiplerden düşer, satır olarak görünür.
    expect(find.text('Matematik'), findsOneWidget);
    expect(_fieldText(tester, 'OTHER-Matematik-q'), '');
    expect(
      _textOf(tester, 'entry-status'),
      'Matematik için soru sayısını gir.',
    );

    await _tapText(tester, 'Yeni ders');
    await _type(tester, 'other-new-field', 'Geometri');
    await _tapText(tester, 'Ekle');
    expect(find.text('Geometri'), findsOneWidget);
    expect(h.study.createdSubjects, isEmpty);

    // Aynı ad (harf duyarsız) ikinci kez eklenemez.
    await _tapText(tester, 'Yeni ders');
    await _type(tester, 'other-new-field', 'GEOMETRİ');
    final addButton = find.ancestor(
      of: find.text('Ekle'),
      matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
    );
    expect(tester.widget<ButtonStyleButton>(addButton.first).onPressed, isNull);
    await tester.tap(find.text('Ekle'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.text('Geometri'), findsOneWidget);

    await tester.ensureVisible(find.byTooltip('Geometri dersini çıkar'));
    await tester.tap(find.byTooltip('Geometri dersini çıkar'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Geometri dersini çıkar'), findsNothing);
    expect(_box('OTHER-Geometri-q'), findsNothing);

    await _tapText(tester, 'Bitti');
    expect(find.text('Ders ekle'), findsOneWidget);

    await _tapText(tester, 'Götürmez');
    await _type(tester, 'OTHER-Matematik-q', '20');
    await _type(tester, 'OTHER-Matematik-d', '12');
    await _type(tester, 'OTHER-Matematik-y', '5');
    expect(find.text('20 soru · Yanlışlar neti düşürmez'), findsOneWidget);
    expect(_textOf(tester, 'entry-status'), 'Toplam 20 soru · 12 net');

    await _tapText(tester, 'Kaydet');
    final call = h.study.mockExams.single;
    expect(call['examType'], 'OTHER');
    final sections = call['sections']! as List<MockExamSectionInput>;
    expect(sections, hasLength(1));
    expect(sections[0].subject, 'Matematik');
    expect(sections[0].penaltyDivisor, kNoPenaltyDivisor);
    expect(sections[0].totalQuestions, 20);
    expect(sections[0].correct, 12);
    expect(sections[0].wrong, 5);
    expect(sections[0].blank, 3);
    expect(sections[0].testName, isNull);
    expect(h.study.mockListQueries, isEmpty);

    expect(find.text('Deneme kaydedildi'), findsOneWidget);
    expect(find.text('Diğer sınav · Genel deneme'), findsOneWidget);
    expect(find.textContaining('önceki'), findsNothing);
  });

  testWidgets('Diğer × düğmesinin 44×44 alanının tamamı dokunulabilir', (
    tester,
  ) async {
    await _pump(tester, initialType: 'General', targetExam: 'None');
    await _tapText(tester, 'Matematik');
    await _tapText(tester, 'Fizik');
    expect(_box('OTHER-Matematik-q'), findsOneWidget);
    expect(_box('OTHER-Fizik-q'), findsOneWidget);

    // Sağ üst köşe (kartın iç kenarına en yakın nokta).
    final mat = find.byTooltip('Matematik dersini çıkar');
    await tester.ensureVisible(mat);
    await tester.pumpAndSettle();
    final Rect matRect = tester.getRect(mat);
    expect(matRect.width, greaterThanOrEqualTo(44));
    expect(matRect.height, greaterThanOrEqualTo(44));
    await tester.tapAt(matRect.topRight + const Offset(-2, 2));
    await tester.pumpAndSettle();
    expect(_box('OTHER-Matematik-q'), findsNothing);
    expect(_box('OTHER-Fizik-q'), findsOneWidget);

    // Sol alt köşe.
    final fiz = find.byTooltip('Fizik dersini çıkar');
    await tester.ensureVisible(fiz);
    await tester.pumpAndSettle();
    final Rect fizRect = tester.getRect(fiz);
    expect(fizRect.width, greaterThanOrEqualTo(44));
    expect(fizRect.height, greaterThanOrEqualTo(44));
    await tester.tapAt(fizRect.bottomLeft + const Offset(2, -2));
    await tester.pumpAndSettle();
    expect(_box('OTHER-Fizik-q'), findsNothing);
    expect(find.text('Denemedeki dersleri ekle'), findsOneWidget);
  });

  testWidgets('TYT kaydı, önceki deneme hapı ve Yeni sonuç gir', (
    tester,
  ) async {
    final h = await _pump(tester, initialType: 'General');
    h.study.previousExams = <MockExamSummary>[
      MockExamSummary(
        id: 'exam-new',
        examType: 'TYT',
        takenOnUtc: DateTime.utc(2026, 11, 28),
        totalNet: 76.5,
      ),
      MockExamSummary(
        id: 'old',
        examType: 'TYT',
        takenOnUtc: DateTime.utc(2026, 11, 1),
        totalNet: 72.25,
      ),
    ];
    const values = <List<String>>[
      ['32', '5'],
      ['14', '3'],
      ['24', '6'],
      ['11', '4'],
    ];
    for (final (i, v) in values.indexed) {
      await _type(tester, 'TYT-$i-d', v[0]);
      await _type(tester, 'TYT-$i-y', v[1]);
    }
    await _type(tester, 'entry-name', 'TYT Deneme 5');
    expect(_textOf(tester, 'entry-status'), 'Toplam 120 soru · 76,5 net');

    await _tapText(tester, 'Kaydet');
    final call = h.study.mockExams.single;
    expect(call['examType'], 'TYT');
    final sections = call['sections']! as List<MockExamSectionInput>;
    expect(sections.map((s) => s.subject), [
      'Türkçe',
      'Sosyal Bilimler',
      'Temel Matematik',
      'Fen Bilimleri',
    ]);
    expect(sections.every((s) => s.penaltyDivisor == 4), isTrue);
    expect(sections.every((s) => s.testName == 'TYT Deneme 5'), isTrue);
    expect(sections.map((s) => s.blank), [3, 3, 10, 5]);
    expect(h.study.mockListQueries, ['TYT']);

    expect(find.text('Deneme kaydedildi'), findsOneWidget);
    expect(find.text('TYT · TYT Deneme 5 · Genel deneme'), findsOneWidget);
    expect(find.text('76,5'), findsOneWidget);
    expect(find.text('+4,25 net · önceki 72,25'), findsOneWidget);
    expect(find.text('30,75 net'), findsOneWidget);

    await _tapText(tester, 'Yeni sonuç gir');
    expect(
      tester.getSemantics(find.text('Genel deneme')),
      isSemantics(isSelected: true),
    );
    expect(find.text('TYT'), findsOneWidget);
    expect(_fieldText(tester, 'TYT-0-q'), '40');
    expect(_fieldText(tester, 'TYT-0-d'), '');
    expect(_fieldText(tester, 'TYT-0-y'), '');
    expect(_fieldText(tester, 'entry-name'), '');
    expect(_textOf(tester, 'entry-status'), 'Bölüm sonuçlarını gir.');
  });

  testWidgets('kayıt hatası durum satırında kalır, form korunur', (
    tester,
  ) async {
    final h = await _pump(tester);
    h.study.saveError = const ApiException(message: 'Sunucu hatası');
    await _tapText(tester, 'Matematik');
    await _type(tester, 'count-q', '20');
    await _type(tester, 'count-d', '15');
    await _tapText(tester, 'Kaydet');
    expect(_textOf(tester, 'entry-status'), 'Sunucu hatası');
    expect(find.text('Test kaydedildi'), findsNothing);
    expect(_fieldText(tester, 'count-q'), '20');
    expect(_fieldText(tester, 'count-d'), '15');
    expect(_saveEnabled(tester), isTrue);
  });

  testWidgets(
    'katalog hatası ErrorStateView gösterir, Tekrar dene formu açar',
    (tester) async {
      await _pump(tester, subjectFailures: 1);
      expect(find.byType(ErrorStateView), findsOneWidget);
      expect(find.text('Dersler yüklenemedi.'), findsOneWidget);
      await tester.tap(find.text('Tekrar dene'));
      await tester.pumpAndSettle();
      expect(find.byType(ErrorStateView), findsNothing);
      expect(find.text('Konu testi'), findsOneWidget);
    },
  );

  testWidgets('profil hatasında hedef None sayılır (4 yanlış kuralı)', (
    tester,
  ) async {
    await _pump(tester, profileFails: true, initialType: 'General');
    // None → ilk sınav Diğer, ceza varsayılanı 4 yanlış.
    expect(find.text('Diğer'), findsOneWidget);
    expect(
      tester.getSemantics(find.text('4 yanlış')),
      isSemantics(isSelected: true),
    );
    await _tapText(tester, 'Konu testi');
    expect(find.text('4 yanlış 1 doğruyu götürür'), findsOneWidget);
  });

  testWidgets('dar ekran ve büyük yazıda genel deneme ve özet taşmaz', (
    tester,
  ) async {
    await _pump(
      tester,
      initialType: 'General',
      targetExam: 'LGS',
      size: const Size(320, 568),
      textScale: 1.5,
    );
    await _tapKey(tester, 'exam-field');
    await _tapText(tester, 'Diğer');
    await _tapText(tester, 'Matematik');
    await _tapText(tester, 'Yeni ders');
    await _type(tester, 'OTHER-Matematik-q', '20');
    await _type(tester, 'OTHER-Matematik-d', '10');
    await _tapKey(tester, 'kind-topic');
    await _tapText(tester, 'Matematik');
    await _type(tester, 'count-q', '20');
    await _type(tester, 'count-d', '10');
    await tester.ensureVisible(find.text('Kaydet'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kaydet'));
    await tester.pumpAndSettle();
    expect(find.text('Test kaydedildi'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
