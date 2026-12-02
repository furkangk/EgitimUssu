import 'dart:math' as math;

import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/study/domain/study_contracts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/performance/performance_format.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Tek serilik net çizgi grafiği (PF1-B). Her sonuç 44px dokunma alanlı bir
/// noktadır; seçili noktanın değeri üstünde, ilk ve son sonucun tarihi altta
/// yazar. Ekran dar ya da yazı büyükse noktalar birbirine girmesin diye yalnız
/// sığan en yeni sonuçlar çizilir.
class NetLineChart extends StatelessWidget {
  const NetLineChart({
    super.key,
    required this.points,
    required this.maxQuestions,
    required this.selected,
    required this.onSelect,
    required this.seriesLabel,
    this.target,
  });

  /// Eski → yeni sıralı sonuçlar.
  final List<TestResult> points;
  final int maxQuestions;

  /// [points] içindeki seçili sonucun sırası.
  final int selected;
  final ValueChanged<int> onSelect;
  final String seriesLabel;

  /// Hedef net; verilirse yatay çizgi ve etiketi çizilir.
  final double? target;

  static const double _plotHeight = 96;
  static const double _hit = 44;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String locale = l10n.localeName;
    final TextScaler scaler = MediaQuery.textScalerOf(context);
    final double labelHeight = scaler.scale(11) * 14 / 11;
    final double valueHeight = scaler.scale(12) * 16 / 12;
    final double gutter = scaler.scale(11) * 2.1 + 6;
    final double top = valueHeight + 12;
    final int scale = math.max(maxQuestions, 1);
    final DateFormat dayFormat = DateFormat('d MMM', locale);

    const TextStyle axisStyle = TextStyle(
      fontSize: 11,
      height: 14 / 11,
      fontWeight: FontWeight.w500,
      color: AppColors.textSecondary,
      fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
    );

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.maxWidth;
        final double plotLeft = gutter;
        final double plotWidth = math.max(width - plotLeft - 4, _hit);
        // Dokunma alanları üst üste binmesin: sığan en yeni sonuçlar.
        final int fit = math.max(2, ((plotWidth - _hit) ~/ _hit) + 1);
        final int offset = math.max(0, points.length - fit);
        final List<TestResult> shown = points.sublist(offset);
        final int count = shown.length;

        double dx(int i) => count == 1
            ? plotLeft + plotWidth / 2
            : plotLeft + _hit / 2 + i * (plotWidth - _hit) / (count - 1);
        double dy(double value) =>
            top + _plotHeight - value.clamp(0, scale) / scale * _plotHeight;

        final List<Offset> dots = <Offset>[
          for (int i = 0; i < count; i++) Offset(dx(i), dy(shown[i].net)),
        ];
        final int active = selected - offset;
        final double? targetY = target == null ? null : dy(target!);

        return Semantics(
          container: true,
          // Dar alanda daha az sonuç çizilir; ad çizilen sayıyı söyler.
          label: l10n.perf_chartLabel(seriesLabel, count),
          child: SizedBox(
            height: top + _plotHeight + 8 + labelHeight,
            child: Stack(
              clipBehavior: Clip.none,
              children: <Widget>[
                Positioned.fill(
                  child: CustomPaint(
                    painter: _ChartPainter(
                      dots: dots,
                      gridYs: <double>[dy(0), dy(scale / 2), dy(scale * 1.0)],
                      left: plotLeft,
                      targetY: targetY,
                    ),
                  ),
                ),
                for (final double tick in <double>[0, scale / 2, scale * 1.0])
                  Positioned(
                    left: 0,
                    width: gutter - 6,
                    top: dy(tick) - labelHeight / 2,
                    child: ExcludeSemantics(
                      child: Text(
                        perfNet(locale, tick),
                        textAlign: TextAlign.right,
                        maxLines: 1,
                        overflow: TextOverflow.visible,
                        softWrap: false,
                        style: axisStyle,
                      ),
                    ),
                  ),
                if (targetY != null)
                  Positioned(
                    left: plotLeft + 4,
                    top: targetY - labelHeight - 2,
                    child: ColoredBox(
                      color: AppColors.surface,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Text(
                          l10n.perf_target(perfNet(locale, target!)),
                          style: axisStyle.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.textBody,
                          ),
                        ),
                      ),
                    ),
                  ),
                if (active >= 0 && active < count)
                  Positioned(
                    left: dots[active].dx - 40,
                    width: 80,
                    top: dots[active].dy - 10 - valueHeight,
                    child: ExcludeSemantics(
                      child: Text(
                        perfNet(locale, shown[active].net),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        softWrap: false,
                        style: const TextStyle(
                          fontSize: 12,
                          height: 16 / 12,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                Positioned(
                  left: plotLeft,
                  right: 4,
                  top: top + _plotHeight + 8,
                  child: ExcludeSemantics(
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            dayFormat.format(shown.first.takenOnUtc.toLocal()),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: axisStyle,
                          ),
                        ),
                        if (count > 1)
                          Expanded(
                            child: Text(
                              dayFormat.format(shown.last.takenOnUtc.toLocal()),
                              textAlign: TextAlign.right,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: axisStyle,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                // Noktalar en üstte: etiketler komşu noktanın dokunuşunu yutmaz.
                for (int i = 0; i < count; i++)
                  Positioned(
                    left: dots[i].dx - _hit / 2,
                    top: dots[i].dy - _hit / 2,
                    width: _hit,
                    height: _hit,
                    child: _Dot(
                      selected: i == active,
                      label: l10n.perf_pointLabel(
                        dayFormat.format(shown[i].takenOnUtc.toLocal()),
                        perfNet(locale, shown[i].net),
                      ),
                      onTap: () => onSelect(offset + i),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({
    required this.selected,
    required this.label,
    required this.onTap,
  });

  final bool selected;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final double size = selected ? 12 : 10;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Center(
          child: Container(
            width: size + 4,
            height: size + 4,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected ? AppColors.primary : AppColors.accentBlue,
              border: Border.all(color: AppColors.surface, width: 2),
              boxShadow: selected
                  ? <BoxShadow>[
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.16),
                        spreadRadius: 3,
                      ),
                    ]
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

class _ChartPainter extends CustomPainter {
  const _ChartPainter({
    required this.dots,
    required this.gridYs,
    required this.left,
    required this.targetY,
  });

  final List<Offset> dots;
  final List<double> gridYs;
  final double left;
  final double? targetY;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint grid = Paint()
      ..color = AppColors.navBorder
      ..strokeWidth = 1;
    for (final double y in gridYs) {
      canvas.drawLine(Offset(left, y), Offset(size.width, y), grid);
    }
    if (targetY != null) {
      canvas.drawLine(
        Offset(left, targetY!),
        Offset(size.width, targetY!),
        Paint()
          ..color = AppColors.textSecondary
          ..strokeWidth = 1,
      );
    }
    if (dots.length > 1) {
      final Path line = Path()..moveTo(dots.first.dx, dots.first.dy);
      for (final Offset dot in dots.skip(1)) {
        line.lineTo(dot.dx, dot.dy);
      }
      canvas.drawPath(
        line,
        Paint()
          ..color = AppColors.accentBlue
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(_ChartPainter old) {
    if (old.left != left || old.targetY != targetY) return true;
    if (old.dots.length != dots.length) return true;
    for (int i = 0; i < dots.length; i++) {
      if (old.dots[i] != dots[i]) return true;
    }
    return false;
  }
}
