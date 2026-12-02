import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/history/history_logic.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum HistoryLoad { loading, ready, failure }

/// Çalışma geçmişi (G3) durumu: görünen ay, seçili gün, ayın tamamlanmış
/// seansları ve tüm test sonuçları. Seans ve test yüklemesi birbirinden
/// bağımsız başarısız olabilir.
class StudyHistoryState extends Equatable {
  const StudyHistoryState({
    required this.month,
    required this.selectedDay,
    this.sessionsStatus = HistoryLoad.loading,
    this.sessions = const <StudySession>[],
    this.sessionsError,
    this.testsStatus = HistoryLoad.loading,
    this.tests = const <TestResult>[],
    this.testsError,
    this.canGoPrevious = true,
    this.canGoNext = false,
  });

  /// Görünen ayın 1'i (yerel).
  final DateTime month;
  final DateTime selectedDay;
  final HistoryLoad sessionsStatus;

  /// Ayın `Completed` seansları.
  final List<StudySession> sessions;
  final String? sessionsError;
  final HistoryLoad testsStatus;

  /// Tüm sonuçlar, `takenOnUtc` azalan.
  final List<TestResult> tests;
  final String? testsError;
  final bool canGoPrevious;
  final bool canGoNext;

  StudyHistoryState copyWith({
    DateTime? month,
    DateTime? selectedDay,
    HistoryLoad? sessionsStatus,
    List<StudySession>? sessions,
    String? sessionsError,
    bool clearSessionsError = false,
    HistoryLoad? testsStatus,
    List<TestResult>? tests,
    String? testsError,
    bool clearTestsError = false,
    bool? canGoPrevious,
    bool? canGoNext,
  }) {
    return StudyHistoryState(
      month: month ?? this.month,
      selectedDay: selectedDay ?? this.selectedDay,
      sessionsStatus: sessionsStatus ?? this.sessionsStatus,
      sessions: sessions ?? this.sessions,
      sessionsError: clearSessionsError
          ? null
          : sessionsError ?? this.sessionsError,
      testsStatus: testsStatus ?? this.testsStatus,
      tests: tests ?? this.tests,
      testsError: clearTestsError ? null : testsError ?? this.testsError,
      canGoPrevious: canGoPrevious ?? this.canGoPrevious,
      canGoNext: canGoNext ?? this.canGoNext,
    );
  }

  @override
  List<Object?> get props => <Object?>[
    month,
    selectedDay,
    sessionsStatus,
    sessions,
    sessionsError,
    testsStatus,
    tests,
    testsError,
    canGoPrevious,
    canGoNext,
  ];
}

class StudyHistoryCubit extends Cubit<StudyHistoryState> {
  StudyHistoryCubit(
    this._repo, {
    required this.studentId,
    DateTime Function()? clock,
    AppLocalizations? l10n,
  }) : _clock = clock ?? DateTime.now,
       _l10n = l10n ?? lookupAppLocalizations(const Locale('tr')),
       super(_initial((clock ?? DateTime.now)()));

  /// En eski gidilebilecek ay: içinde bulunulan aydan 23 ay önce.
  static const int maxMonthsBack = 23;

  /// Elle eklemede süre sınırları (K6 ile aynı) ve düzenlemede üst sınır.
  static const int minMinutes = 5;
  static const int maxAddMinutes = 300;
  static const int maxEditMinutes = 600;

  final StudyRepository _repo;
  final String studentId;
  final DateTime Function() _clock;
  final AppLocalizations _l10n;

  static StudyHistoryState _initial(DateTime now) => StudyHistoryState(
    month: DateTime(now.year, now.month),
    selectedDay: dayOf(now),
    canGoPrevious: true,
    canGoNext: false,
  );

  DateTime get _thisMonth {
    final DateTime now = _clock();
    return DateTime(now.year, now.month);
  }

  DateTime get _oldestMonth =>
      DateTime(_thisMonth.year, _thisMonth.month - maxMonthsBack);

  Future<void> load() async {
    await Future.wait(<Future<void>>[_loadMonth(), reloadTests()]);
  }

  Future<void> _loadMonth() async {
    final DateTime month = state.month;
    emit(
      state.copyWith(
        sessionsStatus: HistoryLoad.loading,
        clearSessionsError: true,
      ),
    );
    try {
      final List<StudySession> all = await _repo.listSessionsBetween(
        studentId,
        fromUtc: DateTime(month.year, month.month).toUtc(),
        toUtc: DateTime(month.year, month.month + 1).toUtc(),
      );
      if (isClosed || state.month != month) return;
      emit(
        state.copyWith(
          sessionsStatus: HistoryLoad.ready,
          sessions: all
              .where((StudySession s) => s.status == 'Completed')
              .toList(),
        ),
      );
    } catch (e) {
      if (isClosed || state.month != month) return;
      emit(
        state.copyWith(
          sessionsStatus: HistoryLoad.failure,
          sessions: const <StudySession>[],
          sessionsError: _message(e),
        ),
      );
    }
  }

  Future<void> reloadTests() async {
    emit(
      state.copyWith(testsStatus: HistoryLoad.loading, clearTestsError: true),
    );
    try {
      final List<TestResult> tests = List<TestResult>.of(
        await _repo.listTests(studentId),
      )..sort(_byTakenDesc);
      if (isClosed) return;
      emit(state.copyWith(testsStatus: HistoryLoad.ready, tests: tests));
    } catch (e) {
      if (isClosed) return;
      emit(
        state.copyWith(
          testsStatus: HistoryLoad.failure,
          testsError: _message(e),
        ),
      );
    }
  }

