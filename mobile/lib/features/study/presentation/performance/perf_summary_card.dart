import 'dart:math' as math;

import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/home/week_card.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/performance/performance_logic.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

/// Genel özet kartı (PF1-B): dönemin çalışma süresi ile çözülen soruların
/// doğru / yanlış / boş dağılımı. Farklı testlerin neti tek ortalamada
/// karıştırılmaz; ortak ölçü "net oranı"dır.
class PerfSummaryCard extends StatelessWidget {
  const PerfSummaryCard({super.key, required this.summary});

  final PerfSummary summary;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final int? ratio = summary.netRatioPercent;
    final bool hasTests = summary.questions > 0;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: _Figure(
                  label: l10n.perf_studyTime,
                  value: homeDuration(l10n, summary.minutes),
                  sub: l10n.perf_daysSessions(
                    summary.days,
                    summary.sessionCount,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _Figure(
                  label: l10n.perf_questionsSolved,
                  value: '${summary.questions}',
                  sub: ratio == null
                      ? l10n.perf_noTestsInPeriod
                      : l10n.perf_netRatio(ratio),
                ),
              ),
            ],
          ),
          if (hasTests) ...<Widget>[
            const SizedBox(height: 14),
            AnswerSplitBar(
              correct: summary.correct,
              wrong: summary.wrong,
              blank: summary.blank,
              total: summary.questions,
            ),
            const SizedBox(height: 8),
            Text(
              l10n.perf_answerSplit(
                summary.correct,
                summary.wrong,
                summary.blank,
              ),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textBody,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.label, required this.value, required this.sub});

  final String label;
  final String value;
  final String sub;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 22,
            height: 28 / 22,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          sub,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

/// Doğru / yanlış / boş çubuğu. Sayıları yanındaki metin söyler; çubuk yalnız
/// oranı gösterir, bu yüzden ekran okuyucudan gizlidir.
class AnswerSplitBar extends StatelessWidget {
  const AnswerSplitBar({
    super.key,
    required this.correct,
    required this.wrong,
    required this.blank,
    required this.total,
  });

  final int correct;
  final int wrong;
  final int blank;
  final int total;

  @override
  Widget build(BuildContext context) {
    final int right = math.max(correct, 0);
    final int miss = math.max(wrong, 0);
    // Kayıtlı toplam doğru + yanlıştan küçükse (bozuk veri) çubuk taşmasın.
    final int rest = math.max(math.max(total, right + miss) - right - miss, 0);
    final List<(int, Color)> parts = <(int, Color)>[
      (right, AppColors.successText),
      (miss, AppColors.accentRed),
      (rest, AppColors.dashedBorder),
    ].where(((int, Color) p) => p.$1 > 0).toList();
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: SizedBox(
          height: 8,
          child: parts.isEmpty
              ? const ColoredBox(color: AppColors.dashedBorder)
              : Row(
                  children: <Widget>[
                    for (int i = 0; i < parts.length; i++) ...<Widget>[
                      if (i > 0) const SizedBox(width: 2),
                      Expanded(
                        flex: parts[i].$1,
                        child: ColoredBox(
                          color: parts[i].$2,
                          child: const SizedBox.expand(),
                        ),
                      ),
                    ],
                  ],
                ),
        ),
      ),
    );
  }
}

/// Net farkı hapı: artış yeşil, düşüş kırmızı, değişmediyse nötr. Renk tek başına
/// anlam taşımaz; işaret metnin içindedir.
class PerfDiffPill extends StatelessWidget {
  const PerfDiffPill({
    super.key,
    required this.diff,
    required this.label,
    this.semanticsLabel,
  });

  final double diff;
  final String label;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final (Color background, Color foreground) = diff > 0
        ? (AppColors.successSurface, AppColors.successText)
        : diff < 0
        ? (AppColors.errorSurfaceStrong, AppColors.errorText)
        : (AppColors.tabBackground, AppColors.textBody);
    return Semantics(
      label: semanticsLabel,
      excludeSemantics: semanticsLabel != null,
      child: Container(
        constraints: const BoxConstraints(minHeight: 24),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: foreground,
            fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}
