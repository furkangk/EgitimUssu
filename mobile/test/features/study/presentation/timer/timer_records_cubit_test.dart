import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/timer/timer_records_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

StudySession _session(
  String id, {
  required DateTime startedAtUtc,
  String status = 'Completed',
  String source = 'Stopwatch',
  String subject = 'Matematik',
}) => StudySession(
  id: id,
  studentId: 'student',
  subject: subject,
  status: status,
  source: source,
  effectiveMinutes: 30,
  breakMinutes: 0,
  startedAtUtc: startedAtUtc,
);

void main() {
  final DateTime base = DateTime.utc(2026, 11, 26, 9);
  // Yerel 26 Kasım 09:00 — sabit saat (gelecek tarih / bugün kuralı için).
  final DateTime fixedNow = DateTime(2026, 11, 26, 9);

  test(
    'load Running/Paused (ve iptal edilmiş) seansları dışlar, en yeni 10',
    () async {
      final repo = _Repo(
        sessions: <StudySession>[
          _session('run', startedAtUtc: base, status: 'Running'),
          _session('pause', startedAtUtc: base, status: 'Paused'),
          _session('gone', startedAtUtc: base, status: 'Discarded'),
          for (int i = 0; i < 12; i++)
            _session(
              'c$i',
              startedAtUtc: base.subtract(Duration(hours: i + 1)),
            ),
        ]..shuffle(),
      );
      final cubit = TimerRecordsCubit(repo);
      addTearDown(cubit.close);

      await cubit.load('student');

      expect(cubit.state.status, TimerRecordsStatus.ready);
      expect(cubit.state.items, hasLength(10));
      expect(cubit.state.items.map((StudySession s) => s.id), <String>[
        'c0',
        'c1',
        'c2',
        'c3',
        'c4',
        'c5',
        'c6',
        'c7',
        'c8',
        'c9',
      ]);
      expect(
        cubit.state.items.where((StudySession s) => s.status != 'Completed'),
        isEmpty,
      );
    },
  );

  test('load hatası → failure + error', () async {
    final repo = _Repo(listError: const ApiException(message: 'yok'));
    final cubit = TimerRecordsCubit(repo);
    addTearDown(cubit.close);

    await cubit.load('student');

    expect(cubit.state.status, TimerRecordsStatus.failure);
    expect(cubit.state.error, 'yok');
  });

  test(
    'addManual(minutes: 30) createManualSession(30) çağırır ve yeniden yükler',
    () async {
      final repo = _Repo(
        sessions: <StudySession>[_session('a', startedAtUtc: base)],
      );
      final cubit = TimerRecordsCubit(repo, clock: () => fixedNow);
      addTearDown(cubit.close);
      await cubit.load('student');
      final int loadsBefore = repo.listCalls;

      final bool ok = await cubit.addManual(
        studentId: 'student',
        subject: ' Fizik ',
        topic: 'Hareket',
        day: DateTime(2026, 11, 25),
        minutes: 30,
      );

      expect(ok, isTrue);
      expect(repo.manualCalls, hasLength(1));
      final _ManualCall call = repo.manualCalls.single;
      expect(call.studentId, 'student');
      expect(call.subject, 'Fizik');
      expect(call.topic, 'Hareket');
      expect(call.effectiveMinutes, 30);
      expect(repo.listCalls, loadsBefore + 1);
      expect(cubit.state.error, isNull);
    },
  );

  test(
    'geçmiş gün yerel öğlen olarak gönderilir (UTC+ gün kayması yok)',
    () async {
      final repo = _Repo();
      final cubit = TimerRecordsCubit(repo, clock: () => fixedNow);
      addTearDown(cubit.close);

      await cubit.addManual(
        studentId: 'student',
        subject: 'Fizik',
        day: DateTime(2026, 11, 25),
        minutes: 15,
      );

      final DateTime sent = repo.manualCalls.single.studiedOnUtc;
      expect(sent.isUtc, isTrue);
      expect(sent, DateTime(2026, 11, 25, 12).toUtc());
      final DateTime local = sent.toLocal();
      expect(<int>[local.year, local.month, local.day], <int>[2026, 11, 25]);
    },
  );

  test(
    'bugün seçilirse şimdiki an gönderilir (öğlenden önce de gelecek değil)',
    () async {
      final repo = _Repo();
      final cubit = TimerRecordsCubit(repo, clock: () => fixedNow);
      addTearDown(cubit.close);

      await cubit.addManual(
        studentId: 'student',
        subject: 'Fizik',
        day: DateTime(2026, 11, 26),
        minutes: 15,
      );

      expect(repo.manualCalls.single.studiedOnUtc, fixedNow.toUtc());
    },
  );

  test(
    'gelecek gün, boş ders ya da süre ≤ 0 → false, repo çağrılmaz',
    () async {
      final repo = _Repo();
      final cubit = TimerRecordsCubit(repo, clock: () => fixedNow);
      addTearDown(cubit.close);

      expect(
        await cubit.addManual(
          studentId: 'student',
          subject: 'Fizik',
          day: DateTime(2026, 11, 27),
          minutes: 15,
        ),
        isFalse,
      );
      expect(
        await cubit.addManual(
          studentId: 'student',
          subject: '  ',
          day: DateTime(2026, 11, 25),
          minutes: 15,
        ),
        isFalse,
      );
      expect(
        await cubit.addManual(
          studentId: 'student',
          subject: 'Fizik',
          day: DateTime(2026, 11, 25),
          minutes: 0,
        ),
        isFalse,
      );
      expect(repo.manualCalls, isEmpty);
    },
  );

  test('repo hatası → false + error', () async {
    final repo = _Repo(
      manualError: const ApiException(message: 'kaydedilemedi'),
    );
    final cubit = TimerRecordsCubit(repo, clock: () => fixedNow);
    addTearDown(cubit.close);

    final bool ok = await cubit.addManual(
      studentId: 'student',
      subject: 'Fizik',
      day: DateTime(2026, 11, 25),
      minutes: 30,
    );

    expect(ok, isFalse);
    expect(cubit.state.error, 'kaydedilemedi');
  });

  test(
    'API dışı hata ham metin değil yerelleştirilmiş yedek gösterir',
    () async {
      final repo = _Repo(
        listError: StateError('ham hata'),
        manualError: StateError('ham hata'),
      );
      final cubit = TimerRecordsCubit(repo, clock: () => fixedNow);
      addTearDown(cubit.close);

      await cubit.load('student');
      expect(cubit.state.error, 'Kayıtlar alınamadı.');

      final bool ok = await cubit.addManual(
        studentId: 'student',
        subject: 'Fizik',
        day: DateTime(2026, 11, 25),
        minutes: 30,
      );
      expect(ok, isFalse);
      expect(cubit.state.error, 'Çalışma eklenemedi. Tekrar dene.');
      expect(cubit.state.error, isNot(contains('ham hata')));
    },
  );
}

