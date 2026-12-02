import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

/// Öğretmenin baş harf avatarı (foto varsa foto). Ton öğretmen kimliğinden
/// türetilir; aynı öğretmen listede ve ayrıntıda aynı rengi alır.
class TeacherAvatar extends StatelessWidget {
  const TeacherAvatar({
    super.key,
    required this.teacherUserId,
    required this.name,
    this.photoUrl,
    this.size = 48,
  });

  final String teacherUserId;
  final String name;
  final String? photoUrl;
  final double size;

  static const List<(Color, Color)> _tones = <(Color, Color)>[
    (AppColors.primaryLight, AppColors.primary),
    (AppColors.tealSurface, AppColors.tealText),
    (AppColors.warningSurfaceStrong, AppColors.warningText),
    (AppColors.purpleSurface, AppColors.purpleText),
  ];

  (Color, Color) get _tone {
    final int sum = teacherUserId.codeUnits.fold<int>(
      0,
      (int total, int unit) => total + unit,
    );
    return _tones[sum % _tones.length];
  }

  String get _initials {
    final List<String> parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((String p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final (Color background, Color foreground) = _tone;
    final Widget initials = Text(
      _initials,
      maxLines: 1,
      textScaler: TextScaler.noScaling,
      style: TextStyle(
        color: foreground,
        fontWeight: FontWeight.w800,
        fontSize: size * 0.36,
      ),
    );
    final String? photo = photoUrl;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: background, shape: BoxShape.circle),
        clipBehavior: Clip.antiAlias,
        child: (photo != null && photo.isNotEmpty)
            ? Image.network(
                photo,
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => initials,
              )
            : initials,
      ),
    );
  }
}

/// Doğrulanmış öğretmen rozeti (ekran okuyucu etiketiyle).
class TeacherVerifiedBadge extends StatelessWidget {
  const TeacherVerifiedBadge({super.key, this.size = 16});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: AppLocalizations.of(context).myTeachers_verified,
      excludeSemantics: true,
      child: Icon(
        Icons.verified_rounded,
        size: size,
        color: AppColors.infoText,
      ),
    );
  }
}

/// API `lessonFormat` değerinin yerelleştirilmiş etiketi.
String teacherFormatLabel(AppLocalizations l, String lessonFormat) =>
    switch (lessonFormat) {
      'InPerson' => l.dashboard_modeInPerson,
      'Online' => l.dashboard_modeOnline,
      _ => l.teacherProfile_onlineInPerson,
    };
