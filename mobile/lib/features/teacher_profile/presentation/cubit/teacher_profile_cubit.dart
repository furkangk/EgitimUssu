import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/features/teacher_profile/domain/teacher_profile_contracts.dart';
import 'package:egitim_ussu_mobile/features/teacher_profile/presentation/cubit/teacher_profile_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class TeacherProfileCubit extends Cubit<TeacherProfileState> {
  TeacherProfileCubit(this._repository) : super(const TeacherProfileState());

  final TeacherRepository _repository;

  factory TeacherProfileCubit.create() {
    return TeacherProfileCubit(injector<TeacherRepository>());
  }

  int _loadGeneration = 0;

  Future<void> load(String userId) async {
    if (isClosed) return;
    final generation = ++_loadGeneration;
    emit(
      state.copyWith(
        isLoading: true,
        needsCreation: false,
        clearMessages: true,
      ),
    );
    try {
      final profile = await _repository.getProfile(userId);
      if (isClosed || generation != _loadGeneration) return;
      emit(
        state.copyWith(isLoading: false, profile: profile, clearMessages: true),
      );
    } on ApiException catch (error) {
      if (isClosed) return;
      if (generation != _loadGeneration) return;
      final missing =
          error.statusCode == 404 && error.code == 'teachers.profile_not_found';
      emit(
        state.copyWith(
          isLoading: false,
          needsCreation: missing,
          errorMessage: missing ? null : error.message,
          clearMessages: true,
        ),
      );
    }
  }

  /// D-04/M02-5: Yalniz uygunluk slotlarini kaydeder.
  ///
  /// Sunucu `PUT /api/teachers/profiles/{userId}` govdesindeki slot listesini
  /// **bastan yazar**; bu yuzden profilin geri kalani yuklenmis haliyle birlikte
  /// gonderilir. Profil henuz yuklenmediyse kaydetme denenmez.
  Future<void> saveAvailability(List<TeacherAvailability> slots) async {
    if (isClosed) return;
    final current = state.profile;
    if (current == null) {
      emit(
        state.copyWith(
          errorMessage: 'Profil yüklenmeden uygunluk kaydedilemez.',
        ),
      );
      return;
    }
    await save(
      current.copyWith(availabilitySlots: slots),
      successMessage: 'Uygunluk saatleri kaydedildi.',
    );
  }

  Future<void> save(
    TeacherProfile profile, {
    String successMessage = 'Öğretmen profili kaydedildi.',
  }) async {
    if (isClosed) return;
    if (state.isSaving || (state.profile == null && !state.needsCreation)) {
      return;
    }
    emit(state.copyWith(isSaving: true, clearMessages: true));
    try {
      final current = state.profile;
      final saved = current == null
          ? await _repository.createProfile(profile)
          : await _repository.updateProfile(profile);
      if (isClosed) return;
      emit(
        state.copyWith(
          isSaving: false,
          needsCreation: false,
          profile: saved,
          successMessage: successMessage,
        ),
      );
    } on ApiException catch (error) {
      if (isClosed) return;
      emit(state.copyWith(isSaving: false, errorMessage: error.message));
    }
  }
}