class _ManualCall {
  const _ManualCall({
    required this.studentId,
    required this.subject,
    required this.topic,
    required this.effectiveMinutes,
    required this.studiedOnUtc,
  });

  final String studentId;
  final String subject;
  final String? topic;
  final int effectiveMinutes;
  final DateTime studiedOnUtc;
}

class _Repo implements StudyRepository {
  _Repo({
    this.sessions = const <StudySession>[],
    this.listError,
    this.manualError,
  });

  final List<StudySession> sessions;
  final Object? listError;
  final Object? manualError;
  int listCalls = 0;
  final List<_ManualCall> manualCalls = <_ManualCall>[];

  @override
  Future<List<StudySession>> listSessions(String studentId) async {
    listCalls++;
    if (listError != null) throw listError!;
    return sessions;
  }

  @override
  Future<StudySession> createManualSession(
    String studentId, {
    required String subject,
    String? topic,
    required int effectiveMinutes,
    required DateTime studiedOnUtc,
    String? personalNote,
  }) async {
    if (manualError != null) throw manualError!;
    manualCalls.add(
      _ManualCall(
        studentId: studentId,
        subject: subject,
        topic: topic,
        effectiveMinutes: effectiveMinutes,
        studiedOnUtc: studiedOnUtc,
      ),
    );
    return _session('m', startedAtUtc: studiedOnUtc, source: 'Manual');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
