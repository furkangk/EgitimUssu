import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/core/theme/app_shadows.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/timer/timer_accumulator.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/timer/timer_form_parts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/timer/timer_math.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

/// K6 "Özet" (Bitir sonrası): yeşil onay dairesi, "Çalışma kaydedildi", ders;
/// Net çalışma / Toplam süre / Mola / Hedef satırları ve **Kayıtlarıma git**.
/// Süreler kronometrede canlı izlenen saniye hassas değerlerdir.
class TimerSummaryView extends StatelessWidget {
  const TimerSummaryView({
    super.key,
    required this.summary,
    required this.netSeconds,
    required this.breakSeconds,
    required this.breakCount,
    required this.targetMinutes,
    required this.onGoToRecords,
  });

  final StudySession summary;
  final int netSeconds;
  final int breakSeconds;
  final int breakCount;

  /// Seçilen hedef (dk); yoksa Hedef satırı gösterilmez.
  final int? targetMinutes;
  final VoidCallback onGoToRecords;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String? topic = summary.topic;
    final String subject = topic == null || topic.isEmpty
        ? summary.subject
        : '${summary.subject} · $topic';
    final int? target = targetMinutes;
    final bool hasTarget = target != null && target > 0;
    final bool reached = hasTarget && netSeconds >= target * 60;
    final double bottom = MediaQuery.paddingOf(context).bottom;

    return ListView(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 24 + bottom),
      children: <Widget>[
        Container(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
            boxShadow: AppShadows.soft,
          ),
          child: Column(
            children: <Widget>[
              Container(
                width: 56,
                height: 56,
                decoration: const BoxDecoration(
                  color: AppColors.successSurface,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_rounded,
                  size: 28,
                  color: AppColors.successText,
                ),
              ),
              const SizedBox(height: 12),
              Semantics(
                header: true,
                child: Text(
                  l10n.krono_saved,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 22,
                    height: 28 / 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                subject,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  height: 20 / 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 20),
              _SummaryRow(
                label: l10n.krono_net,
                value: formatClock(netSeconds),
                weight: FontWeight.w800,
              ),
              _SummaryRow(
                label: l10n.krono_total,
                value: formatClock(
                  TimerAccumulator(
                    studySeconds: netSeconds,
                    breakSeconds: breakSeconds,
                  ).totalSeconds,
                ),
              ),
              _SummaryRow(
                label: l10n.krono_break,
                value: l10n.krono_breakCount(
                  breakCount,
                  formatClock(breakSeconds),
                ),
              ),
              if (hasTarget)
                _SummaryRow(
                  label: l10n.krono_goal,
                  value: reached
                      ? l10n.krono_goalReached
                      : l10n.krono_goalPercent(
                          targetPercent(
                            elapsedSeconds: netSeconds,
                            targetMinutes: target,
                          ),
                        ),
                  color: reached ? AppColors.successText : null,
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        TimerPrimaryButton(
          key: const Key('krono-go-records'),
          label: l10n.krono_goToRecords,
          onPressed: onGoToRecords,
        ),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.weight = FontWeight.w700,
    this.color,
  });

  final String label;
  final String value;
  final FontWeight weight;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.divider)),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: weight,
              color: color ?? AppColors.textPrimary,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
