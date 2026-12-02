import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/reporting/presentation/analysis/analysis_format.dart';
import 'package:egitim_ussu_mobile/features/reporting/presentation/analysis/analysis_logic.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

/// AN3 "Derslerde net oranı · {bu ay}": her ders bir satır; önceki aya göre
/// puan farkı (iki ayın oranından), dokununca son üç ayın mini sütunları ve
/// "{Ders} konularına bak". Aynı anda tek satır açık; ilk satır açık başlar.
class AnalysisSubjectsCard extends StatefulWidget {
  const AnalysisSubjectsCard({
    super.key,
    required this.trends,
    required this.now,
    required this.onOpenTopics,
  });

  final List<SubjectTrend> trends;
  final DateTime now;
  final ValueChanged<String> onOpenTopics;

  @override
  State<AnalysisSubjectsCard> createState() => _AnalysisSubjectsCardState();
}

class _AnalysisSubjectsCardState extends State<AnalysisSubjectsCard> {
  bool _touched = false;
  String? _open;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String locale = l10n.localeName;
    final String? open = _touched
        ? _open
        : (widget.trends.isEmpty ? null : widget.trends.first.subject);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      decoration: analysisCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            l10n.analysis_subjectsTitle(analysisMonthLong(locale, widget.now)),
            style: const TextStyle(
              fontSize: 12,
              height: 16 / 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            l10n.analysis_subjectsHint,
            style: const TextStyle(
              fontSize: 13,
              height: 18 / 13,
              fontWeight: FontWeight.w500,
              color: AppColors.textBody,
            ),
          ),
          const SizedBox(height: 6),
          for (int i = 0; i < widget.trends.length; i++)
            _SubjectRow(
              trend: widget.trends[i],
              now: widget.now,
              open: widget.trends[i].subject == open,
              last: i == widget.trends.length - 1,
              onToggle: () => setState(() {
                _touched = true;
                _open = widget.trends[i].subject == open
                    ? null
                    : widget.trends[i].subject;
              }),
              onOpenTopics: () => widget.onOpenTopics(widget.trends[i].subject),
            ),
        ],
      ),
    );
  }
}

class _SubjectRow extends StatelessWidget {
  const _SubjectRow({
    required this.trend,
    required this.now,
    required this.open,
    required this.last,
    required this.onToggle,
    required this.onOpenTopics,
  });

  final SubjectTrend trend;
  final DateTime now;
  final bool open;
  final bool last;
  final VoidCallback onToggle;
  final VoidCallback onOpenTopics;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String locale = l10n.localeName;
    final SubjectMonth? cur = trend.current;
    final SubjectMonth? prev = trend.previous;
    final String sub;
    if (cur != null && prev != null) {
      sub = l10n.analysis_compare(
        analysisMonthLong(locale, DateTime(prev.year, prev.month)),
        prev.percent,
        analysisMonthLong(locale, DateTime(cur.year, cur.month)),
        cur.percent,
      );
    } else if (cur != null) {
      sub = l10n.analysis_firstResult(
        analysisMonthLong(locale, now),
        cur.testCount,
      );
    } else {
      final SubjectMonth earlier = trend.lastEarlier!;
      sub = l10n.analysis_noTestThisMonth(
        analysisMonthLong(locale, now),
        analysisMonthLong(locale, DateTime(earlier.year, earlier.month)),
        earlier.percent,
      );
    }
    final int? delta = trend.deltaPoints;

    return DecoratedBox(
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(bottom: BorderSide(color: AppColors.divider)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Semantics(
            button: true,
            expanded: open,
            child: InkWell(
              onTap: onToggle,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 60),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              trend.subject,
                              style: const TextStyle(
                                fontSize: 15,
                                height: 20 / 15,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              sub,
                              style: const TextStyle(
                                fontSize: 12,
                                height: 16 / 12,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (delta != null) ...<Widget>[
                        const SizedBox(width: 8),
                        _DeltaPill(delta: delta),
                      ],
                      const SizedBox(width: 10),
                      ConstrainedBox(
                        constraints: const BoxConstraints(minWidth: 44),
                        child: Text(
                          cur == null
                              ? '—'
                              : l10n.analysis_percent(cur.percent),
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontSize: 16,
                            height: 20 / 16,
                            fontWeight: FontWeight.w800,
                            color: cur == null
                                ? AppColors.textSecondary
                                : AppColors.textPrimary,
                            fontFeatures: const <FontFeature>[
                              FontFeature.tabularFigures(),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      AnimatedRotation(
                        turns: open ? 0.5 : 0,
                        duration: const Duration(milliseconds: 200),
                        child: const Icon(
                          Icons.expand_more_rounded,
                          size: 20,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (open)
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  _MonthBars(trend: trend, now: now),
                  Semantics(
                    link: true,
                    child: InkWell(
                      onTap: onOpenTopics,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 44),
                        child: Row(
                          children: <Widget>[
                            Flexible(
                              child: Text(
                                l10n.analysis_topicsLink(trend.subject),
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.infoText,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.chevron_right_rounded,
                              size: 18,
                              color: AppColors.infoText,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _DeltaPill extends StatelessWidget {
  const _DeltaPill({required this.delta});

  final int delta;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    if (delta == 0) {
      return AnalysisPill(
        text: l10n.analysis_deltaSame,
        background: AppColors.tabBackground,
        foreground: AppColors.textBody,
      );
    }
    final bool up = delta > 0;
    return AnalysisPill(
      text: l10n.analysis_deltaPoints('${up ? '+' : '−'}${delta.abs()}'),
      semanticsLabel: up
          ? l10n.analysis_deltaUpAria(delta.abs())
          : l10n.analysis_deltaDownAria(delta.abs()),
      background: up ? AppColors.successSurface : AppColors.errorSurfaceStrong,
      foreground: up ? AppColors.successText : AppColors.errorText,
    );
  }
}

/// Son üç ayın net oranı: değer, sütun, ay, test sayısı.
class _MonthBars extends StatelessWidget {
  const _MonthBars({required this.trend, required this.now});

  final SubjectTrend trend;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String locale = l10n.localeName;
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 10),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: <Widget>[
          for (int j = 0; j < 3; j++)
            Expanded(
              child: Builder(
                builder: (BuildContext context) {
                  final SubjectMonth? cell = trend.months[j];
                  final bool isCurrent = j == 2;
                  final DateTime month = DateTime(now.year, now.month - 2 + j);
                  return Column(
                    children: <Widget>[
                      Text(
                        cell == null
                            ? '—'
                            : l10n.analysis_percent(cell.percent),
                        style: TextStyle(
                          fontSize: 13,
                          height: 18 / 13,
                          fontWeight: isCurrent
                              ? FontWeight.w800
                              : FontWeight.w600,
                          color: cell == null
                              ? AppColors.textSecondary
                              : AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      SizedBox(
                        height: 64,
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: Container(
                            width: 28,
                            height: cell == null
                                ? 2
                                : (cell.percent / 100 * 64)
                                      .roundToDouble()
                                      .clamp(4.0, 64.0),
                            decoration: BoxDecoration(
                              color: cell == null
                                  ? AppColors.dashedBorder
                                  : isCurrent
                                  ? AppColors.primary
                                  : AppColors.accentBlue,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(4),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        analysisMonthShort(locale, month),
                        style: const TextStyle(
                          fontSize: 12,
                          height: 16 / 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        cell == null
                            ? l10n.analysis_noResult
                            : l10n.analysis_monthTests(cell.testCount),
                        style: const TextStyle(
                          fontSize: 11,
                          height: 14 / 11,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
