import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/history/study_history_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

StudySession _s(
  String id,
  DateTime startedLocal, {
  int minutes = 45,
  String status = 'Completed',
}) => StudySession(
  id: id,
  studentId: 'st',
  subject: 'Matematik',
  topic: 'Türev',
  status: status,
  source: 'Stopwatch',
  effectiveMinutes: minutes,
  breakMinutes: 0,
  startedAtUtc: startedLocal.toUtc(),
);

TestResult _t(String id, DateTime takenLocal) => TestResult(
  id: id,
  subject: 'Matematik',
  topic: 'Türev',
  testType: 'Topic',
  totalQuestions: 20,
  correct: 15,
  wrong: 4,
  blank: 1,
  net: 14,
  takenOnUtc: takenLocal.toUtc(),
);

void main() {
  final DateTime now = DateTime(2026, 11, 26, 15, 40);

  StudyHistoryCubit build(_Repo repo) {
    final StudyHistoryCubit cubit = StudyHistoryCubit(
      repo,
      studentId: 'st',
      clock: () => now,
    );
    addTearDown(cubit.close);
    return cubit;
  }

  test('load ay aralığını ister ve yalnız Completed tutar', () async {
    final _Repo repo = _Repo(
      sessions: <StudySession>[
        _s('a', DateTime(2026, 11, 26, 14, 20)),
        _s('run', DateTime(2026, 11, 26, 15), status: 'Running'),
      ],
    );
    final StudyHistoryCubit cubit = build(repo);

    await cubit.load();

    expect(repo.ranges.single, (
      DateTime(2026, 11).toUtc(),
      DateTime(2026, 12).toUtc(),
    ));
    expect(cubit.state.sessions.map((StudySession s) => s.id), <String>['a']);
    expect(cubit.state.sessionsStatus, HistoryLoad.ready);
    expect(cubit.state.testsStatus, HistoryLoad.ready);
    expect(cubit.state.month, DateTime(2026, 11));
    expect(cubit.state.selectedDay, DateTime(2026, 11, 26));
    expect(cubit.state.canGoNext, isFalse);
    expect(cubit.state.canGoPrevious, isTrue);
  });

  test('seans hatası testleri etkilemez', () async {
    final _Repo repo = _Repo(
      sessionsError: const ApiException(message: 'olmadı'),
      tests: <TestResult>[_t('t', DateTime(2026, 11, 24, 21))],
    );
    final StudyHistoryCubit cubit = build(repo);

    await cubit.load();

    expect(cubit.state.sessionsStatus, HistoryLoad.failure);
    expect(cubit.state.sessionsError, 'olmadı');
    expect(cubit.state.testsStatus, HistoryLoad.ready);
    expect(cubit.state.tests, hasLength(1));
  });

  test('önceki aya geçer (seçili ayın son günü), sonra geri döner', () async {
    final _Repo repo = _Repo();
    final StudyHistoryCubit cubit = build(repo);
    await cubit.load();

    await cubit.showPreviousMonth();
    expect(cubit.state.month, DateTime(2026, 10));
    expect(cubit.state.selectedDay, DateTime(2026, 10, 31));
    expect(cubit.state.canGoNext, isTrue);
    expect(repo.ranges.last, (
      DateTime(2026, 10).toUtc(),
      DateTime(2026, 11).toUtc(),
    ));

    await cubit.showNextMonth();
    expect(cubit.state.month, DateTime(2026, 11));
    expect(cubit.state.selectedDay, DateTime(2026, 11, 26));
    expect(cubit.state.canGoNext, isFalse);
  });

  test('en çok 23 ay geriye gidilir', () async {
    final StudyHistoryCubit cubit = build(_Repo());
    await cubit.load();
    for (int i = 0; i < 30; i++) {
      await cubit.showPreviousMonth();
    }
    expect(cubit.state.month, DateTime(2024, 12));
    expect(cubit.state.canGoPrevious, isFalse);
  });

  test('selectDay gelecek günü yok sayar', () async {
    final StudyHistoryCubit cubit = build(_Repo());
    await cubit.load();

    cubit.selectDay(DateTime(2026, 11, 24));
    expect(cubit.state.selectedDay, DateTime(2026, 11, 24));
    cubit.selectDay(DateTime(2026, 11, 27));
    expect(cubit.state.selectedDay, DateTime(2026, 11, 24));
  });

  test(
    'addManual geçmiş güne yerel öğlen, bugüne şimdiki an gönderir',
    () async {
      final _Repo repo = _Repo();
      final StudyHistoryCubit cubit = build(repo);
      await cubit.load();

      cubit.selectDay(DateTime(2026, 11, 24));
      expect(
        await cubit.addManual(subject: ' Kimya ', topic: ' ', minutes: 30),
        isNull,
      );
      expect(repo.manual.last.$1, 'Kimya');
      expect(repo.manual.last.$2, isNull);
      expect(repo.manual.last.$4, DateTime(2026, 11, 24, 12).toUtc());

      cubit.selectDay(DateTime(2026, 11, 26));
      await cubit.addManual(subject: 'Fizik', minutes: 25);
      expect(repo.manual.last.$4, now.toUtc());
      expect(repo.ranges, hasLength(3));
    },
  );

  test('addManual boş ders ya da sıfır süreyi reddeder', () async {
    final _Repo repo = _Repo();
    final StudyHistoryCubit cubit = build(repo);
    await cubit.load();

    expect(await cubit.addManual(subject: ' ', minutes: 30), isNotNull);
    expect(await cubit.addManual(subject: 'Fizik', minutes: 0), isNotNull);
    expect(repo.manual, isEmpty);
  });

  test('editSession listede yerinde değiştirir', () async {
    final _Repo repo = _Repo(
      sessions: <StudySession>[_s('a', DateTime(2026, 11, 26, 14, 20))],
    );
    final StudyHistoryCubit cubit = build(repo);
    await cubit.load();

    final String? error = await cubit.editSession(
      cubit.state.sessions.single,
      subject: 'Fizik',
      topic: '',
      minutes: 50,
      note: ' not ',
    );

    expect(error, isNull);
    expect(repo.edits.single, ('a', 'Fizik', null, 50, 'not'));
    expect(cubit.state.sessions.single.subject, 'Fizik');
    expect(cubit.state.sessions.single.effectiveMinutes, 50);
  });

  test(
    '5 dk altındaki seansın notu düzenlenebilir (sunucu kuralı > 0)',
    () async {
      final _Repo repo = _Repo(
        sessions: <StudySession>[
          _s('kisa', DateTime(2026, 11, 26, 9), minutes: 3),
        ],
      );
      final StudyHistoryCubit cubit = build(repo);
      await cubit.load();

      final String? error = await cubit.editSession(
        cubit.state.sessions.single,
        subject: 'Matematik',
        topic: 'Türev',
        minutes: 3,
        note: 'kısa tekrar',
      );

      expect(error, isNull);
      expect(repo.edits.single, (
        'kisa',
        'Matematik',
        'Türev',
        3,
        'kısa tekrar',
      ));
      expect(
        await cubit.editSession(
          cubit.state.sessions.single,
          subject: 'Matematik',
          minutes: 0,
        ),
        isNotNull,
      );
    },
  );

  test('deleteSession API hatasında listeyi korur ve mesajı döner', () async {
    final _Repo repo = _Repo(
      sessions: <StudySession>[_s('a', DateTime(2026, 11, 26, 14, 20))],
      deleteError: const ApiException(message: 'yok'),
    );
    final StudyHistoryCubit cubit = build(repo);
    await cubit.load();

    expect(await cubit.deleteSession(cubit.state.sessions.single), 'yok');
    expect(cubit.state.sessions, hasLength(1));
  });

  test('deleteSession başarıda listeden çıkarır', () async {
    final _Repo repo = _Repo(
      sessions: <StudySession>[_s('a', DateTime(2026, 11, 26, 14, 20))],
    );
    final StudyHistoryCubit cubit = build(repo);
    await cubit.load();

    expect(await cubit.deleteSession(cubit.state.sessions.single), isNull);
    expect(repo.deleted, <String>['a']);
    expect(cubit.state.sessions, isEmpty);
  });

  test('editTest boşu hesaplar ve sonucu yerine koyar', () async {
    final _Repo repo = _Repo(
      tests: <TestResult>[_t('t', DateTime(2026, 11, 24, 21))],
    );
    final StudyHistoryCubit cubit = build(repo);
    await cubit.load();

    expect(
      await cubit.editTest(
        cubit.state.tests.single,
        total: 20,
        correct: 16,
        wrong: 3,
      ),
      isNull,
    );
    expect(repo.testEdits.single, (20, 16, 3, 1));
    expect(cubit.state.tests.single.correct, 16);
    expect(cubit.state.tests.single.net, 15.25);
  });

  test('editTest D+Y soru sayısını aşarsa istek gitmez', () async {
    final _Repo repo = _Repo(
      tests: <TestResult>[_t('t', DateTime(2026, 11, 24, 21))],
    );
    final StudyHistoryCubit cubit = build(repo);
    await cubit.load();

    expect(
      await cubit.editTest(
        cubit.state.tests.single,
        total: 10,
        correct: 8,
        wrong: 3,
      ),
      isNotNull,
    );
    expect(repo.testEdits, isEmpty);
  });

  test('testler takenOn azalan sıralanır, deleteTest çıkarır', () async {
    final _Repo repo = _Repo(
      tests: <TestResult>[
        _t('eski', DateTime(2026, 11, 9, 20)),
        _t('yeni', DateTime(2026, 11, 25, 17)),
      ],
    );
    final StudyHistoryCubit cubit = build(repo);
    await cubit.load();

    expect(cubit.state.tests.map((TestResult t) => t.id), <String>[
      'yeni',
      'eski',
    ]);
    expect(await cubit.deleteTest(cubit.state.tests.first), isNull);
    expect(cubit.state.tests.map((TestResult t) => t.id), <String>['eski']);
  });
}

class _Repo implements StudyRepository {
  _Repo({
    List<StudySession>? sessions,
    List<TestResult>? tests,
    this.sessionsError,
    this.deleteError,
  }) : sessions = sessions ?? <StudySession>[],
       tests = tests ?? <TestResult>[];

  final List<StudySession> sessions;
  final List<TestResult> tests;
  final Object? sessionsError;
  final Object? deleteError;

  final List<(DateTime, DateTime)> ranges = <(DateTime, DateTime)>[];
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
  }) async {
    ranges.add((fromUtc, toUtc));
    if (sessionsError != null) throw sessionsError!;
    return List<StudySession>.of(sessions);
  }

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
    return StudySession(
      id: 'n${manual.length}',
      studentId: studentId,
      subject: subject,
      status: 'Completed',
      source: 'Manual',
      effectiveMinutes: effectiveMinutes,
      breakMinutes: 0,
      startedAtUtc: studiedOnUtc,
    );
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
    if (deleteError != null) throw deleteError!;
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
      takenOnUtc: original.takenOnUtc,
    );
  }

  @override
  Future<void> deleteTest(String testResultId) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
