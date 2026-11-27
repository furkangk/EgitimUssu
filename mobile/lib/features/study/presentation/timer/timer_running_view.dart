import 'dart:math' as math;

import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/core/theme/app_shadows.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/cubit/study_timer_state.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/timer/discard_confirm_sheet.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/timer/tick_dial.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/timer/timer_accumulator.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/timer/timer_math.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

/// K6 "Çalışırken / Molada": durum hapı + × (onaylı iptal), 60 çentikli kadran,
/// yuvarlak Mola ver / Bitir (molada yalnız Devam et) ve Toplam süre / Mola
/// satırları. Rol başlığının altında tüm gövdeyi kaplar; üst boşluk eklemez.
class TimerRunningView extends StatelessWidget {
  const TimerRunningView({
    super.key,
    required this.state,
    required this.onPause,
    required this.onResume,
    required this.onFinish,
    required this.onDiscard,
  });

  /// Aktif seanslı kronometre durumu (`state.session != null`).
  final StudyTimerState state;
  final VoidCallback onPause;
  final VoidCallback onResume;
  final VoidCallback onFinish;

  /// Yalnız onay sayfasında "İptal et" seçilince çağrılır.
  final VoidCallback onDiscard;

  Future<void> _confirmDiscard(BuildContext context) async {
    // Prototipteki gibi: en az 1 dk, yakın dakikaya yuvarlanır.
    final int minutes = math.max(1, (state.elapsedSeconds / 60).round());
    final bool confirmed = await showDiscardConfirm(
      context,
      elapsedMinutes: minutes,
    );
    if (confirmed) onDiscard();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool onBreak = !state.isRunning;
    final bool busy = state.isBusy;
    final String subject = _subjectLine(state);
    final int? target = state.targetMinutes;
    final bool hasTarget = target != null && target > 0;
    final double bottom = MediaQuery.paddingOf(context).bottom;

    return ListView(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 24 + bottom),
      children: <Widget>[
        Container(
          key: const Key('krono-run-card'),
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
            boxShadow: AppShadows.soft,
          ),
          child: Column(
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: _StatusPill(
                        label: onBreak
                            ? '${l10n.krono_onBreak} · $subject'
                            : l10n.krono_running(subject),
                        onBreak: onBreak,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _CloseButton(
                    tooltip: l10n.krono_cancelSession,
                    onPressed: busy ? null : () => _confirmDiscard(context),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              TickDial(
                filled: filledTicks(
                  elapsedSeconds: state.elapsedSeconds,
                  targetMinutes: target,
                ),
                onBreak: onBreak,
                semanticLabel: hasTarget
                    ? l10n.krono_dialProgress(
                        targetPercent(
                          elapsedSeconds: state.elapsedSeconds,
                          targetMinutes: target,
                        ),
                      )
                    : null,
                child: _DialCenter(state: state, onBreak: onBreak),
              ),
              const SizedBox(height: 20),
              if (onBreak)
                _RoundAction(
                  key: const Key('krono-resume'),
                  label: l10n.krono_continue,
                  icon: Icons.play_arrow_rounded,
                  iconSize: 28,
                  diameter: 76,
                  background: AppColors.primary,
                  foreground: AppColors.surface,
                  halo: AppColors.warningSurfaceStrong,
                  labelColor: AppColors.warningText,
                  labelWeight: FontWeight.w700,
                  onTap: busy ? null : onResume,
                )
              else
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 40,
                  runSpacing: 16,
                  children: <Widget>[
                    _RoundAction(
                      key: const Key('krono-pause'),
                      label: l10n.krono_pause,
                      icon: Icons.pause_rounded,
                      iconSize: 22,
                      diameter: 64,
                      background: AppColors.primaryLight,
                      foreground: AppColors.primary,
                      onTap: busy ? null : onPause,
                    ),
                    _RoundAction(
                      key: const Key('krono-finish'),
                      label: l10n.krono_finish,
                      icon: Icons.stop_rounded,
                      iconSize: 20,
                      diameter: 64,
                      background: AppColors.successText,
                      foreground: AppColors.surface,
                      onTap: busy ? null : onFinish,
                    ),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        TimerStatRows(
          key: const Key('krono-stats'),
          rows: <(String, String)>[
            (
              l10n.krono_total,
              // Toplam = net çalışma + mola (ayrı tutulur, bkz. TimerAccumulator).
              formatClock(
                TimerAccumulator(
                  studySeconds: state.elapsedSeconds,
                  breakSeconds: state.breakSeconds,
                ).totalSeconds,
              ),
            ),
            (
              l10n.krono_break,
              l10n.krono_breakCount(
                state.breakCount,
                formatClock(state.breakSeconds),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

String _subjectLine(StudyTimerState state) {
  final String subject = state.session?.subject ?? '';
  final String? topic = state.session?.topic;
  return topic == null || topic.isEmpty ? subject : '$subject · $topic';
}

/// Kadranın ortası: süre (44/800), "hedef {n} dk" ve kalan süre ya da mola.
class _DialCenter extends StatelessWidget {
  const _DialCenter({required this.state, required this.onBreak});

  final StudyTimerState state;
  final bool onBreak;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final int? target = state.targetMinutes;
    final bool hasTarget = target != null && target > 0;
    String? sub;
    Color subColor = AppColors.tealText;
    if (onBreak) {
      sub = l10n.krono_breakClock(formatClock(state.breakSeconds));
      subColor = AppColors.warningText;
    } else if (hasTarget) {
      final int remaining = target * 60 - state.elapsedSeconds;
      sub = remaining > 0
          ? l10n.krono_left(remaining ~/ 60, remaining % 60)
          : l10n.krono_reached;
    }
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            formatClock(state.elapsedSeconds),
            maxLines: 1,
            style: const TextStyle(
              fontSize: 44,
              height: 50 / 44,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
          if (hasTarget) ...<Widget>[
            const SizedBox(height: 2),
            Text(
              l10n.krono_targetOf(target),
              maxLines: 1,
              style: const TextStyle(
                fontSize: 13,
                height: 18 / 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ],
          if (sub != null) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              sub,
              maxLines: 1,
              style: TextStyle(
                fontSize: 13,
                height: 18 / 13,
                fontWeight: FontWeight.w700,
                color: subColor,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 28px durum hapı: çalışırken yeşil, molada amber; uzun ders adı kısalır.
class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, required this.onBreak});

  final String label;
  final bool onBreak;

  @override
  Widget build(BuildContext context) {
    final Color fg = onBreak ? AppColors.warningText : AppColors.successText;
    return Semantics(
      liveRegion: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: 28),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: onBreak
              ? AppColors.warningSurfaceStrong
              : AppColors.successSurface,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: onBreak ? AppColors.accentOrange : AppColors.accentGreen,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 44px gri × (seansı iptal et — onay ister).
class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.tooltip, required this.onPressed});

  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        enabled: onPressed != null,
        label: tooltip,
        child: Material(
          key: const Key('krono-cancel'),
          color: AppColors.tabBackground,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onPressed,
            child: const SizedBox(
              width: 44,
              height: 44,
              child: Icon(
                Icons.close_rounded,
                size: 18,
                color: AppColors.textBody,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Yuvarlak eylem düğmesi + altında etiket (Mola ver / Bitir / Devam et).
class _RoundAction extends StatelessWidget {
  const _RoundAction({
    super.key,
    required this.label,
    required this.icon,
    required this.iconSize,
    required this.diameter,
    required this.background,
    required this.foreground,
    required this.onTap,
    this.halo,
    this.labelColor = AppColors.textPrimary,
    this.labelWeight = FontWeight.w600,
  });

  final String label;
  final IconData icon;
  final double iconSize;
  final double diameter;
  final Color background;
  final Color foreground;
  final Color? halo;
  final Color labelColor;
  final FontWeight labelWeight;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onTap != null;
    Widget circle = Container(
      width: diameter,
      height: diameter,
      decoration: BoxDecoration(
        color: enabled ? background : background.withValues(alpha: 0.5),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: iconSize, color: foreground),
    );
    if (halo != null) {
      // 6px açık amber hale (gölge değil, dolu halka).
      circle = Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(color: halo, shape: BoxShape.circle),
        child: circle,
      );
    }
    return Semantics(
      button: true,
      enabled: enabled,
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 120),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ExcludeSemantics(child: circle),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: labelWeight,
                  color: labelColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Beyaz, kenarlıklı etiket/değer satırları (min 52px, aralarında ince çizgi).
class TimerStatRows extends StatelessWidget {
  const TimerStatRows({super.key, required this.rows});

  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: <Widget>[
          for (int i = 0; i < rows.length; i++)
            Container(
              constraints: const BoxConstraints(minHeight: 52),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                border: i == 0
                    ? null
                    : const Border(top: BorderSide(color: AppColors.divider)),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      rows[i].$1,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    rows[i].$2,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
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
