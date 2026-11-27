import 'dart:async';

import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/cubit/study_timer_state.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Kronometre. Her tik en az 1 sn sayar; ayrıca ticker başladığından beri geçen
/// gerçek (duvar saati) süre sayılandan fazlaysa fark eklenir. Böylece telefon
/// kilitliyken (zamanlayıcı tetiklenmezken) geçen süre, uygulama ön plana
/// dönünce kadrana, kalan süreye ve özete eksiksiz yansır.
class StudyTimerCubit extends Cubit<StudyTimerState>
    with WidgetsBindingObserver {
  StudyTimerCubit({
    required StudyRepository studyRepository,
    DateTime Function()? clock,
  }) : _studyRepository = studyRepository,
       _clock = clock ?? DateTime.now,
       super(const StudyTimerState()) {
    WidgetsBinding.instance.addObserver(this);
  }

  final StudyRepository _studyRepository;
  final DateTime Function() _clock;

  /// Ticker'ın başladığı anın duvar saati değeri (ticker durunca null) ve o
  /// andan beri sayaca işlenen toplam saniye (net + mola).
  DateTime? _tickAnchor;
  int _countedSeconds = 0;
  Timer? _ticker;

  factory StudyTimerCubit.create() =>
      StudyTimerCubit(studyRepository: injector<StudyRepository>());

  /// Sayfa açılışında devam eden (Running/Paused) seansı geri yükler.
  Future<void> restore(String studentId) async {
    try {
      final sessions = await _studyRepository.listSessions(studentId);
      final active = sessions.where((s) => s.isActive).toList();
      if (active.isEmpty || isClosed) return;
      final session = active.first;
      // Hedef sunucuda tutulmaz; seans kimliğiyle cihazda saklanır.
      final targetMinutes = await _readTarget(session.id);
      if (isClosed) return;
      final elapsed =
          session.effectiveMinutes * 60 +
          (session.isRunning
              ? DateTime.now()
                    .toUtc()
                    .difference(session.startedAtUtc)
                    .inSeconds
              : 0);
      emit(
        state.copyWith(
          session: session,
          elapsedSeconds: elapsed.clamp(0, 1 << 30),
          breakSeconds: session.breakMinutes * 60,
          targetMinutes: targetMinutes,
        ),
      );
      if (session.isActive) _startTicker();
    } on ApiException {
      // sessizce geç — kullanıcı yeni seans başlatabilir
    }
  }

  Future<void> start(
    String studentId,
    String subject,
    String? topic, {
    String? lessonId,
    String? subjectId,
    String? topicId,
    int? targetMinutes,
  }) async {
    if (state.isBusy) return;
    emit(state.copyWith(isBusy: true, clearError: true, clearSummary: true));
    try {
      final session = await _studyRepository.startSession(
        studentId,
        subject: subject,
        topic: topic,
        lessonId: lessonId,
        subjectId: subjectId,
        topicId: topicId,
      );
      emit(
        state.copyWith(
          session: session,
          isBusy: false,
          elapsedSeconds: 0,
          breakSeconds: 0,
          breakCount: 0,
          targetMinutes: targetMinutes,
          clearTargetMinutes: targetMinutes == null,
        ),
      );
      _startTicker();
      // Görünüm beklemesin: önce durum, sonra cihazda saklama.
      if (targetMinutes != null) await _writeTarget(session.id, targetMinutes);
    } on ApiException catch (e) {
      emit(state.copyWith(isBusy: false, errorMessage: e.message));
    }
  }

  Future<void> pause() async {
    final id = state.session?.id;
    if (id == null || state.isBusy) return;
    // Molayı hemen say — ticker durum değişince mola süresini işlemeye başlar.
    emit(
      state.copyWith(
        isBusy: true,
        clearError: true,
        breakCount: state.breakCount + 1,
      ),
    );
    try {
      final session = await _studyRepository.pauseSession(id);
      emit(state.copyWith(session: session, isBusy: false));
    } on ApiException catch (e) {
      // Başarısızsa mola sayısını geri al.
      emit(
        state.copyWith(
          isBusy: false,
          errorMessage: e.message,
          breakCount: state.breakCount - 1,
        ),
      );
    }
  }

  Future<void> resume() async {
    final id = state.session?.id;
    if (id == null || state.isBusy) return;
    emit(state.copyWith(isBusy: true, clearError: true));
    try {
      final session = await _studyRepository.resumeSession(id);
      emit(state.copyWith(session: session, isBusy: false));
      _startTicker();
    } on ApiException catch (e) {
      emit(state.copyWith(isBusy: false, errorMessage: e.message));
    }
  }

  Future<void> complete({String? note}) async {
    final id = state.session?.id;
    if (id == null || state.isBusy) return;
    emit(state.copyWith(isBusy: true, clearError: true));
    try {
      final summary = await _studyRepository.completeSession(
        id,
        personalNote: note,
      );
      // Sayaç yalnız başarıdan sonra durur: hata olursa seans sürer ve
      // kadran saymaya devam eder.
      _stopTicker();
      await _removeTarget(id);
      // Özet, kullanıcının kronometrede gördüğü canlı (saniye hassas) net/mola
      // sürelerini gösterir; elapsedSeconds/breakSeconds bilerek sıfırlanmaz,
      // "Kapat" (acknowledgeSummary) ile temizlenir.
      emit(
        state.copyWith(
          isBusy: false,
          clearSession: true,
          completedSummary: summary,
        ),
      );
    } on ApiException catch (e) {
      emit(state.copyWith(isBusy: false, errorMessage: e.message));
    }
  }

  Future<void> discard() async {
    final id = state.session?.id;
    if (id == null || state.isBusy) return;
    emit(state.copyWith(isBusy: true, clearError: true));
    try {
      await _studyRepository.discardSession(id);
      // Başarısız iptalde seans sürer; sayaç yalnız başarıdan sonra durur.
      _stopTicker();
      await _removeTarget(id);
      emit(
        state.copyWith(
          isBusy: false,
          clearSession: true,
          elapsedSeconds: 0,
          breakSeconds: 0,
          breakCount: 0,
          clearTargetMinutes: true,
        ),
      );
    } on ApiException catch (e) {
      emit(state.copyWith(isBusy: false, errorMessage: e.message));
    }
  }

  void acknowledgeSummary() => emit(
    state.copyWith(
      clearSummary: true,
      elapsedSeconds: 0,
      breakSeconds: 0,
      breakCount: 0,
      clearTargetMinutes: true,
    ),
  );

  /// Uygulama yeniden açılınca kadranın boş kalmaması için hedef süre seans
  /// kimliğiyle `SharedPreferences`'ta tutulur. Saklama en iyi çabadır: okuma /
  /// yazma hatası seans akışını asla durdurmaz.
  static String _targetKey(String sessionId) => 'krono_target_$sessionId';

  Future<int?> _readTarget(String sessionId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getInt(_targetKey(sessionId));
    } catch (_) {
      return null;
    }
  }

  Future<void> _writeTarget(String sessionId, int minutes) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_targetKey(sessionId), minutes);
    } catch (_) {
      // Saklanamazsa yalnız yeniden açılışta kadran boş kalır.
    }
  }

  Future<void> _removeTarget(String sessionId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_targetKey(sessionId));
    } catch (_) {
      // Kalan anahtar zararsızdır: kimlik bir daha aktif olmaz.
    }
  }

  /// Uygulama ön plana dönünce (kilit açılınca) kilitte geçen süre hemen
  /// işlenir; bir sonraki tiki beklemez.
  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycle) {
    if (lifecycle == AppLifecycleState.resumed) _advance(minSeconds: 0);
  }

  void _startTicker() {
    _stopTicker();
    _tickAnchor = _clock();
    _countedSeconds = 0;
    _ticker = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _advance(minSeconds: 1),
    );
  }

  /// Sayaca en az [minSeconds] (tikte 1, ön plana dönüşte 0) ekler; çapadan
  /// beri geçen gerçek süre sayılandan fazlaysa farkın tamamını ekler. Sayılan
  /// asla geri alınmaz (saat geri alınsa da tik başına 1 sn saymaya devam eder).
  void _advance({required int minSeconds}) {
    final DateTime? anchor = _tickAnchor;
    if (isClosed || anchor == null) return;
    final int wall = _clock().difference(anchor).inSeconds;
    final int target = wall > _countedSeconds + minSeconds
        ? wall
        : _countedSeconds + minSeconds;
    final int seconds = target - _countedSeconds;
    if (seconds <= 0) return;
    _countedSeconds = target;
    // Çalışırken net süre, molada mola süresi artar; ikisi ayrı izlenir.
    if (state.isRunning) {
      emit(state.copyWith(elapsedSeconds: state.elapsedSeconds + seconds));
    } else if (state.session?.isPaused ?? false) {
      emit(state.copyWith(breakSeconds: state.breakSeconds + seconds));
    }
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
    _tickAnchor = null;
    _countedSeconds = 0;
  }

  @override
  Future<void> close() {
    WidgetsBinding.instance.removeObserver(this);
    _stopTicker();
    return super.close();
  }
}
