import 'package:egitim_ussu_mobile/core/bloc/safe_emit.dart';
import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/features/settings/domain/settings_contracts.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations_tr.dart';
import 'package:egitim_ussu_mobile/shared/widgets/legal_text_sheet.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum SettingsStatus { initial, loading, loaded, failure }

/// M15-1: Ayar ekranlarının durumu. `saving`, hangi satırın kaydedildiğini
/// göstermek için ayrı bir bayrak olarak taşınır (status `loaded` kalır).
class SettingsState {
  const SettingsState({
    this.status = SettingsStatus.initial,
    this.settings,
    this.isSaving = false,
    this.errorMessage,
  });

  final SettingsStatus status;
  final UserSettings? settings;
  final bool isSaving;
  final String? errorMessage;

  bool get isLoading => status == SettingsStatus.loading;

  SettingsState copyWith({
    SettingsStatus? status,
    UserSettings? settings,
    bool? isSaving,
    String? errorMessage,
    bool clearError = false,
  }) {
    return SettingsState(
      status: status ?? this.status,
      settings: settings ?? this.settings,
      isSaving: isSaving ?? this.isSaving,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// D-14: Ayar ekranları gerçek backend'e bağlıdır. Her değişiklik **iyimser**
/// uygulanır ve anında kaydedilir; sunucu reddederse eski değere dönülür.
class SettingsCubit extends Cubit<SettingsState> with SafeEmit<SettingsState> {
  SettingsCubit(this._repository) : super(const SettingsState());

  factory SettingsCubit.create() =>
      SettingsCubit(injector<SettingsRepository>());

  final SettingsRepository _repository;

  String? _userId;
  int _generation = 0;
  AppLocalizations _l = AppLocalizationsTr();
  void setLocalizations(AppLocalizations l) => _l = l;

  Future<void> load(String userId) async {
    if (isClosed || (_userId == userId && state.isSaving)) return;
    final generation = ++_generation;
    final same = _userId == userId;
    _userId = userId;
    if (!same) safeEmit(const SettingsState());
    safeEmit(state.copyWith(status: SettingsStatus.loading, clearError: true));

    try {
      final settings = await _repository.load(userId);
      if (isClosed || generation != _generation) return;
      safeEmit(
        state.copyWith(
          status: SettingsStatus.loaded,
          settings: settings,
          clearError: true,
        ),
      );
    } on ApiException catch (error) {
      if (isClosed || generation != _generation) return;
      safeEmit(
        state.copyWith(
          status: SettingsStatus.failure,
          errorMessage: error.message,
        ),
      );
    } catch (_) {
      if (isClosed || generation != _generation) return;
      safeEmit(
        state.copyWith(
          status: SettingsStatus.failure,
          errorMessage: _l.p21privacy_loadFailed,
        ),
      );
    }
  }

  Future<void> refresh() async {
    final userId = _userId;
    if (userId != null) {
      await load(userId);
    }
  }

  Future<void> setPushNotificationsEnabled(bool value) =>
      _apply((s) => s.copyWith(pushNotificationsEnabled: value));

  Future<void> setEmailNotificationsEnabled(bool value) =>
      _apply((s) => s.copyWith(emailNotificationsEnabled: value));

  Future<void> setUpcomingLessonReminderEnabled(bool value) =>
      _apply((s) => s.copyWith(upcomingLessonReminderEnabled: value));

  Future<void> setHomeworkReminderEnabled(bool value) =>
      _apply((s) => s.copyWith(homeworkReminderEnabled: value));

  Future<void> setPaymentReminderEnabled(bool value) =>
      _apply((s) => s.copyWith(paymentReminderEnabled: value));

  Future<void> setWeeklySummaryEnabled(bool value) =>
      _apply((s) => s.copyWith(weeklySummaryEnabled: value));

  Future<void> setPrivacyLevel(PrivacyLevel value) =>
      _apply((s) => s.copyWith(privacyLevel: value));

  Future<void> setSessionTerminationPolicy(SessionTerminationPolicy value) =>
      _apply((s) => s.copyWith(sessionTerminationPolicy: value));

  Future<void> setStudySharing({
    required bool teacher,
    required bool parent,
  }) async {
    final id = _userId;
    if (isClosed ||
        state.isSaving ||
        state.isLoading ||
        id == null ||
        state.settings == null) {
      return;
    }
    final generation = ++_generation;
    safeEmit(state.copyWith(isSaving: true, clearError: true));
    try {
      await _repository.setStudySharing(
        id,
        teacher: teacher,
        parent: parent,
        consentVersion: consentDocumentVersion,
      );
      final settings = await _repository.load(id);
      if (isClosed || generation != _generation) return;
      safeEmit(
        SettingsState(status: SettingsStatus.loaded, settings: settings),
      );
    } catch (error) {
      if (isClosed || generation != _generation) return;
      UserSettings? actual;
      try {
        actual = await _repository.load(id);
      } catch (_) {}
      if (isClosed || generation != _generation) return;
      safeEmit(
        SettingsState(
          status: actual == null
              ? SettingsStatus.failure
              : SettingsStatus.loaded,
          settings: actual,
          errorMessage: error is ApiException
              ? error.message
              : _l.p21privacy_saveFailed,
        ),
      );
    }
  }

  /// İyimser güncelleme + anında kayıt. Hata olursa önceki durum geri gelir.
  Future<void> _apply(
    UserSettings Function(UserSettings current) change,
  ) async {
    final userId = _userId;
    final current = state.settings;
    if (isClosed ||
        state.isSaving ||
        state.isLoading ||
        userId == null ||
        current == null) {
      // Henüz yüklenmedi: kullanıcı bir şey değiştiremez, boşa istek de gitmez.
      return;
    }

    final generation = ++_generation;
    final updated = change(current);
    safeEmit(
      state.copyWith(settings: updated, isSaving: true, clearError: true),
    );

    try {
      final saved = await _repository.save(userId, updated);
      if (isClosed || generation != _generation) return;
      safeEmit(
        state.copyWith(settings: saved, isSaving: false, clearError: true),
      );
    } on ApiException catch (error) {
      if (isClosed || generation != _generation) return;
      safeEmit(
        state.copyWith(
          settings: current,
          isSaving: false,
          errorMessage: error.message,
        ),
      );
    } catch (_) {
      if (isClosed || generation != _generation) return;
      safeEmit(
        state.copyWith(
          settings: current,
          isSaving: false,
          errorMessage: _l.p21privacy_saveFailed,
        ),
      );
    }
  }
}
