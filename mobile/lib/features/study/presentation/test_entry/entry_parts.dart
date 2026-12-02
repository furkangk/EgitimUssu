import 'dart:ui' show PathMetric;

import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/test_entry/test_entry_logic.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// Deneme gir (T1) ekranına özgü, AppColors'ta karşılığı olmayan tasarım renkleri.
/// Giriş kutusu ve çip kenarı.
const Color kEntryControlBorder = Color(0xFFD1D9E3);

/// D/Y/B çubuğunda yanlış ve boş dilimleri (doğru: `AppColors.successText`).
const Color kEntryWrongColor = Color(0xFFE5484D);
const Color kEntryBlankColor = Color(0xFFCBD2DC);

/// Sayı kutularında yalnız rakam, en çok 3 hane (`sanitizeCount`).
final TextInputFormatter kCountFormatter = TextInputFormatter.withFunction((
  TextEditingValue oldValue,
  TextEditingValue newValue,
) {
  final String text = sanitizeCount(newValue.text);
  if (text == newValue.text) return newValue;
  return TextEditingValue(
    text: text,
    selection: TextSelection.collapsed(offset: text.length),
  );
});

/// Beyaz kart: köşe 16, 1px `border`; sol şerit/gölge yok.
class EntryCard extends StatelessWidget {
  const EntryCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}

/// Alan etiketi (13/600) + isteğe bağlı soluk ek ("· isteğe bağlı").
class EntryLabel extends StatelessWidget {
  const EntryLabel(this.text, {super.key, this.suffix});

  final String text;
  final String? suffix;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        text: text,
        children: <InlineSpan>[
          if (suffix != null)
            TextSpan(
              text: ' · $suffix',
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
        ],
      ),
      style: const TextStyle(
        fontSize: 13,
        height: 18 / 13,
        fontWeight: FontWeight.w600,
        color: AppColors.textBody,
      ),
    );
  }
}

class EntrySegmentOption<T> {
  const EntrySegmentOption(this.value, this.label, {this.key});
  final T value;
  final String label;
  final Key? key;
}

