import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/reporting/domain/reporting_contracts.dart';
import 'package:egitim_ussu_mobile/features/reporting/presentation/analysis/analysis_format.dart';
import 'package:egitim_ussu_mobile/features/reporting/presentation/analysis/analysis_logic.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/home/week_card.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

const double _barAreaHeight = 120;

/// AN3 grafik kartı: Süre / Çalışma / Test ölçüsü, 8 hafta / 6 ay dönemi,
/// dokunulan sütunun değeri ve tamamlanan sütunların ortalamasına göre farkı.
/// Paylaşılmayan türün ölçüsü hiç gösterilmez.
class AnalysisChartCard extends StatefulWidget {
  const AnalysisChartCard({
    super.key,
    required this.weeks,
    required this.now,
    required this.studyShared,
    required this.testsShared,
    required this.studentName,
  });

  final List<StudentStudyWeek> weeks;
  final DateTime now;
  final bool studyShared;
  final bool testsShared;

  /// "Paylaşmıyor" notunda geçen ad.
  final String studentName;

  @override
  State<AnalysisChartCard> createState() => _AnalysisChartCardState();
}

class _AnalysisChartCardState extends State<AnalysisChartCard> {
  AnalysisMetric? _metric;
  AnalysisRange _range = AnalysisRange.weeks;
  int? _selected;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String locale = l10n.localeName;
    final List<AnalysisMetric> metrics = availableMetrics(
      studyShared: widget.studyShared,
      testsShared: widget.testsShared,
    );
    if (metrics.isEmpty) return const SizedBox.shrink();
    final AnalysisMetric metric = metrics.contains(_metric)
        ? _metric!
        : metrics.first;
    final bool weekly = _range == AnalysisRange.weeks;
    final List<AnalysisBucket> buckets = weekly
        ? weeklyBuckets(widget.weeks, widget.now)
        : monthlyBuckets(widget.weeks, widget.now);
    final int last = buckets.length - 1;
    final int selected = _selected == null || _selected! > last
        ? last
        : _selected!;
    final AnalysisBucket current = buckets[selected];
    final double avg = completedAverage(buckets, metric);
    final double max = buckets
        .map((AnalysisBucket b) => b.valueOf(metric).toDouble())
        .fold<double>(avg > 1 ? avg : 1, (double a, double b) => b > a ? b : a);

    String valueText(double v) => switch (metric) {
      AnalysisMetric.minutes => homeDuration(l10n, v.round()),
      AnalysisMetric.sessions => l10n.analysis_sessionsValue(
        analysisNumber(locale, v),
      ),
      AnalysisMetric.tests => l10n.analysis_testsValue(
        analysisNumber(locale, v),
      ),
    };

    String bucketLabel(AnalysisBucket b) {
      if (weekly) {
        final String range = analysisWeekRange(locale, b.start);
        return b.isCurrent ? l10n.analysis_thisWeek(range) : range;
      }
      final String month = analysisMonthLong(locale, b.start);
      return b.isCurrent ? l10n.analysis_monthOngoing(month) : month;
    }

