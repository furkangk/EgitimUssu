import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum TimerRecordsStatus { initial, loading, ready, failure }

/// Kronometre "Kayıtlarım" sekmesinin durumu: en yeni 10 tamamlanmış seans.
class TimerRecordsState extends Equatable {
  const TimerRecordsState({
    this.status = TimerRecordsStatus.initial,
    this.items = const <StudySession>[],
    this.error,
  });

  final TimerRecordsStatus status;

  /// En yeni 10 kayıt; devam eden (Running/Paused) ve iptal edilmiş
  /// (Discarded) seanslar dahil edilmez — `study_history_page` ile aynı kural.
  final List<StudySession> items;
  final String? error;

  TimerRecordsState copyWith({
    TimerRecordsStatus? status,
    List<StudySession>? items,
    String? error,
    bool clearError = false,
  }) {
    return TimerRecordsState(
      status: status ?? this.status,
      items: items ?? this.items,
      error: clearError ? null : error ?? this.error,
    );
  }

  @override
  List<Object?> get props => <Object?>[status, items, error];
}

class TimerRecordsCubit extends Cubit<TimerRecordsState> {
  TimerRecordsCubit(
    this._repo, {
    DateTime Function()? clock,
    AppLocalizations? l10n,
  }) : _clock = clock ?? DateTime.now,
       _l10n = l10n ?? lookupAppLocalizations(const Locale('tr')),
       super(const TimerRecordsState());

  static const int _limit = 10;

  final StudyRepository _repo;
  final DateTime Function() _clock;

  /// API dışı hatalarda ham `toString()` yerine gösterilen yedek metinler.
  final AppLocalizations _l10n;

  Future<void> load(String studentId) async {
    emit(state.copyWith(status: TimerRecordsStatus.loading, clearError: true));
    try {
      final List<StudySession> sessions = await _repo.listSessions(studentId);
      final List<StudySession> done =
          sessions.where((StudySession s) => s.status == 'Completed').toList()
            ..sort(
              (StudySession a, StudySession b) =>
                  b.startedAtUtc.compareTo(a.startedAtUtc),
            );
      if (isClosed) return;
      emit(
        TimerRecordsState(
          status: TimerRecordsStatus.ready,
          items: done.take(_limit).toList(),
        ),
      );
    } catch (e) {
      if (isClosed) return;
      emit(
        state.copyWith(
          status: TimerRecordsStatus.failure,
          error: _message(e, _l10n.krono_recordsError),
        ),
      );
    }
  }

  /// Unutulan bir çalışmayı geçmişe ekler (`study_history_page` manuel
  /// formuyla aynı kurallar: ders zorunlu, süre > 0, gelecek tarih yok).
  /// Bugün için şimdiki an, geçmiş gün için o günün yerel öğleni gönderilir
  /// (gece yarısı UTC'ye çevrilince önceki güne kaymasın).
  Future<bool> addManual({
    required String studentId,
    required String subject,
    String? topic,
    required DateTime day,
    required int minutes,
  }) async {
    final String name = subject.trim();
    final DateTime now = _clock();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime picked = DateTime(day.year, day.month, day.day);
    if (name.isEmpty || minutes <= 0 || picked.isAfter(today)) return false;
    final DateTime studiedOn = picked == today
        ? now
        : DateTime(picked.year, picked.month, picked.day, 12);
    final String? cleanTopic = topic?.trim();
    try {
      await _repo.createManualSession(
        studentId,
        subject: name,
        topic: cleanTopic == null || cleanTopic.isEmpty ? null : cleanTopic,
        effectiveMinutes: minutes,
        studiedOnUtc: studiedOn.toUtc(),
      );
    } catch (e) {
      if (!isClosed) {
        emit(state.copyWith(error: _message(e, _l10n.krono_addFailed)));
      }
      return false;
    }
    await load(studentId);
    return true;
  }

  static String _message(Object e, String fallback) =>
      e is ApiException ? e.message : fallback;
}
