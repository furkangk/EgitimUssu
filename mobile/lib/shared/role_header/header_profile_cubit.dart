import 'dart:typed_data';

import 'package:egitim_ussu_mobile/core/di/injector.dart';
import 'package:egitim_ussu_mobile/features/auth/domain/entities/user_session.dart';
import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:egitim_ussu_mobile/features/students/domain/student_contracts.dart';
import 'package:egitim_ussu_mobile/features/teacher_profile/domain/teacher_profile_contracts.dart';
import 'package:egitim_ussu_mobile/shared/role_header/header_profile_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

export 'package:egitim_ussu_mobile/shared/role_header/header_profile_state.dart';

/// Rol basligi icin brans / sinif / cocuk sayisi / foto verisini tek yerde tutar.
///
/// Uygulama kokunde tek ornek yasar; oturum degisince [loadFor] cagrilir.
/// Ayni kullanici icin tekrar cagri ag istegi yapmaz; [reload] zorlar.
/// Hata durumunda yalniz `role` dolu kalir (baslik rol hapina duser).
class HeaderProfileCubit extends Cubit<HeaderProfileState> {
  HeaderProfileCubit({
    TeacherRepository? teacherRepository,
    StudentRepository? studentRepository,
    ParentRepository? parentRepository,
  }) : _teachers = teacherRepository,
       _students = studentRepository,
       _parents = parentRepository,
       super(const HeaderProfileState());

  factory HeaderProfileCubit.create() => HeaderProfileCubit(
    teacherRepository: injector.isRegistered<TeacherRepository>()
        ? injector<TeacherRepository>()
        : null,
    studentRepository: injector.isRegistered<StudentRepository>()
        ? injector<StudentRepository>()
        : null,
    parentRepository: injector.isRegistered<ParentRepository>()
        ? injector<ParentRepository>()
        : null,
  );

  final TeacherRepository? _teachers;
  final StudentRepository? _students;
  final ParentRepository? _parents;

  UserSession? _session;
  String? _loadedUserId;
  int _generation = 0;

  Future<void> loadFor(UserSession? session) async {
    if (session == null) {
      _session = null;
      _loadedUserId = null;
      _generation++;
      emit(const HeaderProfileState());
      return;
    }
    if (session.userId == _loadedUserId) return;
    await _load(session);
  }

  Future<void> reload() async {
    final session = _session;
    if (session == null) return;
    await _load(session);
  }

  Future<void> _load(UserSession session) async {
    final generation = ++_generation;
    _session = session;
    _loadedUserId = session.userId;
    final role = headerRoleOf(session.roles);
    // Eski kullanicinin haplari kalmasin: once yalniz rol/kimlik.
    emit(HeaderProfileState(userId: session.userId, role: role));
    try {
      final next = await _fetch(session.userId, role);
      if (generation != _generation) return;
      emit(next);
    } catch (_) {
      // Veri yuklenemedi: yalniz rol hapi gosterilir; sonraki loadFor
      // ayni kullanici icin yeniden denesin.
      if (generation == _generation) _loadedUserId = null;
    }
  }

  Future<HeaderProfileState> _fetch(String userId, HeaderRole role) async {
    switch (role) {
      case HeaderRole.teacher:
        final repo = _teachers;
        if (repo == null) break;
        final profile = await repo.getProfile(userId);
        final key = profile.profilePhotoUrl;
        final subject = profile.subject.trim();
        Uint8List? photoBytes;
        if (key != null && key.isNotEmpty) {
          try {
            photoBytes = await repo.downloadProfilePhoto(userId);
          } catch (_) {
            // Foto indirilemedi: siluet kalir.
          }
        }
        return HeaderProfileState(
          userId: userId,
          role: role,
          subject: subject.isEmpty ? null : subject,
          photoUrl: key,
          photoBytes: photoBytes,
        );
      case HeaderRole.student:
        final repo = _students;
        if (repo == null) break;
        final profile = await repo.getByUser(userId);
        final grade = profile?.gradeLevel.trim();
        return HeaderProfileState(
          userId: userId,
          role: role,
          gradeLevel: (grade == null || grade.isEmpty) ? null : grade,
        );
      case HeaderRole.parent:
        final repo = _parents;
        if (repo == null) break;
        final children = await repo.listChildren(userId);
        return HeaderProfileState(
          userId: userId,
          role: role,
          childCount: children.where((c) => c.isApproved).length,
        );
      case HeaderRole.other:
        break;
    }
    return HeaderProfileState(userId: userId, role: role);
  }
}
