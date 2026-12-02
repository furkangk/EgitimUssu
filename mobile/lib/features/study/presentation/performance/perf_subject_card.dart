import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/home/week_card.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/performance/net_line_chart.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/performance/perf_summary_card.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/performance/performance_format.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/performance/performance_logic.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Test türünün görünen adı. API sözleşmesindeki dört değer dışında kalanlar
/// (eski kayıtlar, ileride eklenecek türler) "Test" adıyla gösterilir.
String perfTestTypeLabel(AppLocalizations l10n, String testType) {
  switch (testType) {
    case kPerfTypeGeneral:
      return l10n.perf_typeGeneral;
    case kPerfTypeBranch:
      return l10n.perf_typeBranch;
    case kPerfTypeSubject:
      return l10n.perf_typeSubject;
    case kPerfTypeTopic:
      return l10n.perf_typeTopic;
    default:
      return l10n.perf_typeOther;
  }
}

/// Serinin adı: konusu varsa "{konu} · {tür}", yoksa yalnız tür.
String perfSeriesLabel(AppLocalizations l10n, PerfSeries series) {
  final String type = perfTestTypeLabel(l10n, series.testType);
  final String? topic = series.topic;
  return topic == null ? type : l10n.perf_seriesWithTopic(topic, type);
}

/// Ders kartı (PF1-B). Kapalıyken dersin dönemdeki süresini ve son test
/// sonucunu, açıkken net grafiğini, konulara göre süreyi ve iki eylemi gösterir.
class PerfSubjectCard extends StatelessWidget {
  const PerfSubjectCard({
    super.key,
    required this.subject,
    required this.maxMinutes,
    required this.period,
    required this.expanded,
    required this.onToggle,
    required this.seriesKey,
    required this.onSeries,
    required this.pointIndex,
    required this.onPoint,
    required this.targetFor,
    required this.showFreeNote,
    required this.onStudy,
    required this.onAddTest,
    required this.onPlus,
  });

  final PerfSubject subject;

  /// Listedeki en uzun dersin süresi; çubuk ona oranla çizilir.
  final int maxMinutes;
  final PerfPeriod period;
  final bool expanded;
  final VoidCallback onToggle;

  /// Seçili serinin anahtarı; null ise en yeni sonucu olan seri.
  final String? seriesKey;
  final ValueChanged<String> onSeries;

