import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// Veli ekranlarında çocuğun harfli renkli avatarı (S2 seçici, ÇK1 kartları).
///
/// Renk, onaylı çocuklar listesindeki sıraya göre verilir; böylece aynı çocuk
/// her veli ekranında aynı renkte görünür.
class ChildAvatar extends StatelessWidget {
  const ChildAvatar({
    super.key,
    required this.name,
    required this.colorIndex,
    this.size = 48,
  });

  final String name;
  final int colorIndex;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = childAvatarColors(colorIndex);
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: colors.background,
          shape: BoxShape.circle,
        ),
        child: Text(
          childInitial(name),
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            color: colors.foreground,
            fontSize: size * 0.375,
            fontWeight: FontWeight.w800,
            height: 1,
          ),
        ),
      ),
    );
  }
}

/// Avatar paleti (ÇK1 ile aynı sıra); dört renkten sonra başa sarar.
({Color background, Color foreground}) childAvatarColors(int index) {
  const palette = <({Color background, Color foreground})>[
    (background: AppColors.primaryLight, foreground: AppColors.primary),
    (background: AppColors.tealSurface, foreground: AppColors.tealText),
    (background: AppColors.purpleSurface, foreground: AppColors.purpleText),
    (
      background: AppColors.warningSurfaceStrong,
      foreground: AppColors.warningText,
    ),
  ];
  final i = index < 0 ? 0 : index % palette.length;
  return palette[i];
}

/// İlk adın baş harfi (Türkçe büyük harf); ad boşsa "?".
String childInitial(String name) {
  final trimmed = name.trim();
  if (trimmed.isEmpty) return '?';
  final first = String.fromCharCode(trimmed.runes.first);
  if (first == 'i') return 'İ';
  if (first == 'ı') return 'I';
  return first.toUpperCase();
}
