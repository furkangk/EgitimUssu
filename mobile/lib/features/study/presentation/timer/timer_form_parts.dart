import 'dart:ui' show PathMetric;

import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// Kronometre (K6) formlarında ortak 48px metin alanı: köşe 12, 1px kenar.
class TimerTextField extends StatelessWidget {
  const TimerTextField({
    super.key,
    required this.controller,
    required this.hintText,
    this.semanticLabel,
    this.onChanged,
    this.maxLines = 1,
  });

  final TextEditingController controller;
  final String hintText;
  final String? semanticLabel;
  final ValueChanged<String>? onChanged;

  /// 1'den büyükse çok satırlı not alanı (G3 geçmiş düzenleme "Not").
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: color, width: width),
    );
    return Semantics(
      label: semanticLabel,
      textField: true,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        minLines: maxLines > 1 ? 2 : 1,
        maxLines: maxLines,
        textCapitalization: TextCapitalization.sentences,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: AppColors.textPrimary,
        ),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.textMuted,
          ),
          isDense: true,
          filled: true,
          fillColor: AppColors.surface,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 14,
          ),
          enabledBorder: border(AppColors.border, 1),
          border: border(AppColors.border, 1),
          focusedBorder: border(AppColors.primary, 1.5),
        ),
      ),
    );
  }
}

/// Alan etiketi (13/600).
class TimerFieldLabel extends StatelessWidget {
  const TimerFieldLabel({super.key, required this.text, this.suffix});

  final String text;

  /// İsteğe bağlı soluk ek ("(isteğe bağlı)").
  final String? suffix;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        text: text,
        children: <InlineSpan>[
          if (suffix != null)
            TextSpan(
              text: ' $suffix',
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
        ],
      ),
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      ),
    );
  }
}

/// "− / {n} dk / +" adımlayıcı: 44px kare düğmeler (köşe 12, 1px kenar).
class TimerStepper extends StatelessWidget {
  const TimerStepper({
    super.key,
    required this.label,
    required this.valueText,
    required this.decreaseLabel,
    required this.increaseLabel,
    required this.onDecrease,
    required this.onIncrease,
    this.labelStyle = const TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      color: AppColors.textPrimary,
    ),
    this.decreaseKey,
    this.increaseKey,
    this.stackedLabel = false,
  });

  final String label;
  final String valueText;
  final String decreaseLabel;
  final String increaseLabel;

  /// Sınıra gelindiğinde null → düğme pasif.
  final VoidCallback? onDecrease;
  final VoidCallback? onIncrease;
  final TextStyle labelStyle;
  final Key? decreaseKey;
  final Key? increaseKey;

  /// `true` → etiket üstte ayrı satır, değer düğmeler arasında ortalanır
  /// ("1 sa 10 dk" gibi uzun değerler dar ekranda sığsın; G3 geçmiş formları).
  final bool stackedLabel;

  Widget _value({required double maxWidth}) => ConstrainedBox(
    constraints: BoxConstraints(minWidth: 64, maxWidth: maxWidth),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        valueText,
        maxLines: 1,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 20,
          height: 1.2,
          fontWeight: FontWeight.w800,
          color: AppColors.textPrimary,
          fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final Widget decrease = StepSquareButton(
      key: decreaseKey,
      icon: Icons.remove_rounded,
      tooltip: decreaseLabel,
      onPressed: onDecrease,
    );
    final Widget increase = StepSquareButton(
      key: increaseKey,
      icon: Icons.add_rounded,
      tooltip: increaseLabel,
      onPressed: onIncrease,
    );
    if (stackedLabel) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(label, style: labelStyle),
          const SizedBox(height: 6),
          Row(
            children: <Widget>[
              decrease,
              const SizedBox(width: 12),
              Expanded(
                child: Center(child: _value(maxWidth: double.infinity)),
              ),
              const SizedBox(width: 12),
              increase,
            ],
          ),
        ],
      );
    }
    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: labelStyle,
          ),
        ),
        const SizedBox(width: 12),
        decrease,
        const SizedBox(width: 12),
        _value(maxWidth: 120),
        const SizedBox(width: 12),
        increase,
      ],
    );
  }
}

/// 44px kare −/+ düğmesi (köşe 12, 1px kenar); [onPressed] null ise pasif.
/// Kronometre ve Hedefler adımlayıcıları ortak kullanır.
class StepSquareButton extends StatelessWidget {
  const StepSquareButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null;
    return Tooltip(
      message: tooltip,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: tooltip,
        // excludeSemantics InkWell'in dokunma eylemini de gizler; geri ver.
        onTap: onPressed,
        excludeSemantics: true,
        child: Material(
          color: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: AppColors.border),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onPressed,
            child: SizedBox(
              width: 44,
              height: 44,
              child: Icon(
                icon,
                size: 18,
                color: enabled ? AppColors.primary : AppColors.textMuted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 52px lacivert birincil düğme (köşe 12, beyaz 15/700 yazı, isteğe bağlı ikon).
class TimerPrimaryButton extends StatelessWidget {
  const TimerPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.busy = false,
    this.minHeight = 52,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool busy;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null && !busy;
    return Semantics(
      button: true,
      enabled: enabled,
      child: Material(
        color: enabled
            ? AppColors.primary
            : AppColors.primary.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: enabled ? onPressed : null,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: minHeight),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  if (busy)
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.surface,
                      ),
                    )
                  else if (icon != null)
                    Icon(icon, size: 18, color: AppColors.surface),
                  if (busy || icon != null) const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.surface,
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

/// Kesik kenarlı ekleme düğmesi (K6 "Unuttuğun bir çalışmayı ekle", G3 geçmiş).
class TimerDashedButton extends StatelessWidget {
  const TimerDashedButton({
    super.key,
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: CustomPaint(
            painter: const _DashedRRectPainter(
              color: AppColors.skyDashed,
              radius: 12,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    const Icon(
                      Icons.add_rounded,
                      size: 18,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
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
      ),
    );
  }
}

/// 1px kesik çizgili yuvarlatılmış dikdörtgen kenar.
class _DashedRRectPainter extends CustomPainter {
  const _DashedRRectPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final Path path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(0.5),
          Radius.circular(radius),
        ),
      );
    const double dash = 6;
    const double gap = 4;
    for (final PathMetric metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + dash), paint);
        distance += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedRRectPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}

/// 48px beyaz, gri çerçeveli ikincil düğme (Vazgeç).
class TimerOutlineButton extends StatelessWidget {
  const TimerOutlineButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onPressed != null,
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.border),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textBody,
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
