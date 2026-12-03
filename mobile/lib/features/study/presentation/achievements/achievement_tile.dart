import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/achievements/achievement_logic.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/achievements/achievement_medal.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// R2 vitrin kutusu: madalyon, ad ve alt satır (kazanıldıysa kısa tarih ya
/// da "Bugün", kilitliyse "%61"). Seçili kutu 2px lacivert kenarlıdır.
class AchievementTile extends StatelessWidget {
  const AchievementTile({
    super.key,
    required this.achievement,
    required this.selected,
    required this.now,
    required this.onTap,
  });

  final StudyAchievement achievement;
  final bool selected;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String locale = Localizations.localeOf(context).toString();
    final StudyAchievement a = achievement;
    final bool today = earnedToday(a, now);
    final int pct = badgePercent(a);
    final String? longDate = a.earnedOnUtc == null
        ? null
        : DateFormat('d MMMM', locale).format(a.earnedOnUtc!.toLocal());
    final String sub = !a.earned
        ? l10n.badge_percent(pct)
        : today
        ? l10n.badge_today
        : a.earnedOnUtc == null
        ? l10n.badge_hapEarnedNoDate
        : DateFormat('d MMM', locale).format(a.earnedOnUtc!.toLocal());
    final String semantic = a.earned
        ? l10n.badge_tileEarned(
            a.title,
            today ? l10n.badge_today : (longDate ?? l10n.badge_hapEarnedNoDate),
          )
        : l10n.badge_tileLocked(a.title, pct);
    return Semantics(
      button: true,
      selected: selected,
      label: semantic,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          key: Key('badge-tile-${a.code}'),
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 12, 6, 10),
            child: Column(
              children: <Widget>[
                AchievementMedal(
                  achievement: a,
                  size: 68,
                  newLabel: today ? l10n.badge_new : null,
                ),
                const SizedBox(height: 8),
                Text(
                  a.title,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 17 / 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  sub,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    height: 14 / 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                    fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
