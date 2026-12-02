import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/scheduling/presentation/scheduling_format.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/lessons/lessons_calendar_logic.dart';
import 'package:flutter/material.dart';

/// Derslerim (D3-A) kompakt ay takvimi: ders adı yerine gün başına en çok 3 renkli nokta.
///
/// Komşu ay günleri soluk ama seçilebilir. Altta "Yalnız bu haftayı göster / Tüm ayı göster"
/// daraltması: [compact] iken yalnız [selected] günün haftası çizilir. Gün düğmeleri
/// `Key('day-yyyy-mm-dd')` taşır.
class LessonsMonthGrid extends StatelessWidget {
  const LessonsMonthGrid({
    super.key,
    required this.weeks,
    required this.month,
    required this.selected,
    required this.today,
    required this.dots,
    required this.compact,
    required this.onSelect,
    required this.onToggleCompact,
  });

  /// [monthGrid] çıktısı (Pazartesi başlangıçlı haftalar, yerel gün).
  final List<List<DateTime>> weeks;

  /// Görünen ay (yalnız yıl/ay kullanılır).
  final DateTime month;
  final DateTime selected;
  final DateTime today;

  /// Yerel gün (saatsiz) → o günün ders renkleri (sıralı). İlk 3'ü çizilir.
  final Map<DateTime, List<Color>> dots;
  final bool compact;
  final ValueChanged<DateTime> onSelect;
  final VoidCallback onToggleCompact;

  static const List<String> _weekdayHeaders = <String>[
    'Pzt',
    'Sal',
    'Çar',
    'Per',
    'Cum',
    'Cmt',
    'Paz',
  ];

  @override
  Widget build(BuildContext context) {
    final List<List<DateTime>> rows = compact
        ? <List<DateTime>>[weeks[weekIndexOf(weeks, selected)]]
        : weeks;
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 0),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          ExcludeSemantics(
            child: SizedBox(
              height: 26,
              child: Row(
                children: <Widget>[
                  for (final String label in _weekdayHeaders)
                    Expanded(
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          for (final List<DateTime> week in rows)
            Row(
              children: <Widget>[
                for (final DateTime day in week)
                  Expanded(
                    child: _DayCell(
                      key: ValueKey<String>('day-${_dayKey(day)}'),
                      day: day,
                      inMonth:
                          day.year == month.year && day.month == month.month,
                      isSelected: _sameDay(day, selected),
                      isToday: _sameDay(day, today),
                      colors: dots[day] ?? const <Color>[],
                      onTap: () => onSelect(day),
                    ),
                  ),
              ],
            ),
          const SizedBox(height: 4),
          const Divider(height: 1, thickness: 1, color: AppColors.divider),
          Semantics(
            button: true,
            expanded: !compact,
            child: InkWell(
              onTap: onToggleCompact,
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(16),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    AnimatedRotation(
                      turns: compact ? 0.5 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: const Icon(
                        Icons.keyboard_arrow_up_rounded,
                        size: 18,
                        color: AppColors.textBody,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        compact ? 'Tüm ayı göster' : 'Yalnız bu haftayı göster',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textBody,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static String _two(int v) => v.toString().padLeft(2, '0');

  static String _dayKey(DateTime d) =>
      '${d.year}-${_two(d.month)}-${_two(d.day)}';
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    super.key,
    required this.day,
    required this.inMonth,
    required this.isSelected,
    required this.isToday,
    required this.colors,
    required this.onTap,
  });

  final DateTime day;
  final bool inMonth;
  final bool isSelected;
  final bool isToday;
  final List<Color> colors;
  final VoidCallback onTap;

  String get _label {
    final String month = SchedulingFormat.monthYear(day).split(' ').first;
    final String count = colors.isEmpty ? 'ders yok' : '${colors.length} ders';
    return '${day.day} $month ${SchedulingFormat.weekdayLong(day)}'
        '${isToday ? ', bugün' : ''}, $count';
  }

  @override
  Widget build(BuildContext context) {
    final Color numberColor = isSelected
        ? AppColors.surface
        : isToday
        ? AppColors.primary
        : inMonth
        ? AppColors.textPrimary
        : AppColors.textMuted;
    return Semantics(
      button: true,
      selected: isSelected,
      label: _label,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          height: 46,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected ? AppColors.primary : null,
                  border: isSelected || isToday
                      ? Border.all(color: AppColors.primary, width: 1.5)
                      : null,
                ),
                child: Text(
                  '${day.day}',
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.visible,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected || isToday
                        ? FontWeight.w800
                        : FontWeight.w500,
                    color: numberColor,
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 3),
              SizedBox(
                height: 5,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    for (
                      var i = 0;
                      i < colors.length && i < 3;
                      i++
                    ) ...<Widget>[
                      if (i > 0) const SizedBox(width: 2),
                      Container(
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: inMonth ? colors[i] : AppColors.dashedBorder,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