  /// Seçili serinin grafik noktaları içindeki sıra; null ise son sonuç.
  final int? pointIndex;
  final ValueChanged<int> onPoint;
  final double? Function(PerfSeries series) targetFor;
  final bool showFreeNote;
  final VoidCallback onStudy;
  final VoidCallback onAddTest;
  final VoidCallback onPlus;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _Header(
              subject: subject,
              maxMinutes: maxMinutes,
              expanded: expanded,
              limitedHistory: showFreeNote,
              onToggle: onToggle,
            ),
            if (expanded)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    const Divider(height: 1, color: AppColors.divider),
                    const SizedBox(height: 14),
                    if (subject.series.isEmpty && showFreeNote) ...<Widget>[
                      // Eski sonuçlar 30 gün sınırının dışında kalmış olabilir.
                      _Hint(
                        AppLocalizations.of(context).perf_noTestsForSubjectFree,
                      ),
                      const SizedBox(height: 4),
                      PerfFreeNote(onPlus: onPlus),
                    ] else if (subject.series.isEmpty)
                      _Hint(AppLocalizations.of(context).perf_noTestsForSubject)
                    else
                      _SeriesBlock(
                        subject: subject,
                        seriesKey: seriesKey,
                        onSeries: onSeries,
                        pointIndex: pointIndex,
                        onPoint: onPoint,
                        targetFor: targetFor,
                        showFreeNote: showFreeNote,
                        onPlus: onPlus,
                      ),
                    if (subject.topics.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 14),
                      const Divider(height: 1, color: AppColors.divider),
                      const SizedBox(height: 14),
                      _TopicsBlock(subject: subject, period: period),
                    ],
                    const SizedBox(height: 14),
                    _Actions(onStudy: onStudy, onAddTest: onAddTest),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.subject,
    required this.maxMinutes,
    required this.expanded,
    required this.limitedHistory,
    required this.onToggle,
  });

  final PerfSubject subject;
  final int maxMinutes;
  final bool expanded;

  /// Ücretsiz üyelik: liste son 30 günle sınırlı, "test yok" demek yanıltır.
  final bool limitedHistory;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String locale = l10n.localeName;
    final TestResult? last = subject.lastTest;
    final double? diff = subject.lastDiff;
    final String name = subject.name.isEmpty
        ? l10n.perf_noSubject
        : subject.name;
    return Semantics(
      button: true,
      expanded: expanded,
      child: InkWell(
        onTap: onToggle,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: <Widget>[
              ExcludeSemantics(
                child: Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    perfAbbreviation(subject.name),
                    textScaler: TextScaler.noScaling,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    // Ad solda, süre sağda; sığmazsa (dar ekran, büyük yazı)
                    // süre alt satıra iner, ad kelime ortasından bölünmez.
                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        spacing: 8,
                        runSpacing: 2,
                        children: <Widget>[
                          Text(
                            name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              height: 20 / 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            homeDuration(l10n, subject.minutes),
                            style: const TextStyle(
                              fontSize: 14,
                              height: 20 / 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                              fontFeatures: <FontFeature>[
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    _MagnitudeBar(
                      fraction: maxMinutes <= 0
                          ? 0
                          : subject.minutes / maxMinutes,
                      height: 8,
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            last == null
                                ? (limitedHistory
                                      ? l10n.perf_sessionsNoTestFree(
                                          subject.sessionCount,
                                        )
                                      : l10n.perf_sessionsNoTest(
                                          subject.sessionCount,
                                        ))
                                : l10n.perf_sessionsLastNet(
                                    subject.sessionCount,
                                    perfNet(locale, last.net),
                                  ),
                            style: const TextStyle(
                              fontSize: 12,
                              height: 16 / 12,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                        if (diff != null) ...<Widget>[
                          const SizedBox(width: 8),
                          PerfDiffPill(
                            diff: diff,
                            label: diff == 0
                                ? l10n.perf_same
                                : perfSignedNet(locale, diff),
                            semanticsLabel: l10n.perf_diffSemantic(
                              perfSignedNet(locale, diff),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ExcludeSemantics(
                child: AnimatedRotation(
                  turns: expanded ? 0.5 : 0,
                  duration: const Duration(milliseconds: 180),
                  child: const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 22,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Süre çubuğu: tek renk, en uzun olana oranla; veri ucu 4px yuvarlak.
class _MagnitudeBar extends StatelessWidget {
  const _MagnitudeBar({required this.fraction, required this.height});

  final double fraction;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (fraction <= 0) return SizedBox(height: height);
    return ExcludeSemantics(
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: FractionallySizedBox(
          widthFactor: fraction.clamp(0.02, 1.0).toDouble(),
          child: Container(
            height: height,
            decoration: const BoxDecoration(
              color: AppColors.accentTeal,
              borderRadius: BorderRadius.horizontal(right: Radius.circular(4)),
            ),
          ),
        ),
      ),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      fontSize: 13,
      height: 18 / 13,
      fontWeight: FontWeight.w500,
      color: AppColors.textBody,
    ),
  );
}

class _SeriesBlock extends StatelessWidget {
  const _SeriesBlock({
    required this.subject,
    required this.seriesKey,
    required this.onSeries,
    required this.pointIndex,
    required this.onPoint,
    required this.targetFor,
    required this.showFreeNote,
    required this.onPlus,
  });

  final PerfSubject subject;
  final String? seriesKey;
  final ValueChanged<String> onSeries;
  final int? pointIndex;
  final ValueChanged<int> onPoint;
  final double? Function(PerfSeries series) targetFor;
  final bool showFreeNote;
  final VoidCallback onPlus;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String locale = l10n.localeName;
    final PerfSeries current = subject.series.firstWhere(
      (PerfSeries s) => s.key == seriesKey,
      orElse: () => subject.series.first,
    );
    final List<TestResult> points = current.chartPoints;
    final int? picked = pointIndex;
    final int selected = picked == null || picked < 0 || picked >= points.length
        ? points.length - 1
        : picked;
    final TestResult shown = points[selected];
    // Fark, grafikte görünmeyen daha eski bir sonuca göre de hesaplanabilir.
    final int absolute = current.points.length - points.length + selected;
    final double? diff = absolute > 0
        ? shown.net - current.points[absolute - 1].net
        : null;
    final String label = perfSeriesLabel(l10n, current);
    final String date = DateFormat(
      'd MMM',
      locale,
    ).format(shown.takenOnUtc.toLocal());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (subject.series.length > 1)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final PerfSeries s in subject.series)
                _SeriesChip(
                  label: perfSeriesLabel(l10n, s),
                  selected: s.key == current.key,
                  onTap: () => onSeries(s.key),
                ),
            ],
          )
        else
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              height: 18 / 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        const SizedBox(height: 12),
        if (points.length > 1) ...<Widget>[
          NetLineChart(
            points: points,
            maxQuestions: current.maxQuestions,
            selected: selected,
            onSelect: onPoint,
            seriesLabel: label,
            target: targetFor(current),
          ),
          const SizedBox(height: 12),
        ],
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 6,
          children: <Widget>[
            Text(
              l10n.perf_resultTitle(date, perfNet(locale, shown.net)),
              style: const TextStyle(
                fontSize: 14,
                height: 20 / 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            if (diff != null)
              PerfDiffPill(
                diff: diff,
                label: diff == 0
                    ? l10n.perf_same
                    : l10n.perf_fromPrevious(perfSignedNet(locale, diff)),
              ),
          ],
        ),
        const SizedBox(height: 8),
        AnswerSplitBar(
          correct: shown.correct,
          wrong: shown.wrong,
          blank: shown.blank,
          total: shown.totalQuestions,
        ),
        const SizedBox(height: 8),
        Text(
          l10n.perf_questionsAnswerSplit(
            shown.totalQuestions,
            shown.correct,
            shown.wrong,
            shown.blank,
          ),
          style: const TextStyle(
            fontSize: 12,
            height: 16 / 12,
            fontWeight: FontWeight.w600,
            color: AppColors.textBody,
          ),
        ),
        if (current.points.length == 1) ...<Widget>[
          const SizedBox(height: 12),
          _Hint(l10n.perf_oneMoreResult),
        ],
        if (showFreeNote) ...<Widget>[
          const SizedBox(height: 4),
          PerfFreeNote(onPlus: onPlus),
        ],
      ],
    );
  }
}

class _SeriesChip extends StatelessWidget {
  const _SeriesChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? AppColors.primary : AppColors.surface,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Align(
                widthFactor: 1,
                heightFactor: 1,
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: selected ? AppColors.surface : AppColors.textBody,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TopicsBlock extends StatelessWidget {
  const _TopicsBlock({required this.subject, required this.period});

  final PerfSubject subject;
  final PerfPeriod period;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final int longest = subject.topics.first.minutes;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text(
          period == PerfPeriod.week
              ? l10n.perf_topicsThisWeek
              : l10n.perf_topicsThisMonth,
          style: const TextStyle(
            fontSize: 12,
            height: 16 / 12,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
        for (final PerfTopic topic in subject.topics) ...<Widget>[
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Text(
                  topic.name.isEmpty ? l10n.perf_noTopic : topic.name,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 20 / 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                homeDuration(l10n, topic.minutes),
                style: const TextStyle(
                  fontSize: 13,
                  height: 20 / 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                  fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          _MagnitudeBar(
            fraction: longest <= 0 ? 0 : topic.minutes / longest,
            height: 6,
          ),
        ],
      ],
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({required this.onStudy, required this.onAddTest});

  /// İki düğmenin yan yana tek satır yazıyla sığdığı en dar alan (yazı
  /// ölçeği 1 iken).
  static const double _sideBySideMinWidth = 300;

  final VoidCallback onStudy;
  final VoidCallback onAddTest;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Widget study = _OutlineAction(
      icon: Icons.play_arrow_rounded,
      label: l10n.perf_study,
      onTap: onStudy,
    );
    final Widget addTest = _OutlineAction(
      icon: Icons.add_rounded,
      label: l10n.perf_addTest,
      onTap: onAddTest,
    );
    final double scale = MediaQuery.textScalerOf(context).scale(1);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        // Dar ekranda ya da büyük yazıda yan yana iki düğme yazıyı kelime
        // kelime böler; o durumda alt alta dizilir.
        if (constraints.maxWidth / scale < _sideBySideMinWidth) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[study, const SizedBox(height: 8), addTest],
          );
        }
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(child: study),
              const SizedBox(width: 10),
              Expanded(child: addTest),
            ],
          ),
        );
      },
    );
  }
}

class _OutlineAction extends StatelessWidget {
  const _OutlineAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(12);
    return Semantics(
      button: true,
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: const BorderSide(color: AppColors.border),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(icon, size: 18, color: AppColors.primary),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ücretsiz üyelikte liste uçları son 30 günü döndürür; bunu söyler ve Plus'a
/// götürür. Yalnız üyelik gerçekten yüklenmiş ve ücretsizse gösterilir.
class PerfFreeNote extends StatelessWidget {
  const PerfFreeNote({super.key, required this.onPlus});

  final VoidCallback onPlus;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      children: <Widget>[
        Text(
          l10n.perf_freeNote,
          style: const TextStyle(
            fontSize: 12,
            height: 16 / 12,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
        Semantics(
          link: true,
          child: InkWell(
            onTap: onPlus,
            borderRadius: BorderRadius.circular(8),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
              child: Align(
                widthFactor: 1,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  l10n.perf_goPlus,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
