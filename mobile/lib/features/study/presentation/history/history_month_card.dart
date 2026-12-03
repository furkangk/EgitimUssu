import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/history/history_logic.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/home/week_card.dart'
    show homeDuration;
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// G3 ay kartı: ‹ ay › gezinme + ay toplamı, Pazartesi başlangıçlı ısı
/// takvimi, lejant, ücretsiz üyelik notu ve "Yalnız bu haftayı göster".
class HistoryMonthCard extends StatelessWidget {
  const HistoryMonthCard({
    super.key,
    required this.month,
    required this.now,
    required this.selectedDay,
    required this.minutesByDay,
    required this.compact,
    required this.canGoPrevious,
    required this.canGoNext,
    required this.showFreeNote,
    required this.onPrevious,
    required this.onNext,
    required this.onSelectDay,
    required this.onToggleCompact,
    required this.onUpgrade,
  });

  final DateTime month;
  final DateTime now;
  final DateTime selectedDay;
  final Map<DateTime, int> minutesByDay;
  final bool compact;
  final bool canGoPrevious;
  final bool canGoNext;
  final bool showFreeNote;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final ValueChanged<DateTime> onSelectDay;
  final VoidCallback onToggleCompact;
  final VoidCallback onUpgrade;

  static String dayKey(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String locale = Localizations.localeOf(context).toString();
    final List<DateTime?> all = monthCells(month);
    final List<DateTime?> cells = compact ? weekRowOf(all, selectedDay) : all;
    int total = 0;
    int studied = 0;
    minutesByDay.forEach((DateTime day, int minutes) {
      if (day.year == month.year && day.month == month.month && minutes > 0) {
        total += minutes;
        studied++;
      }
    });
    final String totalText = homeDuration(l10n, total);
    final String summary = l10n.hist_monthSummary(totalText, studied);
    final DateTime monday = DateTime(2024, 1, 1);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              _NavButton(
                key: const Key('hist-prev-month'),
                icon: Icons.chevron_left_rounded,
                label: l10n.hist_prevMonth,
                onTap: canGoPrevious ? onPrevious : null,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Column(
                    children: <Widget>[
                      Text(
                        DateFormat('MMMM y', locale).format(month),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 16,
                          height: 22 / 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text.rich(
                        TextSpan(
                          children: <InlineSpan>[
                            TextSpan(
                              text: totalText,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            TextSpan(
                              text: summary.startsWith(totalText)
                                  ? summary.substring(totalText.length)
                                  : ' · $summary',
                            ),
                          ],
                        ),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12,
                          height: 16 / 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                          fontFeatures: <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _NavButton(
                key: const Key('hist-next-month'),
                icon: Icons.chevron_right_rounded,
                label: l10n.hist_nextMonth,
                onTap: canGoNext ? onNext : null,
              ),
            ],
          ),
          const SizedBox(height: 12),
          ExcludeSemantics(
            child: Row(
              children: <Widget>[
                for (int i = 0; i < 7; i++)
                  Expanded(
                    child: Text(
                      DateFormat.E(
                        locale,
                      ).format(monday.add(Duration(days: i))),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11,
                        height: 14 / 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          for (int r = 0; r < cells.length ~/ 7; r++)
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Row(
                children: <Widget>[
                  for (int c = 0; c < 7; c++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 1.5),
                        child: _cell(context, l10n, locale, cells[r * 7 + c]),
                      ),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 9),
          _Legend(less: l10n.hist_legendLess, more: l10n.hist_legendMore),
          if (showFreeNote) ...<Widget>[
            const SizedBox(height: 12),
            _FreeNote(
              text: l10n.hist_freeNote,
              action: l10n.hist_upgrade,
              onTap: onUpgrade,
            ),
          ],
          const SizedBox(height: 8),
          _CompactToggle(
            label: compact ? l10n.hist_showMonth : l10n.hist_showWeek,
            compact: compact,
            onTap: onToggleCompact,
          ),
        ],
      ),
    );
  }

  Widget _cell(
    BuildContext context,
    AppLocalizations l10n,
    String locale,
    DateTime? day,
  ) {
    if (day == null) return const SizedBox(height: 44);
    final DateTime today = dayOf(now);
    final int minutes = minutesByDay[day] ?? 0;
    final bool future = day.isAfter(today);
    final bool isToday = day == today;
    final bool selected = day == selectedDay;
    Color background = AppColors.surface;
    Color foreground = AppColors.textBody;
    switch (heatLevelFor(minutes)) {
      case HeatLevel.none:
        break;
      case HeatLevel.low:
        background = AppColors.tealSurface;
        foreground = AppColors.tealText;
      case HeatLevel.mid:
        background = AppColors.heatMid;
        foreground = AppColors.heatMidText;
      case HeatLevel.high:
        background = AppColors.tealText;
        foreground = AppColors.surface;
    }
    if (future) {
      background = AppColors.surface;
      foreground = AppColors.textMuted;
    }
    if (selected) {
      background = AppColors.primary;
      foreground = AppColors.surface;
    }
    final String state = future
        ? l10n.hist_dayCellFuture
        : (minutes > 0 ? homeDuration(l10n, minutes) : l10n.hist_dayCellEmpty);
    final String label = <String>[
      DateFormat('d MMMM EEEE', locale).format(day),
      if (isToday) l10n.hist_dayCellToday,
      state,
    ].join(', ');
    return Semantics(
      button: true,
      selected: selected,
      enabled: !future,
      label: label,
      onTap: future ? null : () => onSelectDay(day),
      excludeSemantics: true,
      child: Material(
        key: Key('hist-day-${dayKey(day)}'),
        color: background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: isToday || selected
              ? const BorderSide(color: AppColors.primary, width: 2)
              : BorderSide.none,
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: future ? null : () => onSelectDay(day),
          child: SizedBox(
            height: 44,
            child: Center(
              child: Text(
                '${day.day}',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: isToday || selected
                      ? FontWeight.w800
                      : FontWeight.w600,
                  color: foreground,
                  fontFeatures: const <FontFeature>[
                    FontFeature.tabularFigures(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(
              icon,
              size: 22,
              color: enabled ? AppColors.primary : AppColors.border,
            ),
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.less, required this.more});

  final String less;
  final String more;

  @override
  Widget build(BuildContext context) {
    const TextStyle style = TextStyle(
      fontSize: 11,
      height: 14 / 11,
      fontWeight: FontWeight.w600,
      color: AppColors.textSecondary,
    );
    Widget swatch(Color color, {bool outlined = false}) => Container(
      width: 14,
      height: 14,
      margin: const EdgeInsets.symmetric(horizontal: 3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(4),
        border: outlined ? Border.all(color: AppColors.border) : null,
      ),
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: <Widget>[
        Text(less, style: style),
        const SizedBox(width: 3),
        ExcludeSemantics(
          child: Row(
            children: <Widget>[
              swatch(AppColors.surface, outlined: true),
              swatch(AppColors.tealSurface),
              swatch(AppColors.heatMid),
              swatch(AppColors.tealText),
            ],
          ),
        ),
        const SizedBox(width: 3),
        Text(more, style: style),
      ],
    );
  }
}

class _FreeNote extends StatelessWidget {
  const _FreeNote({
    required this.text,
    required this.action,
    required this.onTap,
  });

  final String text;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('hist-free-note'),
      padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
      decoration: BoxDecoration(
        color: AppColors.warningSurfaceStrong,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 13,
                height: 18 / 13,
                fontWeight: FontWeight.w500,
                color: AppColors.warningText,
              ),
            ),
          ),
          TextButton(
            style: TextButton.styleFrom(
              minimumSize: const Size(44, 44),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              foregroundColor: AppColors.primary,
              textStyle: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            onPressed: onTap,
            child: Text(action),
          ),
        ],
      ),
    );
  }
}

class _CompactToggle extends StatelessWidget {
  const _CompactToggle({
    required this.label,
    required this.compact,
    required this.onTap,
  });

  final String label;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      expanded: !compact,
      child: InkWell(
        key: const Key('hist-compact'),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.divider)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textBody,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                compact
                    ? Icons.keyboard_arrow_down_rounded
                    : Icons.keyboard_arrow_up_rounded,
                size: 18,
                color: AppColors.textBody,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
