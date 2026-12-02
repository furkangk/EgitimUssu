import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/history/history_format.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/history/history_session_tile.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/home/week_card.dart'
    show homeDuration;
import 'package:egitim_ussu_mobile/features/study/presentation/timer/timer_form_parts.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

/// G3 Testler kartı: başlık, "Dün · Konu testi · 20 soru", büyük net,
/// doğru/yanlış/boş çubuğu ve aynı ders + tür + konudaki önceki sonuca göre
/// fark hapı. Dokununca Süre / Saat / Önceki + Düzenle / Sil; düzenleme
/// kartın içinde (Soru / Doğru / Yanlış, boş kendiliğinden).
class HistoryTestCard extends StatelessWidget {
  const HistoryTestCard({
    super.key,
    required this.test,
    required this.previous,
    required this.dayLabel,
    required this.expanded,
    required this.editing,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
    required this.onCancelEdit,
    required this.onSave,
  });

  final TestResult test;
  final TestResult? previous;
  final String dayLabel;
  final bool expanded;
  final bool editing;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onCancelEdit;

  /// (soru, doğru, yanlış) → `true` dönerse form kapanır.
  final Future<bool> Function(int total, int correct, int wrong) onSave;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String locale = Localizations.localeOf(context).toString();
    final String net = formatNet(test.net, locale);
    final (String diff, Color diffBg, Color diffFg) = _diff(l10n, locale);
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Semantics(
            button: true,
            expanded: expanded,
            child: InkWell(
              key: Key('hist-test-${test.id}'),
              onTap: onToggle,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                testTitle(test),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 15,
                                  height: 20 / 15,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                l10n.hist_testSub(
                                  dayLabel,
                                  testTypeLabel(l10n, test.testType),
                                  test.totalQuestions,
                                ),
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
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: <Widget>[
                            Text(
                              net,
                              style: const TextStyle(
                                fontSize: 22,
                                height: 26 / 22,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                                fontFeatures: <FontFeature>[
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            Text(
                              l10n.hist_net,
                              style: const TextStyle(
                                fontSize: 11,
                                height: 14 / 11,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Semantics(
                      label: l10n.hist_dybAria(
                        test.correct,
                        test.wrong,
                        test.blank,
                      ),
                      excludeSemantics: true,
                      child: _DybBar(test: test),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: ExcludeSemantics(
                            child: Text(
                              l10n.hist_dyb(
                                test.correct,
                                test.wrong,
                                test.blank,
                              ),
                              style: const TextStyle(
                                fontSize: 12,
                                height: 16 / 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textBody,
                                fontFeatures: <FontFeature>[
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          constraints: const BoxConstraints(minHeight: 24),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: diffBg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            diff,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: diffFg,
                              fontFeatures: const <FontFeature>[
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (expanded && !editing)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  HistoryStatRow(
                    items: <(String, String)>[
                      (
                        l10n.hist_statDuration,
                        test.durationMinutes == null
                            ? l10n.hist_none
                            : homeDuration(l10n, test.durationMinutes!),
                      ),
                      (
                        l10n.hist_statTime,
                        historyClock(locale, test.takenOnUtc),
                      ),
                      (
                        l10n.hist_statPrevious,
                        previous == null
                            ? l10n.hist_none
                            : '${formatNet(previous!.net, locale)} ${l10n.hist_net}',
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  HistoryActionRow(
                    deleteLabel: l10n.hist_deleteTestLabel,
                    onEdit: onEdit,
                    onDelete: onDelete,
                  ),
                ],
              ),
            ),
          if (editing)
            _TestEditForm(test: test, onCancel: onCancelEdit, onSave: onSave),
        ],
      ),
    );
  }

  (String, Color, Color) _diff(AppLocalizations l10n, String locale) {
    final TestResult? prev = previous;
    if (prev == null) {
      return (
        l10n.hist_firstResult,
        AppColors.tabBackground,
        AppColors.textBody,
      );
    }
    final double d = ((test.net - prev.net) * 100).round() / 100;
    if (d > 0) {
      return (
        l10n.hist_netUp(formatNet(d, locale)),
        AppColors.successSurface,
        AppColors.successText,
      );
    }
    if (d < 0) {
      return (
        l10n.hist_netDown(formatNet(-d, locale)),
        AppColors.errorSurfaceStrong,
        AppColors.error,
      );
    }
    return (l10n.hist_netSame, AppColors.tabBackground, AppColors.textBody);
  }
}

class _DybBar extends StatelessWidget {
  const _DybBar({required this.test});

  final TestResult test;

  @override
  Widget build(BuildContext context) {
    final List<(int, Color)> parts = <(int, Color)>[
      (test.correct, AppColors.successText),
      (test.wrong, AppColors.accentRed),
      (test.blank, AppColors.dashedBorder),
    ].where(((int, Color) p) => p.$1 > 0).toList();
    return ClipRRect(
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
                      child: ColoredBox(color: parts[i].$2),
                    ),
                  ],
                ],
              ),
      ),
    );
  }
}

class _TestEditForm extends StatefulWidget {
  const _TestEditForm({
    required this.test,
    required this.onCancel,
    required this.onSave,
  });

  final TestResult test;
  final VoidCallback onCancel;
  final Future<bool> Function(int total, int correct, int wrong) onSave;

  @override
  State<_TestEditForm> createState() => _TestEditFormState();
}

class _TestEditFormState extends State<_TestEditForm> {
  late int _total = widget.test.totalQuestions;
  late int _correct = widget.test.correct;
  late int _wrong = widget.test.wrong;
  bool _saving = false;

  static const int _maxQuestions = 300;

  bool get _valid => _total >= 1 && _correct + _wrong <= _total;

  Future<void> _save() async {
    setState(() => _saving = true);
    final bool ok = await widget.onSave(_total, _correct, _wrong);
    if (mounted && !ok) setState(() => _saving = false);
  }

  Widget _stepper(
    AppLocalizations l10n,
    String key,
    String label,
    int value,
    int min,
    int max,
    ValueChanged<int> set,
  ) {
    return TimerStepper(
      label: label,
      labelStyle: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      ),
      valueText: '$value',
      decreaseLabel: l10n.hist_stepDecrease(label),
      increaseLabel: l10n.hist_stepIncrease(label),
      decreaseKey: Key('hist-step-$key-minus'),
      increaseKey: Key('hist-step-$key-plus'),
      onDecrease: value > min ? () => setState(() => set(value - 1)) : null,
      onIncrease: value < max ? () => setState(() => set(value + 1)) : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final int blank = (_total - _correct - _wrong).clamp(0, _total);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _stepper(
            l10n,
            'total',
            l10n.hist_stepTotal,
            _total,
            1,
            _maxQuestions,
            (int v) => _total = v,
          ),
          const SizedBox(height: 8),
          _stepper(
            l10n,
            'correct',
            l10n.hist_stepCorrect,
            _correct,
            0,
            _maxQuestions,
            (int v) => _correct = v,
          ),
          const SizedBox(height: 8),
          _stepper(
            l10n,
            'wrong',
            l10n.hist_stepWrong,
            _wrong,
            0,
            _maxQuestions,
            (int v) => _wrong = v,
          ),
          const SizedBox(height: 10),
          Text(
            l10n.hist_blankInfo(blank),
            style: const TextStyle(
              fontSize: 13,
              height: 18 / 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textBody,
            ),
          ),
          if (!_valid) ...<Widget>[
            const SizedBox(height: 6),
            Semantics(
              liveRegion: true,
              child: Text(
                l10n.hist_overLimit,
                style: const TextStyle(
                  fontSize: 13,
                  height: 18 / 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.error,
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: TimerOutlineButton(
                  key: const Key('hist-cancel'),
                  label: l10n.hist_cancel,
                  onPressed: _saving ? null : widget.onCancel,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TimerPrimaryButton(
                  key: const Key('hist-save'),
                  label: l10n.hist_save,
                  minHeight: 48,
                  busy: _saving,
                  onPressed: _valid ? _save : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
