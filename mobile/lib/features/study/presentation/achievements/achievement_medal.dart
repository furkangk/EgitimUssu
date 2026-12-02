import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/achievements/achievement_logic.dart';
import 'package:flutter/material.dart';

/// Tür → (zemin, ön) renk. Kilitli rozet bu renkleri yalnız halkada kullanır.
(Color, Color) badgeColors(BadgeKind kind) => switch (kind) {
  BadgeKind.streak => (AppColors.warningSurfaceStrong, AppColors.warningText),
  BadgeKind.studyTime => (AppColors.tealSurface, AppColors.tealText),
  BadgeKind.sessions => (AppColors.primaryLight, AppColors.primary),
  BadgeKind.tests => (AppColors.purpleSurface, AppColors.purpleText),
  BadgeKind.other => (AppColors.primaryLight, AppColors.primary),
};

/// Sunucu `iconKey` → ikon (bilinmeyen anahtar kupa).
IconData badgeIcon(String? key) => switch (key) {
  'flag' => Icons.flag_outlined,
  'event_repeat' => Icons.event_repeat,
  'local_fire_department' || 'fire' => Icons.local_fire_department_outlined,
  'whatshot' => Icons.whatshot_outlined,
  'schedule' || 'clock' => Icons.schedule,
  'military_tech' => Icons.military_tech_outlined,
  'quiz' => Icons.quiz_outlined,
  'fact_check' => Icons.fact_check_outlined,
  _ => Icons.emoji_events_outlined,
};

/// Rozet madalyonu: kazanılmışta tür renginde daire + ikon; kilitlide gri
/// daire, beyaz kilit rozeti ve çevresinde tür renginde ilerleme halkası.
/// [size] halkanın dış ölçüsüdür; daire 14px küçüktür.
class AchievementMedal extends StatelessWidget {
  const AchievementMedal({
    super.key,
    required this.achievement,
    required this.size,
    this.newLabel,
  });

  final StudyAchievement achievement;
  final double size;

  /// Verilirse sağ üstte "Yeni" hapı.
  final String? newLabel;

  @override
  Widget build(BuildContext context) {
    final bool earned = achievement.earned;
    final (Color bg, Color fg) = badgeColors(badgeKindOf(achievement.category));
    final double inner = size - 14;
    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: <Widget>[
            if (!earned)
              SizedBox(
                width: size,
                height: size,
                child: CircularProgressIndicator(
                  value: badgePercent(achievement) / 100,
                  strokeWidth: 4,
                  strokeCap: StrokeCap.round,
                  backgroundColor: AppColors.navBorder,
                  color: fg,
                ),
              ),
            Container(
              width: inner,
              height: inner,
              decoration: BoxDecoration(
                color: earned ? bg : AppColors.tabBackground,
                shape: BoxShape.circle,
              ),
              child: Icon(
                badgeIcon(achievement.iconKey),
                size: inner * 0.46,
                color: earned ? fg : AppColors.textSecondary,
              ),
            ),
            if (!earned)
              Positioned(
                right: 2,
                bottom: 2,
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Icon(
                    Icons.lock_outline_rounded,
                    size: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            if (newLabel != null)
              Positioned(
                top: -4,
                right: -10,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.amber,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppColors.surface, width: 2),
                  ),
                  child: Text(
                    newLabel!,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: AppColors.amberInk,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
