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
  });

  final TextEditingController controller;
  final String hintText;
  final String? semanticLabel;
  final ValueChanged<String>? onChanged;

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

  @override
  Widget build(BuildContext context) {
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
        StepSquareButton(
          key: decreaseKey,
          icon: Icons.remove_rounded,
          tooltip: decreaseLabel,
          onPressed: onDecrease,
        ),
        const SizedBox(width: 12),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 64),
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
        const SizedBox(width: 12),
        StepSquareButton(
          key: increaseKey,
          icon: Icons.add_rounded,
          tooltip: increaseLabel,
          onPressed: onIncrease,
        ),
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
