import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/core/theme/app_shadows.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/home/week_bars.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

/// "3 sa 20 dk" / "45 dk" biçimi (tr/en ARB).
String homeDuration(AppLocalizations l10n, int totalMinutes) {
  final int h = totalMinutes ~/ 60;
  final int m = totalMinutes % 60;
  if (h > 0 && m > 0) return l10n.stuhome_hoursMinutes(h, m);
  if (h > 0) return l10n.stuhome_hours(h);
  return l10n.stuhome_minutes(m);
}

/// Ç7 hafta kartı: toplam + seri hapı, 7 gün çubuğu, bugün ilerlemesi ve
/// "Çalışmaya başla" düğmesi.
class WeekCard extends StatelessWidget {
  const WeekCard({
    super.key,
    required this.dashboard,
    required this.weekly,
    required this.onStart,
  });

  final StudyDashboard dashboard;
  final WeeklySummary? weekly;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final List<WeekBar> bars = buildWeekBars(weekly, DateTime.now());
    final List<String> days = <String>[
      l10n.stuhome_mon,
      l10n.stuhome_tue,
      l10n.stuhome_wed,
      l10n.stuhome_thu,
      l10n.stuhome_fri,
      l10n.stuhome_sat,
      l10n.stuhome_sun,
    ];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.soft,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: _WeekTotal(
                  text: l10n.stuhome_thisWeek(
                    homeDuration(l10n, dashboard.weekEffectiveMinutes),
                  ),
                  total: homeDuration(l10n, dashboard.weekEffectiveMinutes),
                ),
              ),
              const SizedBox(width: 8),
              _StreakPill(days: dashboard.currentStreakDays),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              for (final WeekBar b in bars)
                Expanded(
                  child: _BarColumn(bar: b, label: days[b.weekdayIndex]),
                ),
            ],
          ),
          const SizedBox(height: 12),
          _TodayRow(dashboard: dashboard),
          const SizedBox(height: 12),
          _StartButton(label: l10n.stuhome_start, onTap: onStart),
        ],
      ),
    );
  }
}

class _WeekTotal extends StatelessWidget {
  const _WeekTotal({required this.text, required this.total});

  final String text;
  final String total;

  @override
  Widget build(BuildContext context) {
    const TextStyle base = TextStyle(
      fontSize: 13,
      color: AppColors.textSecondary,
    );
    final int i = text.indexOf(total);
    final List<InlineSpan> spans = i < 0
        ? <InlineSpan>[TextSpan(text: text)]
        : <InlineSpan>[
            TextSpan(text: text.substring(0, i)),
            TextSpan(
              text: total,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            TextSpan(text: text.substring(i + total.length)),
          ];
    return Text.rich(
      TextSpan(style: base, children: spans),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
  }
}

class _StreakPill extends StatelessWidget {
  const _StreakPill({required this.days});

  final int days;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.warningSurfaceStrong,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(
            Icons.local_fire_department_rounded,
            size: 16,
            color: AppColors.accentOrange,
          ),
          const SizedBox(width: 4),
          Text(
            AppLocalizations.of(context).stuhome_streak(days),
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.warningText,
            ),
          ),
        ],
      ),
    );
  }
}

class _BarColumn extends StatelessWidget {
  const _BarColumn({required this.bar, required this.label});

  final WeekBar bar;
  final String label;

  @override
  Widget build(BuildContext context) {
    const double area = 36;
    final bool isToday = bar.kind == WeekBarKind.today;
    final bool flat = bar.kind == WeekBarKind.future || bar.minutes == 0;
    final double height = flat
        ? 4
        : (bar.heightFraction * area).clamp(4.0, area).toDouble();
    final Color color = flat
        ? AppColors.border
        : (isToday ? AppColors.primary : AppColors.accentTeal);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SizedBox(
          height: area,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              width: 16,
              height: height,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          maxLines: 1,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isToday ? FontWeight.w800 : FontWeight.w500,
            color: isToday ? AppColors.primary : AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _TodayRow extends StatelessWidget {
  const _TodayRow({required this.dashboard});

  final StudyDashboard dashboard;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final int goal = dashboard.todayGoalMinutes;
    final int done = dashboard.todayEffectiveMinutes;
    const TextStyle small = TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      color: AppColors.textSecondary,
    );
    return Row(
      children: <Widget>[
        Text(
          l10n.stuhome_today,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(width: 12),
        if (goal > 0) ...<Widget>[
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: (done / goal).clamp(0.0, 1.0).toDouble(),
                minHeight: 8,
                backgroundColor: AppColors.tealSurface,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  AppColors.accentTeal,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(l10n.stuhome_todayOfGoal(done, goal), style: small),
        ] else ...<Widget>[
          const Spacer(),
          Text(l10n.stuhome_todayOnly(done), style: small),
        ],
      ],
    );
  }
}

class _StartButton extends StatelessWidget {
  const _StartButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: SizedBox(
            height: 52,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                const Icon(Icons.play_arrow_rounded, color: Colors.white),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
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