    final AnalysisPill pill = _pill(l10n, current, metric, avg, valueText);
    final String metricLabel = _metricLabel(l10n, metric);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: analysisCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (metrics.length > 1) ...<Widget>[
            _MetricSegment(
              label: l10n.analysis_metricGroup,
              options: <(String, bool, VoidCallback)>[
                for (final AnalysisMetric m in metrics)
                  (
                    _metricLabel(l10n, m),
                    m == metric,
                    () => setState(() => _metric = m),
                  ),
              ],
            ),
            const SizedBox(height: 14),
          ],
          if (!widget.studyShared) ...<Widget>[
            Text(
              l10n.analysis_studyHiddenNote(widget.studentName),
              style: const TextStyle(
                fontSize: 13,
                height: 18 / 13,
                fontWeight: FontWeight.w500,
                color: AppColors.textBody,
              ),
            ),
            const SizedBox(height: 14),
          ],
          // Geniş ekranda değer solda, dönem düğmesi sağda; dar ekranda ya da
          // büyük yazı boyutunda düğme değerin altına iner. Karar yalnız
          // genişliğe/yazı ölçeğine bağlı: sütun seçince düğme yer değiştirmez.
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final Widget value = Semantics(
                liveRegion: true,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      bucketLabel(current),
                      style: const TextStyle(
                        fontSize: 12,
                        height: 16 / 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      valueText(current.valueOf(metric).toDouble()),
                      style: const TextStyle(
                        fontSize: 28,
                        height: 34 / 28,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        fontFeatures: <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    pill,
                  ],
                ),
              );
              final Widget toggle = _RangeToggle(
                label: l10n.analysis_rangeGroup,
                options: <(String, bool, VoidCallback)>[
                  (
                    l10n.analysis_range8Weeks,
                    weekly,
                    () => setState(() {
                      _range = AnalysisRange.weeks;
                      _selected = null;
                    }),
                  ),
                  (
                    l10n.analysis_range6Months,
                    !weekly,
                    () => setState(() {
                      _range = AnalysisRange.months;
                      _selected = null;
                    }),
                  ),
                ],
              );
              final bool stacked =
                  constraints.maxWidth < 280 ||
                  MediaQuery.textScalerOf(context).scale(14) > 14 * 1.3;
              if (stacked) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[value, const SizedBox(height: 12), toggle],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(child: value),
                  const SizedBox(width: 12),
                  toggle,
                ],
              );
            },
          ),
          const SizedBox(height: 14),
          Semantics(
            label: l10n.analysis_chartHint(
              weekly ? l10n.analysis_last8Weeks : l10n.analysis_last6Months,
              metricLabel,
            ),
            child: SizedBox(
              height: _barAreaHeight + 6 + 18,
              child: Stack(
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      for (int i = 0; i < buckets.length; i++)
                        Expanded(
                          child: _Bar(
                            label: weekly
                                ? analysisWeekShort(locale, buckets[i].start)
                                : analysisMonthShort(locale, buckets[i].start),
                            semanticsLabel:
                                '${bucketLabel(buckets[i])}, '
                                '${valueText(buckets[i].valueOf(metric).toDouble())}',
                            value: buckets[i].valueOf(metric).toDouble(),
                            max: max,
                            width: weekly ? 20 : 28,
                            selected: i == selected,
                            onTap: () => setState(() => _selected = i),
                          ),
                        ),
                    ],
                  ),
                  if (avg > 0)
                    Positioned(
                      left: 0,
                      right: 0,
                      top:
                          _barAreaHeight - (avg / max * _barAreaHeight).round(),
                      child: IgnorePointer(
                        child: Container(height: 1, color: AppColors.textBody),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              Container(width: 16, height: 1, color: AppColors.textBody),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  weekly
                      ? l10n.analysis_avgWeekly(valueText(avg), last)
                      : l10n.analysis_avgMonthly(valueText(avg), last),
                  style: const TextStyle(
                    fontSize: 12,
                    height: 16 / 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textBody,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _metricLabel(AppLocalizations l10n, AnalysisMetric m) => switch (m) {
    AnalysisMetric.minutes => l10n.analysis_metricMinutes,
    AnalysisMetric.sessions => l10n.analysis_metricSessions,
    AnalysisMetric.tests => l10n.analysis_metricTests,
  };

  AnalysisPill _pill(
    AppLocalizations l10n,
    AnalysisBucket bucket,
    AnalysisMetric metric,
    double avg,
    String Function(double) valueText,
  ) {
    if (bucket.isCurrent) {
      return AnalysisPill(
        text: _range == AnalysisRange.weeks
            ? l10n.analysis_weekOngoingPill
            : l10n.analysis_monthOngoingPill,
        background: AppColors.tabBackground,
        foreground: AppColors.textBody,
      );
    }
    final double diff = bucket.valueOf(metric) - avg;
    final bool same = metric == AnalysisMetric.minutes
        ? diff.abs().round() == 0
        : diff.abs() < 0.05;
    if (same) {
      return AnalysisPill(
        text: l10n.analysis_avgEqual,
        background: AppColors.tabBackground,
        foreground: AppColors.textBody,
      );
    }
    final String magnitude = valueText(diff.abs());
    return diff > 0
        ? AnalysisPill(
            text: l10n.analysis_avgAbove(magnitude),
            background: AppColors.successSurface,
            foreground: AppColors.successText,
          )
        : AnalysisPill(
            text: l10n.analysis_avgBelow(magnitude),
            background: AppColors.warningSurfaceStrong,
            foreground: AppColors.warningText,
          );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.label,
    required this.semanticsLabel,
    required this.value,
    required this.max,
    required this.width,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String semanticsLabel;
  final double value;
  final double max;
  final double width;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final double height = value <= 0
        ? 2.0
        : (value / max * _barAreaHeight).roundToDouble().clamp(
            4.0,
            _barAreaHeight,
          );
    final Color color = value <= 0
        ? AppColors.dashedBorder
        : selected
        ? AppColors.primary
        : AppColors.accentTeal;
    return Semantics(
      button: true,
      selected: selected,
      label: semanticsLabel,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Column(
          children: <Widget>[
            SizedBox(
              height: _barAreaHeight,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  width: width,
                  height: height,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(4),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 18,
              child: Center(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.visible,
                  softWrap: false,
                  style: TextStyle(
                    fontSize: 11,
                    height: 14 / 11,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                    color: selected
                        ? AppColors.primary
                        : AppColors.textSecondary,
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

/// Gri zeminli segment (PF1 dönem düğmesiyle aynı görünüm).
class _MetricSegment extends StatelessWidget {
  const _MetricSegment({required this.label, required this.options});

  final String label;
  final List<(String, bool, VoidCallback)> options;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      container: true,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColors.tabBackground,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: <Widget>[
            for (int i = 0; i < options.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(width: 4),
              Expanded(
                child: _SegmentButton(
                  text: options[i].$1,
                  selected: options[i].$2,
                  onTap: options[i].$3,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.text,
    required this.selected,
    required this.onTap,
  });

  final String text;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(9);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.surface : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: selected ? AppColors.border : Colors.transparent,
          ),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: SizedBox(
            height: 44,
            child: Center(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: selected ? AppColors.primary : AppColors.textBody,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Çerçeveli iki düğme: "8 hafta | 6 ay"; seçili olan lacivert.
class _RangeToggle extends StatelessWidget {
  const _RangeToggle({required this.label, required this.options});

  final String label;
  final List<(String, bool, VoidCallback)> options;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      container: true,
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(12),
        ),
        clipBehavior: Clip.antiAlias,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (final (String text, bool selected, VoidCallback onTap)
                in options)
              Semantics(
                button: true,
                selected: selected,
                child: Material(
                  color: selected ? AppColors.primary : AppColors.surface,
                  child: InkWell(
                    onTap: onTap,
                    child: Container(
                      height: 44,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      alignment: Alignment.center,
                      child: Text(
                        text,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: selected
                              ? AppColors.surface
                              : AppColors.textBody,
                        ),
                      ),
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
