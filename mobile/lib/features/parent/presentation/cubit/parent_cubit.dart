import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/core/network/api_exception.dart';
import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/cubit/parent_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ParentCubit extends Cubit<ParentState> {
  ParentCubit(this._repository) : super(const ParentState());
  final ParentRepository _repository;
  int _generation = 0;
  String? _parentUserId;
  String? _preferredStudentId;
  factory ParentCubit.create() => ParentCubit(injector<ParentRepository>());
  bool _current(int generation, String parent) =>
      !isClosed && generation == _generation && parent == _parentUserId;

  /// [preferredStudentId]: `/parent/<bölüm>?child=<id>` ile gelen çocuk; onaylıysa
  /// ilk yüklemede seçilir. Eldeki seçim (yeniden yükleme) her zaman önce gelir.
  Future<void> load(
    String parentUserId, {
    String? fullName,
    String? preferredStudentId,
  }) async {
    if (isClosed) return;
    final generation = ++_generation;
    final sameUser = _parentUserId == parentUserId;
    // Bağlantıyla gelen çocuk (`?child=`) ilk yükleme hata verse de
    // unutulmaz: "Tekrar dene" tercihsiz `load` çağırır.
    if (preferredStudentId != null) {
      _preferredStudentId = preferredStudentId;
    } else if (!sameUser) {
      _preferredStudentId = null;
    }
    final previous =
        (sameUser ? state.selectedStudentId : null) ?? _preferredStudentId;
    _parentUserId = parentUserId;
    emit(
      ParentState(
        status: ParentStatus.loading,
        claiming: sameUser && state.claiming,
      ),
    );
    try {
      final profile = await _repository.ensureProfile(
        userId: parentUserId,
        fullName: fullName?.trim().isNotEmpty == true ? fullName! : 'Veli',
      );
      if (!_current(generation, parentUserId)) return;
      final children = await _repository.listChildren(parentUserId);
      if (!_current(generation, parentUserId)) return;
      final selected = _pickSelected(children, previous);
      emit(
        state.copyWith(
          status: ParentStatus.loaded,
          profile: profile,
          children: children,
          selectedStudentId: selected,
          clearSelection: selected == null,
          clearDashboard: true,
          clearError: true,
        ),
      );
      if (selected != null) {
        await _loadDashboard(parentUserId, selected, generation);
      }
    } on ApiException catch (error) {
      if (_current(generation, parentUserId)) {
        emit(
          state.copyWith(
            status: ParentStatus.error,
            errorMessage: error.message,
          ),
        );
      }
    } catch (_) {
      if (_current(generation, parentUserId)) {
        emit(state.copyWith(status: ParentStatus.error, clearError: true));
      }
    }
  }

  Future<void> focusChild(String parentUserId, String studentId) async {
    if (isClosed) return;
    final generation = ++_generation;
    _parentUserId = parentUserId;
    emit(const ParentState(status: ParentStatus.loading));
    try {
      final children = await _repository.listChildren(parentUserId);
      if (!_current(generation, parentUserId)) return;
      final approved = children.any(
        (c) => c.studentId == studentId && c.isApproved,
      );
      emit(
        ParentState(
          status: ParentStatus.loaded,
          children: children,
          selectedStudentId: approved ? studentId : null,
          accessDenied: !approved,
        ),
      );
      if (approved) await _loadDashboard(parentUserId, studentId, generation);
    } on ApiException catch (error) {
      if (_current(generation, parentUserId)) {
        emit(
          state.copyWith(
            status: ParentStatus.error,
            errorMessage: error.message,
            accessDenied: error.statusCode == 403,
          ),
        );
      }
    }
  }

  Future<void> selectChild(String parentUserId, String studentId) async {
    if (isClosed ||
        parentUserId != _parentUserId ||
        !state.approvedChildren.any((c) => c.studentId == studentId)) {
      return;
    }
    if (studentId == state.selectedStudentId && state.dashboard != null) return;
    final generation = ++_generation;
    emit(
      state.copyWith(
        selectedStudentId: studentId,
        clearDashboard: true,
        clearError: true,
        accessDenied: false,
      ),
    );
    await _loadDashboard(parentUserId, studentId, generation);
  }

  /// Sessiz tazeleme (Ödemeler ÖM5): seçili çocuğun paneli yeniden okunur; yükleme
  /// durumu gösterilmez, hata olursa eldeki veri kalır (ux_rules "dönüşte sessiz tazeleme").
  Future<void> reloadDashboard() async {
    final parent = _parentUserId;
    final student = state.selectedStudentId;
    if (isClosed || parent == null || student == null) return;
    final generation = _generation;
    try {
      final dashboard = await _repository.getChildDashboard(
        parentUserId: parent,
        studentId: student,
      );
      if (_current(generation, parent) && state.selectedStudentId == student) {
        emit(state.copyWith(dashboard: dashboard));
      }
    } on ApiException {
      // Eldeki panel kalır; bir sonraki yenilemede yeniden denenir.
    }
  }

  Future<void> refresh(String parentUserId, {String? fullName}) =>
      load(parentUserId, fullName: fullName);

  Future<bool> claimInvite(
    String parentUserId,
    String code, {
    String? fullName,
  }) async {
    if (isClosed || state.claiming) return false;
    final generation = ++_generation;
    _parentUserId = parentUserId;
    emit(state.copyWith(claiming: true, clearError: true));
    try {
      final link = await _repository.claimInvite(code.trim().toUpperCase());
      if (!_current(generation, parentUserId)) {
        if (!isClosed && parentUserId == _parentUserId) {
          emit(state.copyWith(claiming: false));
        }
        return false;
      }
      await load(parentUserId, fullName: fullName);
      if (isClosed || parentUserId != _parentUserId) return false;
      emit(state.copyWith(claiming: false));
      return state.status == ParentStatus.loaded &&
          state.errorMessage == null &&
          state.approvedChildren.any((c) => c.studentId == link.studentId);
    } on ApiException catch (error) {
      if (_current(generation, parentUserId)) {
        emit(state.copyWith(claiming: false, errorMessage: error.message));
      }
      return false;
    }
  }

  Future<void> updatePreferences(
    String parentUserId,
    ParentNotificationPreferences preferences,
  ) async {
    if (isClosed || state.prefsSaving) return;
    emit(state.copyWith(prefsSaving: true, clearError: true));
    try {
      final profile = await _repository.updateNotificationPreferences(
        parentUserId: parentUserId,
        preferences: preferences,
      );
      if (!isClosed && parentUserId == _parentUserId) {
        emit(state.copyWith(profile: profile, prefsSaving: false));
      }
    } on ApiException catch (error) {
      if (!isClosed && parentUserId == _parentUserId) {
        emit(state.copyWith(prefsSaving: false, errorMessage: error.message));
      }
    }
  }

  Future<void> _loadDashboard(
    String parentUserId,
    String studentId,
    int generation,
  ) async {
    if (!_current(generation, parentUserId)) return;
    emit(
      state.copyWith(
        dashboardLoading: true,
        clearDashboard: true,
        clearError: true,
        accessDenied: false,
      ),
    );
    try {
      final dashboard = await _repository.getChildDashboard(
        parentUserId: parentUserId,
        studentId: studentId,
      );
      if (_current(generation, parentUserId) &&
          state.selectedStudentId == studentId) {
        emit(state.copyWith(dashboard: dashboard, dashboardLoading: false));
      }
    } on ApiException catch (error) {
      if (_current(generation, parentUserId) &&
          state.selectedStudentId == studentId) {
        emit(
          state.copyWith(
            dashboardLoading: false,
            clearDashboard: true,
            errorMessage: error.message,
            accessDenied: error.statusCode == 403,
          ),
        );
      }
    }
  }

  static String? _pickSelected(List<ChildLink> children, String? current) {
    if (children.any((c) => c.studentId == current && c.isApproved)) {
      return current;
    }
    for (final child in children) {
      if (child.isApproved) return child.studentId;
    }
    return null;
  }
}
