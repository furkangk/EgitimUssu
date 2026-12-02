import 'package:egitim_ussu_mobile/core/network/cursor_page.dart';
import 'package:egitim_ussu_mobile/features/assignments/domain/assignment_contracts.dart';
import 'package:egitim_ussu_mobile/features/assignments/presentation/pages/student_assignment_detail_page.dart';
import 'package:egitim_ussu_mobile/features/assignments/presentation/pages/student_assignments_page.dart';
import 'package:egitim_ussu_mobile/features/assignments/presentation/student/assignment_teachers.dart';
import 'package:egitim_ussu_mobile/features/messaging/domain/messaging_contracts.dart';
import 'package:egitim_ussu_mobile/features/teacher_profile/domain/teacher_profile_contracts.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

/// Bugün: Perşembe 26 Kasım 2026, 15:40 (yerel).
DateTime clock() => DateTime(2026, 11, 26, 15, 40);
DateTime dueOn(int day, {int month = 11}) =>
    DateTime(2026, month, day, 23, 59).toUtc();

class _Repo implements AssignmentRepository {
  _Repo(this.items);

  List<AssignmentItem> items;
  final List<String> completed = <String>[];
  final List<(String, String)> submitted = <(String, String)>[];

  @override
  Future<List<AssignmentItem>> listByStudent(String studentId) async => items;

  @override
  Future<CursorPage<AssignmentItem>> listPage({
    String? teacherUserId,
    String? studentId,
    String? after,
    int limit = 50,
  }) async => CursorPage(items: items);

  AssignmentItem _with(String id, String status, {bool withFile = false}) {
    final old = items.firstWhere((x) => x.id == id);
    return AssignmentItem(
      id: old.id,
      title: old.title,
      description: old.description,
      teacherUserId: old.teacherUserId,
      dueDateUtc: old.dueDateUtc,
      createdOnUtc: old.createdOnUtc,
      status: status,
      submittedOnUtc: DateTime.utc(2026, 11, 26, 12, 40),
      submissionVersions: <AssignmentSubmissionVersion>[
        ...old.submissionVersions,
        AssignmentSubmissionVersion(
          number: old.submissionVersions.length + 1,
          submittedOnUtc: DateTime.utc(2026, 11, 26, 12, 40),
          fileName: withFile ? 'cozum.jpg' : null,
        ),
      ],
    );
  }

  @override
  Future<AssignmentItem> completeAssignment(String assignmentId) async {
    completed.add(assignmentId);
    return _with(assignmentId, 'Completed');
  }

