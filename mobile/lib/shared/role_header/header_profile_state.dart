import 'dart:typed_data';

import 'package:equatable/equatable.dart';

/// Rol basligi (1D) icin rol onceligi: Teacher > Student > Parent > diger.
enum HeaderRole { teacher, student, parent, other }

HeaderRole headerRoleOf(List<String> roles) {
  if (roles.contains('Teacher')) return HeaderRole.teacher;
  if (roles.contains('Student')) return HeaderRole.student;
  if (roles.contains('Parent')) return HeaderRole.parent;
  return HeaderRole.other;
}

/// Basligin haplari ve avatari icin gereken, uygulama genelinde paylasilan veri.
class HeaderProfileState extends Equatable {
  const HeaderProfileState({
    this.userId,
    this.role = HeaderRole.other,
    this.subject,
    this.gradeLevel,
    this.childCount,
    this.photoUrl,
    this.photoBytes,
  });

  final String? userId;
  final HeaderRole role;
  final String? subject;
  final String? gradeLevel;
  final int? childCount;

  /// Ogretmen profilindeki foto anahtari (sunucu indirme rotasi).
  final String? photoUrl;

  /// `downloadProfilePhoto` ile indirilen foto baytlari (yoksa siluet).
  final Uint8List? photoBytes;

  @override
  List<Object?> get props => <Object?>[
    userId,
    role,
    subject,
    gradeLevel,
    childCount,
    photoUrl,
    photoBytes,
  ];
}
