import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/achievements/achievement_format.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/achievements/achievement_logic.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/achievements/achievement_medal.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/timer/timer_form_parts.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// R2 üst kartı: "6 / 10 rozet kazandın" + 10 parçalı çubuk, seçili rozetin
/// madalyonu, adı, durum hapı ve açıklaması; kilitliyse ilerleme ve
/// "Çalışmaya başla" / "Deneme gir" düğmesi.
class AchievementSpotlight extends StatelessWidget {
  const AchievementSpotlight({
    super.key,
    required this.items,
    required this.selected,
    required this.now,
    required this.onAction,
  });

  final List<StudyAchievement> items;
  final StudyAchievement selected;
  final DateTime now;

  /// Kilitli rozetin düğmesi; tür `TestPerformance` ise deneme girişi.
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String locale = Localizations.localeOf(context).toString();
    final int earnedCount = items
        .where((StudyAchievement a) => a.earned)
        .length;
    final StudyAchievement a = selected;
    final BadgeKind kind = badgeKindOf(a.category);
    final (Color _, Color fg) = badgeColors(kind);
    final bool today = earnedToday(a, now);
    final int pct = badgePercent(a);

    final String hap;
    final Color hapBg;
    final Color hapFg;
    if (a.earned) {
      hap = today
          ? l10n.badge_hapNew
          : a.earnedOnUtc == null
          ? l10n.badge_hapEarnedNoDate
          : l10n.badge_hapEarned(
              DateFormat('d MMMM', locale).format(a.earnedOnUtc!.toLocal()),
            );
      hapBg = today ? AppColors.warningSurfaceStrong : AppColors.successSurface;
      hapFg = today ? AppColors.warningText : AppColors.successText;
    } else {
      hap = l10n.badge_hapLocked(pct);
      hapBg = AppColors.tabBackground;
      hapFg = AppColors.textBody;
    }

    final String left = badgeLeft(l10n, a);
    final String text = a.earned
        ? a.description
        : <String>[
            badgeHow(l10n, a),
            if (left.isNotEmpty) '$left.',
            if (kind == BadgeKind.streak) l10n.badge_streakNote,
          ].join(' ');

    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text.rich(
              TextSpan(
                children: <InlineSpan>[
                  TextSpan(
                    text: l10n.badge_countOf(earnedCount, items.length),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  TextSpan(text: ' ${l10n.badge_earnedSuffix}'),
                ],
              ),
              style: const TextStyle(
                fontSize: 13,
                height: 18 / 13,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
                fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 8),
            ExcludeSemantics(
              child: Row(
                children: <Widget>[
                  for (int i = 0; i < items.length; i++) ...<Widget>[
                    if (i > 0) const SizedBox(width: 3),
                    Expanded(
                      child: Container(
                        height: 6,
                        decoration: BoxDecoration(
                          color: i < earnedCount
                              ? AppColors.accentOrange
                              : AppColors.border,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: <Widget>[
                AchievementMedal(achievement: a, size: 76),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        a.title,
                        style: const TextStyle(
                          fontSize: 18,
                          height: 24 / 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        constraints: const BoxConstraints(minHeight: 24),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: hapBg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          hap,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: hapFg,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              text,
              style: const TextStyle(
                fontSize: 14,
                height: 20 / 14,
                fontWeight: FontWeight.w500,
                color: AppColors.textBody,
              ),
            ),
            if (!a.earned) ...<Widget>[
              const SizedBox(height: 12),
              Semantics(
                label: l10n.badge_progressLabel(a.title),
                value: l10n.badge_percent(pct),
                excludeSemantics: true,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: pct / 100,
                    minHeight: 8,
                    backgroundColor: AppColors.navBorder,
                    color: fg,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.badge_ratio(
                  badgeAmount(l10n, kind, a.currentValue),
                  badgeAmount(l10n, kind, a.threshold),
                ),
                style: const TextStyle(
                  fontSize: 12,
                  height: 16 / 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textBody,
                  fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 12),
              TimerPrimaryButton(
                key: const Key('badge-cta'),
                label: kind == BadgeKind.tests
                    ? l10n.badge_enterTest
                    : l10n.badge_startStudy,
                minHeight: 48,
                onPressed: onAction,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