  @override
  Future<AssignmentItem> submitWork(
    String assignmentId,
    String filePath,
  ) async {
    submitted.add((assignmentId, filePath));
    return _with(assignmentId, 'InProgress', withFile: true);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Messaging implements MessagingRepository {
  @override
  Future<List<StudentTeacher>> listStudentTeachers(String studentId) async =>
      const <StudentTeacher>[StudentTeacher('t1', 'Ayşe Kaya')];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Teachers implements TeacherRepository {
  @override
  Future<TeacherProfile> getProfile(String userId) async => TeacherProfile(
    id: 'p1',
    userId: userId,
    fullName: 'Ayşe Kaya',
    subject: 'Matematik',
    city: '',
    district: '',
    lessonFormat: 'Online',
    experienceYears: 5,
    educationLevel: '',
    hourlyRateAmount: 0,
    currency: 'TRY',
    availabilitySlots: const <TeacherAvailability>[],
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

AssignmentItem hw(
  String id, {
  String status = 'Pending',
  DateTime? due,
  String? feedback,
  int? score,
  List<AssignmentSubmissionVersion> versions =
      const <AssignmentSubmissionVersion>[],
}) => AssignmentItem(
  id: id,
  title: 'Ödev $id',
  description: 'Açıklama $id',
  teacherUserId: 't1',
  status: status,
  dueDateUtc: due,
  teacherFeedback: feedback,
  score: score,
  createdOnUtc: DateTime.utc(2026, 11, 20, 9),
  submissionVersions: versions,
);

Widget _app(Widget home, {double textScale = 1}) => MaterialApp(
  locale: const Locale('tr'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(
      context,
    ).copyWith(textScaler: TextScaler.linear(textScale)),
    child: child!,
  ),
  home: home,
);

Future<void> _pumpList(
  WidgetTester tester,
  _Repo repo, {
  Size size = const Size(390, 1400),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final router = GoRouter(
    routes: <RouteBase>[
      GoRoute(
        path: '/',
        builder: (_, _) => StudentAssignmentsPage(
          studentId: 's1',
          repository: repo,
          messaging: _Messaging(),
          teacherRepository: _Teachers(),
          clock: clock,
        ),
      ),
      GoRoute(
        path: '/student/assignments/:assignmentId',
        builder: (_, state) => Scaffold(
          body: Text(
            'detay:${state.pathParameters['assignmentId']}:'
            '${(state.extra as StudentAssignmentArgs?)?.item.title}',
          ),
        ),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MaterialApp.router(
      locale: const Locale('tr'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      routerConfig: router,
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _pumpDetail(
  WidgetTester tester,
  _Repo repo,
  AssignmentItem item, {
  Future<PickedSubmissionFile?> Function()? pick,
  Size size = const Size(390, 1400),
  double textScale = 1,
  Map<String, AssignmentTeacher> teachers = const <String, AssignmentTeacher>{
    't1': AssignmentTeacher(name: 'Ayşe Kaya', subject: 'Matematik'),
  },
  VoidCallback? onChat,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    _app(
      StudentAssignmentDetailPage(
        assignmentId: item.id!,
        args: StudentAssignmentArgs(
          item: item,
          studentId: 's1',
          teachers: teachers,
        ),
        repository: repo,
        clock: clock,
        pickFile: pick,
        openChat: (_, _, _) async => onChat?.call(),
      ),
      textScale: textScale,
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('Ödevlerim listesi', () {
    testWidgets('son güne göre gruplar, öğretmen satırı, Biten katlanır', (
      tester,
    ) async {
      final repo = _Repo(<AssignmentItem>[
        hw('gec', due: dueOn(25)),
        hw('yarin', due: dueOn(27)),
        hw('sonra', due: dueOn(2, month: 12)),
        hw(
          'teslim',
          status: 'InProgress',
          versions: <AssignmentSubmissionVersion>[
            AssignmentSubmissionVersion(
              number: 1,
              submittedOnUtc: DateTime.utc(2026, 11, 25, 19),
            ),
          ],
        ),
        hw('bitti', status: 'Approved', score: 85),
      ]);
      await _pumpList(tester, repo);

      for (final label in <String>[
        'Gecikti',
        'Bu hafta',
        'Sonra',
        'Öğretmende',
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(find.text('Tarihsiz'), findsNothing);
      expect(find.text('Ayşe Kaya · Matematik'), findsNWidgets(4));
      expect(find.text('1 gün geçti'), findsOneWidget);
      expect(find.text('Yarın'), findsOneWidget);
      expect(find.text('6 gün var'), findsOneWidget);

      expect(find.text('Biten ödevler'), findsOneWidget);
      expect(find.text('Ödev bitti'), findsNothing);
      await tester.tap(find.text('Biten ödevler'));
      await tester.pumpAndSettle();
      expect(find.text('Ödev bitti'), findsOneWidget);
      expect(find.text('85 puan'), findsOneWidget);
    });

    testWidgets('satır tam sayfa detayı ödevle açar', (tester) async {
      final repo = _Repo(<AssignmentItem>[hw('yarin', due: dueOn(27))]);
      await _pumpList(tester, repo);
      await tester.tap(find.text('Ödev yarin'));
      await tester.pumpAndSettle();
      expect(find.text('detay:yarin:Ödev yarin'), findsOneWidget);
    });

    testWidgets('hiç ödev yoksa boş kart', (tester) async {
      await _pumpList(tester, _Repo(<AssignmentItem>[]));
      expect(find.text('Henüz ödevin yok'), findsOneWidget);
    });
  });

  group('Ödev detayı', () {
    Finder key(String k) => find.byKey(Key(k));

    testWidgets('bekleyen ödev: ödev kartı, adım yolu, Bitirdim onaylı', (
      tester,
    ) async {
      final item = hw('a1', due: dueOn(27));
      final repo = _Repo(<AssignmentItem>[item]);
      await _pumpDetail(tester, repo, item);

      expect(find.text('Matematik'), findsOneWidget);
      expect(find.text('Ayşe Kaya'), findsOneWidget);
      expect(find.text('Açıklama a1'), findsOneWidget);
      expect(find.text('Verildi: 20 Kasım'), findsOneWidget);
      expect(key('assignment-steps'), findsOneWidget);
      expect(find.text('Teslim et'), findsOneWidget);
      expect(find.text('Yarın son gün'), findsOneWidget);
      expect(key('assignment-upload'), findsOneWidget);
      expect(key('assignment-history'), findsNothing, reason: 'teslim yok');

      await tester.tap(key('assignment-complete'));
      await tester.pumpAndSettle();
      expect(find.text('Dosya eklemeden bitirilsin mi?'), findsOneWidget);
      await tester.tap(key('assignment-confirm-back'));
      await tester.pumpAndSettle();
      expect(repo.completed, isEmpty, reason: 'Vazgeç hiçbir şey göndermez');

      await tester.tap(key('assignment-complete'));
      await tester.pumpAndSettle();
      await tester.tap(key('assignment-confirm-done'));
      await tester.pumpAndSettle();
      expect(repo.completed, <String>['a1']);
      expect(find.text('Öğretmen bakıyor'), findsNWidgets(2));
      expect(find.textContaining('Dosya eklemeden bitirdin:'), findsOneWidget);
      expect(key('assignment-complete'), findsNothing);
      expect(
        find.descendant(
          of: key('assignment-resend'),
          matching: find.text('Dosya ekle'),
        ),
        findsOneWidget,
      );
      expect(key('assignment-history'), findsOneWidget);
    });

    testWidgets('dosya seçilince ad + boyut, Teslim et ile gönderilir', (
      tester,
    ) async {
      final item = hw('a1', due: dueOn(25));
      final repo = _Repo(<AssignmentItem>[item]);
      await _pumpDetail(
        tester,
        repo,
        item,
        pick: () async => const PickedSubmissionFile(
          path: '/tmp/cozum.jpg',
          name: 'cozum.jpg',
          sizeBytes: 2516582,
        ),
      );
      expect(find.text('1 gün gecikti'), findsOneWidget);
      await tester.tap(key('assignment-upload'));
      await tester.pumpAndSettle();
      expect(find.text('cozum.jpg'), findsOneWidget);
      expect(find.text('2,4 MB · en çok 10 MB'), findsOneWidget);
      expect(find.textContaining('geç teslim'), findsOneWidget);
      expect(key('assignment-upload'), findsNothing);

      await tester.tap(key('assignment-file-submit'));
      await tester.pumpAndSettle();
      expect(repo.submitted, <(String, String)>[('a1', '/tmp/cozum.jpg')]);
      expect(find.text('Öğretmen bakıyor'), findsNWidgets(2));
      expect(find.textContaining('Teslim: '), findsOneWidget);
      expect(
        find.text('Teslim edildi. Öğretmenine bildirildi.'),
        findsOneWidget,
      );
      expect(find.text('Yeni dosya gönder'), findsOneWidget);
    });

    testWidgets('10 MB üstü dosyada Teslim et kapalı', (tester) async {
      final item = hw('a1', due: dueOn(27));
      final repo = _Repo(<AssignmentItem>[item]);
      await _pumpDetail(
        tester,
        repo,
        item,
        pick: () async => const PickedSubmissionFile(
          path: '/tmp/b.pdf',
          name: 'b.pdf',
          sizeBytes: 11 * 1024 * 1024,
        ),
      );
      await tester.tap(key('assignment-upload'));
      await tester.pumpAndSettle();
      expect(find.textContaining('10 MB\'den büyük'), findsOneWidget);
      await tester.tap(key('assignment-file-submit'));
      await tester.pumpAndSettle();
      expect(repo.submitted, isEmpty);
    });

    testWidgets('düzeltme: Düzeltme adımı, öğretmen notu, katlı Teslimlerin', (
      tester,
    ) async {
      final item = hw(
        'a2',
        status: 'ReturnedForRevision',
        due: dueOn(28),
        feedback: '3. ve 7. soruların adımlarını ekle.',
        versions: <AssignmentSubmissionVersion>[
          AssignmentSubmissionVersion(
            number: 1,
            submittedOnUtc: DateTime.utc(2026, 11, 24, 18, 10),
            fileName: 'limit_cozum.pdf',
            teacherFeedback: '3. ve 7. soruların adımlarını ekle.',
          ),
        ],
      );
      await _pumpDetail(tester, _Repo(<AssignmentItem>[item]), item);
      expect(find.text('Düzeltme istendi'), findsOneWidget);
      expect(find.text('Düzeltme'), findsOneWidget);
      expect(find.text('Ayşe Kaya düzeltme istedi'), findsOneWidget);
      expect(find.text('3. ve 7. soruların adımlarını ekle.'), findsOneWidget);
      expect(find.text('AK'), findsOneWidget);
      expect(find.text('Yeni çözüm yükle'), findsOneWidget);
      expect(key('assignment-complete'), findsNothing);

      expect(find.text('Teslimlerin'), findsOneWidget);
      expect(find.text('limit_cozum.pdf'), findsNothing, reason: 'katlı');
      await tester.tap(key('assignment-history'));
      await tester.pumpAndSettle();
      expect(find.text('limit_cozum.pdf'), findsOneWidget);
      expect(find.text('1.'), findsOneWidget);
      expect(
        find.text('3. ve 7. soruların adımlarını ekle.'),
        findsOneWidget,
        reason: 'son sürümün notu yalnız durum kartında',
      );
    });

    testWidgets('yeniden teslim edilen ödevde eski sürümün notu geçmişte', (
      tester,
    ) async {
      final item = hw(
        'a3',
        status: 'InProgress',
        versions: <AssignmentSubmissionVersion>[
          AssignmentSubmissionVersion(
            number: 1,
            submittedOnUtc: DateTime.utc(2026, 11, 24, 18, 10),
            fileName: 'v1.pdf',
            teacherFeedback: 'Adımları ekle.',
          ),
          AssignmentSubmissionVersion(
            number: 2,
            submittedOnUtc: DateTime.utc(2026, 11, 25, 18, 10),
            fileName: 'v2.pdf',
            isLate: true,
          ),
        ],
      );
      await _pumpDetail(tester, _Repo(<AssignmentItem>[item]), item);
      await tester.tap(key('assignment-history'));
      await tester.pumpAndSettle();
      expect(find.text('v2.pdf'), findsOneWidget);
      expect(find.text('v1.pdf'), findsOneWidget);
      expect(find.textContaining('Adımları ekle.'), findsOneWidget);
      expect(find.text('Geç teslim'), findsOneWidget);
    });

    testWidgets('onaylanan ödev: puan karosu, onay notu, işlem yok', (
      tester,
    ) async {
      final item = hw(
        'a8',
        status: 'Approved',
        score: 85,
        feedback: 'Çok iyi.',
        versions: <AssignmentSubmissionVersion>[
          AssignmentSubmissionVersion(
            number: 1,
            submittedOnUtc: DateTime.utc(2026, 11, 19, 17, 30),
            fileName: 'f.pdf',
          ),
        ],
      );
      await _pumpDetail(tester, _Repo(<AssignmentItem>[item]), item);
      expect(find.text('Onaylandı'), findsNWidgets(2));
      expect(find.text('85'), findsOneWidget);
      expect(find.text('puan'), findsOneWidget);
      expect(find.text('Ayşe Kaya onayladı'), findsOneWidget);
      expect(find.text('Çok iyi.'), findsOneWidget);
      expect(key('assignment-upload'), findsNothing);
      expect(key('assignment-resend'), findsNothing);
      expect(key('assignment-complete'), findsNothing);
      expect(key('assignment-message'), findsOneWidget);
    });

    testWidgets('iptal edilen ödev: adım yolu ve işlem yok, mesaj var', (
      tester,
    ) async {
      final item = hw('x', status: 'Cancelled');
      await _pumpDetail(tester, _Repo(<AssignmentItem>[item]), item);
      expect(find.text('İptal edildi'), findsOneWidget);
      expect(key('assignment-steps'), findsNothing);
      expect(key('assignment-upload'), findsNothing);
      expect(key('assignment-resend'), findsNothing);
      expect(key('assignment-message'), findsOneWidget);
    });

    testWidgets('öğretmen çözülemezse yedek ad; sürümsüz kayıtta 1. teslim', (
      tester,
    ) async {
      final item = AssignmentItem(
        id: 'eski',
        title: 'Eski ödev',
        description: '',
        teacherUserId: 't9',
        status: 'InProgress',
        submittedOnUtc: DateTime.utc(2026, 11, 23, 16),
        attachmentUrl: '/api/assignments/eski/attachment',
      );
      await _pumpDetail(
        tester,
        _Repo(<AssignmentItem>[item]),
        item,
        teachers: const <String, AssignmentTeacher>{},
      );
      expect(find.text('Öğretmenin'), findsOneWidget);
      expect(find.text('Matematik'), findsNothing);
      expect(find.text('Öğretmenin açıklama yazmadı.'), findsOneWidget);
      await tester.tap(key('assignment-history'));
      await tester.pumpAndSettle();
      expect(find.text('1. teslim'), findsOneWidget);
    });

    testWidgets(
      'ekran okuyucu: mesaj düğmesi etiketli, başlık ayrı, geçmiş başlığı satırları yutmaz',
      (tester) async {
        final semantics = tester.ensureSemantics();
        final item = hw(
          'a2',
          status: 'ReturnedForRevision',
          due: dueOn(28),
          feedback: 'Ekle.',
          versions: <AssignmentSubmissionVersion>[
            AssignmentSubmissionVersion(
              number: 1,
              submittedOnUtc: DateTime.utc(2026, 11, 24, 18, 10),
              fileName: 'limit_cozum.pdf',
            ),
          ],
        );
        await _pumpDetail(tester, _Repo(<AssignmentItem>[item]), item);

        final message = tester.getSemantics(
          find.bySemanticsLabel('Ayşe Kaya ile mesajlaş'),
        );
        expect(
          message,
          isSemantics(
            label: 'Ayşe Kaya ile mesajlaş',
            isButton: true,
            hasTapAction: true,
          ),
        );
        expect(
          tester.getSemantics(find.text('Ödev a2')),
          isSemantics(label: 'Ödev a2', isHeader: true),
        );

        await tester.tap(key('assignment-history'));
        await tester.pumpAndSettle();
        final header = tester.getSemantics(key('assignment-history'));
        expect(header.label, isNot(contains('limit_cozum.pdf')));
        expect(
          header.getSemanticsData().hasAction(SemanticsAction.tap),
          isTrue,
        );
        semantics.dispose();
      },
    );

    testWidgets('öğretmende: olmayan bildirim vaat edilmez', (tester) async {
      final item = hw(
        'a6',
        status: 'InProgress',
        versions: <AssignmentSubmissionVersion>[
          AssignmentSubmissionVersion(
            number: 1,
            submittedOnUtc: DateTime.utc(2026, 11, 25, 19, 40),
            fileName: 'p.jpg',
          ),
        ],
      );
      await _pumpDetail(tester, _Repo(<AssignmentItem>[item]), item);
      expect(find.textContaining('bildirim'), findsNothing);
      expect(
        find.textContaining('değerlendirince sonucu burada görürsün.'),
        findsOneWidget,
      );
    });

    testWidgets('mesaj düğmesi sohbeti açar', (tester) async {
      var opened = 0;
      final item = hw('a1', due: dueOn(27));
      await _pumpDetail(
        tester,
        _Repo(<AssignmentItem>[item]),
        item,
        onChat: () => opened++,
      );
      await tester.tap(key('assignment-message'));
      await tester.pumpAndSettle();
      expect(opened, 1);
    });
  });

  group('dar ekran (taşma olmamalı)', () {
    const cases = <(String, Size, double)>[
      ('360×640', Size(360, 640), 1),
      ('320×568 @1.5', Size(320, 568), 1.5),
    ];
    final revision = hw(
      'a2',
      status: 'ReturnedForRevision',
      due: dueOn(28),
      feedback:
          '3. ve 7. soruların çözüm adımlarını da ekler misin? Uzun bir geri bildirim satırı.',
      versions: <AssignmentSubmissionVersion>[
        AssignmentSubmissionVersion(
          number: 1,
          submittedOnUtc: DateTime.utc(2026, 11, 24, 18, 10),
          fileName: 'cok_uzun_bir_dosya_adi_limit_konu_tekrari_cozumleri.pdf',
          isLate: true,
        ),
      ],
    );
    for (final (name, size, scale) in cases) {
      testWidgets('$name: bekleyen ödev işlemleri + dosya paneli', (
        tester,
      ) async {
        final item = hw('a1', due: dueOn(25));
        await _pumpDetail(
          tester,
          _Repo(<AssignmentItem>[item]),
          item,
          size: size,
          textScale: scale,
          pick: () async => const PickedSubmissionFile(
            path: '/tmp/x.jpg',
            name: 'cok_uzun_bir_fotograf_adi_turev_alistirmalari_cozum.jpg',
            sizeBytes: 2516582,
          ),
        );
        expect(tester.takeException(), isNull);
        await tester.ensureVisible(find.byKey(const Key('assignment-upload')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('assignment-upload')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.ensureVisible(
          find.byKey(const Key('assignment-file-submit')),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byKey(const Key('assignment-file-submit')), findsOneWidget);
      });

      testWidgets('$name: düzeltme istenen ödev geçmişi', (tester) async {
        await _pumpDetail(
          tester,
          _Repo(<AssignmentItem>[revision]),
          revision,
          size: size,
          textScale: scale,
        );
        expect(tester.takeException(), isNull);
        await tester.scrollUntilVisible(
          find.byKey(const Key('assignment-history')),
          200,
        );
        await tester.ensureVisible(find.byKey(const Key('assignment-history')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('assignment-history')));
        await tester.pumpAndSettle();
        await tester.drag(find.byType(ListView), const Offset(0, -800));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          find.text('cok_uzun_bir_dosya_adi_limit_konu_tekrari_cozumleri.pdf'),
          findsOneWidget,
        );
      });

      testWidgets('$name: liste + açık Biten', (tester) async {
        await _pumpList(
          tester,
          _Repo(<AssignmentItem>[
            hw('gec', due: dueOn(25)),
            revision,
            hw('bitti', status: 'Approved', score: 85),
            hw('iptal', status: 'Cancelled'),
          ]),
          size: size,
          textScale: scale,
        );
        await tester.scrollUntilVisible(find.text('Biten ödevler'), 200);
        await tester.tap(find.text('Biten ödevler'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('İptal edildi'), findsOneWidget);
      });
    }
  });
}