  /// Aynı ayda kalarak seans listesini yeniden çeker (hata sonrası).
  Future<void> reloadMonth() => _loadMonth();

  Future<void> showPreviousMonth() async {
    if (!state.canGoPrevious) return;
    await _goTo(DateTime(state.month.year, state.month.month - 1));
  }

  Future<void> showNextMonth() async {
    if (!state.canGoNext) return;
    await _goTo(DateTime(state.month.year, state.month.month + 1));
  }

  Future<void> _goTo(DateTime month) async {
    final DateTime thisMonth = _thisMonth;
    final DateTime selected = month == thisMonth
        ? dayOf(_clock())
        : DateTime(month.year, month.month + 1, 0);
    emit(
      state.copyWith(
        month: month,
        selectedDay: selected,
        sessions: const <StudySession>[],
        canGoPrevious: month.isAfter(_oldestMonth),
        canGoNext: month.isBefore(thisMonth),
      ),
    );
    await _loadMonth();
  }

  /// Gelecek günler seçilemez; başka aydaki gün yok sayılır.
  void selectDay(DateTime day) {
    final DateTime key = dayOf(day);
    if (key.isAfter(dayOf(_clock()))) return;
    if (key.year != state.month.year || key.month != state.month.month) return;
    emit(state.copyWith(selectedDay: key));
  }

  /// Seçili güne elle çalışma ekler. Bugünse şimdiki an, geçmiş günse o
  /// günün yerel öğleni gönderilir (UTC'ye çevrilince önceki güne kaymasın).
  /// Dönüş: null = başarı, aksi hâlde gösterilecek hata metni.
  Future<String?> addManual({
    required String subject,
    String? topic,
    required int minutes,
  }) async {
    final String name = subject.trim();
    if (name.isEmpty) return _l10n.hist_subjectRequired;
    if (minutes < minMinutes) return _l10n.hist_minutesRequired;
    final DateTime now = _clock();
    final DateTime day = state.selectedDay;
    if (day.isAfter(dayOf(now))) return _l10n.hist_actionFailed;
    final DateTime studiedOn = day == dayOf(now)
        ? now
        : DateTime(day.year, day.month, day.day, 12);
    try {
      await _repo.createManualSession(
        studentId,
        subject: name,
        topic: _clean(topic),
        effectiveMinutes: minutes,
        studiedOnUtc: studiedOn.toUtc(),
      );
    } catch (e) {
      return _message(e);
    }
    if (!isClosed) await _loadMonth();
    return null;
  }

  /// Süre alt sınırı sunucu kuralıdır (> 0): 5 dk'dan kısa kronometre
  /// seansının da notu/dersi düzenlenebilsin (5 dk tabanı yalnız eklemede).
  Future<String?> editSession(
    StudySession session, {
    required String subject,
    String? topic,
    required int minutes,
    String? note,
  }) async {
    final String name = subject.trim();
    if (name.isEmpty) return _l10n.hist_subjectRequired;
    if (minutes < 1) return _l10n.hist_actionFailed;
    try {
      final StudySession updated = await _repo.editSession(
        session.id,
        subject: name,
        topic: _clean(topic),
        effectiveMinutes: minutes,
        personalNote: _clean(note),
      );
      if (isClosed) return null;
      emit(
        state.copyWith(
          sessions: <StudySession>[
            for (final StudySession s in state.sessions)
              s.id == session.id ? updated : s,
          ],
        ),
      );
      return null;
    } catch (e) {
      return _message(e);
    }
  }

  Future<String?> deleteSession(StudySession session) async {
    try {
      await _repo.deleteSession(session.id);
    } catch (e) {
      return _message(e);
    }
    if (!isClosed) {
      emit(
        state.copyWith(
          sessions: state.sessions
              .where((StudySession s) => s.id != session.id)
              .toList(),
        ),
      );
    }
    return null;
  }

  /// Boş = soru − doğru − yanlış; doğru + yanlış soruyu aşarsa istek gitmez.
  Future<String?> editTest(
    TestResult test, {
    required int total,
    required int correct,
    required int wrong,
  }) async {
    if (total < 1 || correct < 0 || wrong < 0 || correct + wrong > total) {
      return _l10n.hist_overLimit;
    }
    try {
      final TestResult updated = await _repo.editTest(
        test,
        totalQuestions: total,
        correct: correct,
        wrong: wrong,
        blank: total - correct - wrong,
      );
      if (isClosed) return null;
      emit(
        state.copyWith(
          tests: <TestResult>[
            for (final TestResult t in state.tests)
              t.id == test.id ? updated : t,
          ]..sort(_byTakenDesc),
        ),
      );
      return null;
    } catch (e) {
      return _message(e);
    }
  }

  Future<String?> deleteTest(TestResult test) async {
    try {
      await _repo.deleteTest(test.id);
    } catch (e) {
      return _message(e);
    }
    if (!isClosed) {
      emit(
        state.copyWith(
          tests: state.tests.where((TestResult t) => t.id != test.id).toList(),
        ),
      );
    }
    return null;
  }

  static int _byTakenDesc(TestResult a, TestResult b) =>
      b.takenOnUtc.compareTo(a.takenOnUtc);

  static String? _clean(String? value) {
    final String v = (value ?? '').trim();
    return v.isEmpty ? null : v;
  }

  String _message(Object e) => e is ApiException && e.message.trim().isNotEmpty
      ? e.message
      : _l10n.hist_actionFailed;
}
