import 'dart:ui' show Locale;

import 'package:egitim_ussu_mobile/core/bloc/safe_emit.dart';
import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/features/assignments/domain/assignment_contracts.dart';
import 'package:egitim_ussu_mobile/features/assignments/presentation/cubit/lesson_resources_state.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// M06-1 (P04): Ders kaynakları — öğretmen ekler/arşivler, öğrenci görüntüler.
/// Sunucu sahiplik filtresini zorlar; istemci yalnız kendi kimliğini gönderir.
class LessonResourcesCubit extends Cubit<LessonResourcesState> with SafeEmit<LessonResourcesState> {
  LessonResourcesCubit(this._repository) : super(const LessonResourcesState());

  factory LessonResourcesCubit.create() =>
      LessonResourcesCubit(injector<AssignmentRepository>());

  final AssignmentRepository _repository;
  AppLocalizations _l10n=lookupAppLocalizations(const Locale("tr"));
  void setLocalizations(AppLocalizations value){_l10n=value;}

  String? _teacherUserId;
  String? _studentId;
  String? _lessonSessionId;

  Future<void> load({
    String? teacherUserId,
    String? studentId,
    String? lessonSessionId,
  }) async {
    _teacherUserId = teacherUserId;
    _studentId = studentId;
    _lessonSessionId = lessonSessionId;

    safeEmit(state.copyWith(status: LessonResourcesStatus.loading, clearError: true));
    try {
      final resources = await _repository.listLessonResources(
        teacherUserId: teacherUserId,
        studentId: studentId,
        lessonSessionId: lessonSessionId,
      );
      safeEmit(
        state.copyWith(
          status: LessonResourcesStatus.loaded,
          resources: resources,
          clearError: true,
        ),
      );
    } on ApiException catch (error) {
      safeEmit(
        state.copyWith(
          status: LessonResourcesStatus.failure,
          errorMessage: error.message,
        ),
      );
    } catch (_) {
      safeEmit(
        state.copyWith(
          status: LessonResourcesStatus.failure,
          errorMessage: _l10n.p21request_resourceLoadFailed,
        ),
      );
    }
  }

  Future<void> refresh() => load(
    teacherUserId: _teacherUserId,
    studentId: _studentId,
    lessonSessionId: _lessonSessionId,
  );

  /// Kaynak ekler; başarılıysa liste tazelenir. Hata sessizce yutulmaz.
  Future<bool> addResource({
    required String title,
    String? description,
    String? url,
    String? filePath,
    String? studentId,
  }) async {
    safeEmit(state.copyWith(isSaving: true, clearError: true));
    try {
      await _repository.createLessonResource(
        title: title,
        description: description,
        url: url,
        filePath: filePath,
        studentId: studentId,
        lessonSessionId: _lessonSessionId,
      );
      if (isClosed) return true;
      safeEmit(state.copyWith(isSaving: false));
      await refresh();
      return true;
    } on ApiException catch (error) {
      safeEmit(state.copyWith(isSaving: false, errorMessage: error.message));
      return false;
    } catch (_) {
      safeEmit(state.copyWith(isSaving: false, errorMessage: _l10n.p21request_resourceFailed));
      return false;
    }
  }

  /// Arşivler; liste **iyimser** güncellenir, sunucu reddederse geri alınır.
  Future<bool> archiveResource(String resourceId) async {
    final previous = state.resources;
    safeEmit(
      state.copyWith(
        resources: previous.where((r) => r.id != resourceId).toList(),
        clearError: true,
      ),
    );

    try {
      await _repository.archiveLessonResource(resourceId);
      return true;
    } catch (_) {
      safeEmit(state.copyWith(resources: previous, errorMessage: _l10n.p21request_resourceRemoveFailed));
      return false;
    }
  }
}
