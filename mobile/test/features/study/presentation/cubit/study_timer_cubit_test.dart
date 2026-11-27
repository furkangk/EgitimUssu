import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/cubit/study_timer_cubit.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  test(
    'hedef süre seansla saklanır; yeni cubit restore ile geri okur',
    () async {
      final _Repo repo = _Repo();
      final StudyTimerCubit first = StudyTimerCubit(studyRepository: repo);
      await first.start('student', 'Matematik', 'Türev', targetMinutes: 45);
      expect(first.state.targetMinutes, 45);
      await first.close();

      final SharedPreferences prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('krono_target_s1'), 45);

      final StudyTimerCubit second = StudyTimerCubit(studyRepository: repo);
      await second.restore('student');
      expect(second.state.session?.id, 's1');
      expect(second.state.targetMinutes, 45);
      await second.close();
    },
  );

  test('saklı hedef yoksa restore hedefi boş bırakır', () async {
    final _Repo repo = _Repo()..active = _session('Running');
    final StudyTimerCubit cubit = StudyTimerCubit(studyRepository: repo);
    await cubit.restore('student');
    expect(cubit.state.session?.id, 's1');
    expect(cubit.state.targetMinutes, isNull);
    await cubit.close();
  });

  test('complete saklı hedefi siler', () async {
    final _Repo repo = _Repo();
    final StudyTimerCubit cubit = StudyTimerCubit(studyRepository: repo);
    await cubit.start('student', 'Matematik', null, targetMinutes: 30);
    await cubit.complete();
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey('krono_target_s1'), isFalse);
    // Özet, kapanana kadar hedefi gösterebilsin diye durumda kalır.
    expect(cubit.state.targetMinutes, 30);
    expect(cubit.state.completedSummary?.id, 's1');
    await cubit.close();
  });

  test('discard saklı hedefi siler', () async {
    final _Repo repo = _Repo();
    final StudyTimerCubit cubit = StudyTimerCubit(studyRepository: repo);
    await cubit.start('student', 'Matematik', null, targetMinutes: 30);
    await cubit.discard();
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey('krono_target_s1'), isFalse);
    expect(cubit.state.targetMinutes, isNull);
    expect(repo.discarded, 1);
    await cubit.close();
  });
  for (final String action in <String>['complete', 'discard']) {
    test('başarısız $action: seans sürer, sayaç saymaya devam eder', () {
      fakeAsync((FakeAsync async) {
        final _Repo repo = _Repo()
          ..failComplete = action == 'complete'
          ..failDiscard = action == 'discard';
        final DateTime base = DateTime.utc(2026, 11, 27, 9);
        final StudyTimerCubit cubit = StudyTimerCubit(
          studyRepository: repo,
          clock: () => base.add(async.elapsed),
        );
        cubit.start('student', 'Matematik', null, targetMinutes: 30);
        async.flushMicrotasks();
        async.elapse(const Duration(seconds: 3));
        expect(cubit.state.elapsedSeconds, 3);

        if (action == 'complete') {
          cubit.complete();
        } else {
          cubit.discard();
        }
        async.flushMicrotasks();
        expect(cubit.state.errorMessage, 'Sunucu hatası');
        expect(cubit.state.isBusy, isFalse);
        expect(cubit.state.hasActive, isTrue);
        expect(cubit.state.completedSummary, isNull);

        final int before = cubit.state.elapsedSeconds;
        async.elapse(const Duration(seconds: 4));
        expect(cubit.state.elapsedSeconds, before + 4);
        cubit.close();
        async.flushMicrotasks();
      });
    });
  }
  group('kilit ekranı sonrası (uygulama ön plana dönünce) eşitleme', () {
    test(
      'çalışırken: kilitte geçen süre net süreye eklenir, hedef korunur',
      () {
        fakeAsync((FakeAsync async) {
          DateTime now = DateTime.utc(2026, 11, 27, 9);
          final StudyTimerCubit cubit = StudyTimerCubit(
            studyRepository: _Repo(),
            clock: () => now,
          );
          cubit.start('student', 'Matematik', null, targetMinutes: 45);
          async.flushMicrotasks();
          for (int i = 0; i < 5; i++) {
            now = now.add(const Duration(seconds: 1));
            async.elapse(const Duration(seconds: 1));
          }
          expect(cubit.state.elapsedSeconds, 5);

          // Telefon kilitli: zamanlayıcı hiç tetiklenmez, saat 10 dk ilerler.
          now = now.add(const Duration(minutes: 10));
          TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged(
            AppLifecycleState.paused,
          );
          TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged(
            AppLifecycleState.resumed,
          );
          expect(cubit.state.elapsedSeconds, 605);
          expect(cubit.state.targetMinutes, 45);
          expect(cubit.state.breakSeconds, 0);

          // Sonraki tikler normal saymaya devam eder (çift sayım yok).
          now = now.add(const Duration(seconds: 1));
          async.elapse(const Duration(seconds: 1));
          expect(cubit.state.elapsedSeconds, 606);
          cubit.close();
          async.flushMicrotasks();
        });
      },
    );

    test('moladayken: kilitte geçen süre mola süresine eklenir', () {
      fakeAsync((FakeAsync async) {
        DateTime now = DateTime.utc(2026, 11, 27, 9);
        final StudyTimerCubit cubit = StudyTimerCubit(
          studyRepository: _Repo(),
          clock: () => now,
        );
        cubit.start('student', 'Matematik', null);
        async.flushMicrotasks();
        cubit.pause();
        async.flushMicrotasks();
        expect(cubit.state.session?.isPaused, isTrue);

        now = now.add(const Duration(minutes: 3));
        TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged(
          AppLifecycleState.paused,
        );
        TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        expect(cubit.state.breakSeconds, 180);
        expect(cubit.state.elapsedSeconds, 0);
        cubit.close();
        async.flushMicrotasks();
      });
    });

    test('kapanmış cubit ön plana dönüşte durum yaymaz', () async {
      DateTime now = DateTime.utc(2026, 11, 27, 9);
      final StudyTimerCubit cubit = StudyTimerCubit(
        studyRepository: _Repo(),
        clock: () => now,
      );
      await cubit.start('student', 'Matematik', null);
      await cubit.close();
      now = now.add(const Duration(minutes: 5));
      TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged(
        AppLifecycleState.paused,
      );
      TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged(
        AppLifecycleState.resumed,
      );
      expect(cubit.state.elapsedSeconds, 0);
    });
  });
}

StudySession _session(String status) => StudySession(
  id: 's1',
  studentId: 'student',
  subject: 'Matematik',
  topic: 'Türev',
  status: status,
  source: 'Stopwatch',
  effectiveMinutes: 0,
  breakMinutes: 0,
  startedAtUtc: DateTime.now().toUtc(),
);

class _Repo implements StudyRepository {
  StudySession? active;
  int discarded = 0;
  bool failComplete = false;
  bool failDiscard = false;

  @override
  Future<List<StudySession>> listSessions(String studentId) async =>
      <StudySession>[?active];

  @override
  Future<StudySession> startSession(
    String studentId, {
    required String subject,
    String? topic,
    String? lessonId,
    String? subjectId,
    String? topicId,
  }) async => active = _session('Running');

  @override
  Future<StudySession> pauseSession(String sessionId) async =>
      active = _session('Paused');

  @override
  Future<StudySession> completeSession(
    String sessionId, {
    String? personalNote,
  }) async {
    if (failComplete) throw const ApiException(message: 'Sunucu hatası');
    active = null;
    return _session('Completed');
  }

  @override
  Future<void> discardSession(String sessionId) async {
    if (failDiscard) throw const ApiException(message: 'Sunucu hatası');
    discarded++;
    active = null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