/// Gri şerit üzerinde eşit genişlikli seçenekler; seçili hücre beyaz, lacivert
/// 800 yazı. Hücrenin dokunma alanı şeridin tam yüksekliğidir (48).
class EntrySegment<T> extends StatelessWidget {
  const EntrySegment({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final List<EntrySegmentOption<T>> options;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      decoration: BoxDecoration(
        color: AppColors.tabBackground,
        borderRadius: BorderRadius.circular(12),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (final EntrySegmentOption<T> o in options)
              Expanded(
                child: _SegmentCell(
                  key: o.key,
                  label: o.label,
                  selected: o.value == selected,
                  onTap: () => onChanged(o.value),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SegmentCell extends StatelessWidget {
  const _SegmentCell({
    super.key,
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
      container: true,
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            curve: Curves.easeOut,
            constraints: const BoxConstraints(minHeight: 40),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            decoration: BoxDecoration(
              color: selected ? AppColors.surface : Colors.transparent,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected ? AppColors.primary : AppColors.textBody,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum EntryChipStyle { choice, dashed, add }

/// 44px hap çip. `choice`: seçili lacivert dolu; `dashed`: kesik kenarlı
/// "Yeni …" çipi; `add`: başında + olan ekleme çipi.
class EntryChip extends StatelessWidget {
  const EntryChip({
    super.key,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.style = EntryChipStyle.choice,
  });

  final String label;
  final VoidCallback onTap;
  final bool selected;
  final EntryChipStyle style;

  @override
  Widget build(BuildContext context) {
    final bool on = style == EntryChipStyle.choice && selected;
    final bool dashed = style == EntryChipStyle.dashed;
    final Color fg = on
        ? AppColors.surface
        : dashed
        ? AppColors.primary
        : AppColors.textPrimary;
    final Widget content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          style == EntryChipStyle.add ? 12 : 14,
          8,
          14,
          8,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (style != EntryChipStyle.choice) ...<Widget>[
              const Icon(Icons.add_rounded, size: 16, color: AppColors.primary),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: fg,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    final BorderRadius radius = BorderRadius.circular(999);
    return Semantics(
      container: true,
      button: true,
      selected: style == EntryChipStyle.choice ? selected : null,
      child: Material(
        color: on
            ? AppColors.primary
            : dashed
            ? Colors.transparent
            : AppColors.surface,
        shape: dashed
            ? RoundedRectangleBorder(borderRadius: radius)
            : StadiumBorder(
                side: BorderSide(
                  color: on ? AppColors.primary : kEntryControlBorder,
                ),
              ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: dashed
              ? CustomPaint(
                  painter: const DashedPillPainter(
                    color: AppColors.dashedBorder,
                  ),
                  child: content,
                )
              : content,
        ),
      ),
    );
  }
}

/// 1.5px kesik çizgili yuvarlatılmış kenar.
class DashedPillPainter extends CustomPainter {
  const DashedPillPainter({required this.color, this.radius});

  final Color color;

  /// null → tam hap (yüksekliğin yarısı).
  final double? radius;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final Path path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(0.75),
          Radius.circular(radius ?? size.height / 2),
        ),
      );
    const double dash = 5;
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
  bool shouldRepaint(DashedPillPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}

OutlineInputBorder _outline(Color color, {double width = 1, double r = 12}) =>
    OutlineInputBorder(
      borderRadius: BorderRadius.circular(r),
      borderSide: BorderSide(color: color, width: width),
    );

/// 48px metin alanı (deneme adı, süre).
class EntryTextField extends StatelessWidget {
  const EntryTextField({
    super.key,
    required this.controller,
    required this.hintText,
    this.numeric = false,
    this.maxLength,
    this.onChanged,
  });

  final TextEditingController controller;
  final String hintText;
  final bool numeric;
  final int? maxLength;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      maxLength: maxLength,
      maxLengthEnforcement: MaxLengthEnforcement.enforced,
      keyboardType: numeric ? TextInputType.number : TextInputType.text,
      inputFormatters: numeric ? <TextInputFormatter>[kCountFormatter] : null,
      textCapitalization: numeric
          ? TextCapitalization.none
          : TextCapitalization.sentences,
      style: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      ),
      decoration: InputDecoration(
        counterText: '',
        hintText: hintText,
        hintStyle: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: AppColors.textSecondary,
        ),
        isDense: true,
        filled: true,
        fillColor: AppColors.surface,
        constraints: const BoxConstraints(minHeight: 48),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        enabledBorder: _outline(kEntryControlBorder),
        border: _outline(kEntryControlBorder),
        focusedBorder: _outline(AppColors.primary, width: 1.5),
      ),
    );
  }
}

/// Yazılabilir sayı kutusu. Değerin sahibi çağırandır: dışarıdan gelen
/// [value] (−/+, sınav değişimi, sıfırlama) kutuya yansıtılır.
class CountField extends StatefulWidget {
  const CountField({
    super.key,
    required this.value,
    required this.onChanged,
    required this.semanticLabel,
    this.error = false,
    this.fontSize = 20,
    this.fontWeight = FontWeight.w800,
    this.radius = 12,
  });

  final String value;
  final ValueChanged<String> onChanged;
  final String semanticLabel;
  final bool error;
  final double fontSize;
  final FontWeight fontWeight;
  final double radius;

  @override
  State<CountField> createState() => _CountFieldState();
}

class _CountFieldState extends State<CountField> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.value,
  );

  @override
  void didUpdateWidget(CountField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_controller.text != widget.value) {
      _controller.value = TextEditingValue(
        text: widget.value,
        selection: TextSelection.collapsed(offset: widget.value.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Color border = widget.error ? AppColors.error : kEntryControlBorder;
    return Semantics(
      label: widget.semanticLabel,
      textField: true,
      child: TextField(
        controller: _controller,
        onChanged: widget.onChanged,
        keyboardType: TextInputType.number,
        inputFormatters: <TextInputFormatter>[kCountFormatter],
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: widget.fontSize,
          fontWeight: widget.fontWeight,
          color: AppColors.textPrimary,
          fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
        ),
        decoration: InputDecoration(
          hintText: '0',
          hintStyle: TextStyle(
            fontSize: widget.fontSize,
            fontWeight: widget.fontWeight,
            color: AppColors.textMuted,
          ),
          isDense: true,
          filled: true,
          fillColor: AppColors.surface,
          constraints: const BoxConstraints(minHeight: 44),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 4,
            vertical: 10,
          ),
          enabledBorder: _outline(border, r: widget.radius),
          border: _outline(border, r: widget.radius),
          focusedBorder: _outline(
            widget.error ? AppColors.error : AppColors.primary,
            width: 1.5,
            r: widget.radius,
          ),
        ),
      ),
    );
  }
}

/// 44px kare ikon düğmesi (−, +, ×). Etiket yalnız `Semantics`'ten okunur.
class EntryIconButton extends StatelessWidget {
  const EntryIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.bordered = true,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool bordered;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        label: label,
        onTap: onPressed,
        excludeSemantics: true,
        // Şeffaf Material + Ink: köşeli şekilli Material (PhysicalShape)
        // yuvarlak köşelerde dokunmayı keser; böylece 44×44 karenin tamamı
        // dokunulabilir kalır, dalga yine yuvarlak kenarla sınırlanır.
        child: Material(
          type: MaterialType.transparency,
          child: Ink(
            decoration: BoxDecoration(
              color: bordered ? AppColors.surface : null,
              borderRadius: BorderRadius.circular(12),
              border: bordered ? Border.all(color: kEntryControlBorder) : null,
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
                  color: bordered ? AppColors.primary : AppColors.textSecondary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Sonuç kartı satırı: renk noktası + etiket, `−` · sayı kutusu · `+`.
/// `−` 0'ın altına, `+` 999'un üstüne çıkmaz.
class CountStepperRow extends StatelessWidget {
  const CountStepperRow({
    super.key,
    required this.id,
    required this.label,
    required this.dotColor,
    required this.value,
    required this.onChanged,
    this.error = false,
    this.divider = true,
  });

  /// Anahtar öneki: `count-{id}`, `count-{id}-dec`, `count-{id}-inc`.
  final String id;
  final String label;
  final Color dotColor;
  final String value;
  final ValueChanged<String> onChanged;
  final bool error;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final int n = parseCount(value);
    return Container(
      constraints: const BoxConstraints(minHeight: 64),
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        border: divider
            ? const Border(top: BorderSide(color: AppColors.divider))
            : null,
      ),
      child: Row(
        children: <Widget>[
          ExcludeSemantics(
            child: Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 15,
                height: 20 / 15,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 4),
          EntryIconButton(
            key: ValueKey<String>('count-$id-dec'),
            icon: Icons.remove_rounded,
            label: '$label bir azalt',
            onPressed: () => onChanged('${n > 0 ? n - 1 : 0}'),
          ),
          const SizedBox(width: 4),
          SizedBox(
            width: 64,
            child: CountField(
              key: ValueKey<String>('count-$id'),
              value: value,
              onChanged: onChanged,
              semanticLabel: label,
              error: error,
            ),
          ),
          const SizedBox(width: 4),
          EntryIconButton(
            key: ValueKey<String>('count-$id-inc'),
            icon: Icons.add_rounded,
            label: '$label bir artır',
            onPressed: () => onChanged('${n < 999 ? n + 1 : 999}'),
          ),
        ],
      ),
    );
  }
}

/// Yerinde açılan ad alanı + "Ekle". Boş (ya da [canAdd] reddettiği) ad
/// eklenmez.
class InlineNameField extends StatefulWidget {
  const InlineNameField({
    super.key,
    required this.fieldKey,
    required this.hintText,
    required this.semanticLabel,
    required this.onAdd,
    this.canAdd,
    this.busy = false,
  });

  final Key fieldKey;
  final String hintText;
  final String semanticLabel;
  final ValueChanged<String> onAdd;
  final bool Function(String name)? canAdd;
  final bool busy;

  @override
  State<InlineNameField> createState() => _InlineNameFieldState();
}

class _InlineNameFieldState extends State<InlineNameField> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _ok {
    final String name = _controller.text.trim();
    if (name.isEmpty || widget.busy) return false;
    return widget.canAdd?.call(name) ?? true;
  }

  void _submit() {
    if (_ok) widget.onAdd(_controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final bool ok = _ok;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Semantics(
            label: widget.semanticLabel,
            textField: true,
            child: TextField(
              key: widget.fieldKey,
              controller: _controller,
              maxLength: 120,
              maxLengthEnforcement: MaxLengthEnforcement.enforced,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.done,
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _submit(),
              style: const TextStyle(
                fontSize: 15,
                color: AppColors.textPrimary,
              ),
              decoration: InputDecoration(
                counterText: '',
                hintText: widget.hintText,
                hintStyle: const TextStyle(
                  fontSize: 15,
                  color: AppColors.textSecondary,
                ),
                isDense: true,
                filled: true,
                fillColor: AppColors.surface,
                constraints: const BoxConstraints(minHeight: 44),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                enabledBorder: _outline(AppColors.primary),
                border: _outline(AppColors.primary),
                focusedBorder: _outline(AppColors.primary, width: 1.5),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        FilledButton(
          onPressed: ok ? _submit : null,
          style: FilledButton.styleFrom(
            minimumSize: const Size(64, 44),
            padding: const EdgeInsets.symmetric(horizontal: 18),
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.surface,
            disabledBackgroundColor: AppColors.border,
            disabledForegroundColor: AppColors.textSecondary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            textStyle: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          child: const Text('Ekle'),
        ),
      ],
    );
  }
}
