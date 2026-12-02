import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/core/theme/app_shadows.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/timer/timer_form_parts.dart';
import 'package:egitim_ussu_mobile/shared/widgets/app_switch.dart';
import 'package:flutter/material.dart';

/// Düzenleyici denetimlerinin anahtarları. Sayfada aynı anda tek düzenleyici
/// açık olduğundan sabittir (testler bunlarla bulur).
const ValueKey<String> goalMinusKey = ValueKey<String>('goal-minus');
const ValueKey<String> goalPlusKey = ValueKey<String>('goal-plus');
const ValueKey<String> goalSwitchKey = ValueKey<String>('goal-switch');

const List<FontFeature> _tabular = <FontFeature>[FontFeature.tabularFigures()];

/// Hedef kartının renk tonu: ikon karosu ve ilerleme çubuğu.
class GoalTone {
  const GoalTone({
    required this.tileBackground,
    required this.tileForeground,
    required this.bar,
    required this.track,
  });

  final Color tileBackground;
  final Color tileForeground;
  final Color bar;
  final Color track;

  static const GoalTone daily = GoalTone(
    tileBackground: AppColors.primaryLight,
    tileForeground: AppColors.primary,
    bar: AppColors.accentTeal,
    track: AppColors.tealSurface,
  );

  static const GoalTone weekly = GoalTone(
    tileBackground: AppColors.tealSurface,
    tileForeground: AppColors.tealText,
    bar: AppColors.accentTeal,
    track: AppColors.tealSurface,
  );

  static const GoalTone net = GoalTone(
    tileBackground: AppColors.successSurface,
    tileForeground: AppColors.successText,
    bar: AppColors.accentGreen,
    track: AppColors.successSurface,
  );
}

/// H1 hedef kartı: 40px ikon karosu, gri başlık (13/600), değer (20/800) ya da
/// rozet, 44px kalem; altında [children] (ilerleme, açıklama, düzenleyici) 12
/// aralıkla dizilir. Kalem [onEdit] null ise çizilmez (kart düzenlenirken).
class GoalCard extends StatelessWidget {
  const GoalCard({
    super.key,
    required this.icon,
    required this.tone,
    required this.title,
    this.value,
    this.valueMuted = false,
    this.badge,
    this.editKey,
    this.editLabel,
    this.onEdit,
    this.children = const <Widget>[],
  });

  final IconData icon;
  final GoalTone tone;
  final String title;

  /// Ana değer ("1 sa", "30 net", "Yok"). [badge] verilirse yerine o çizilir.
  final String? value;

  /// Değer "Yok" gibi boş durumdaysa gri yazılır.
  final bool valueMuted;
  final Widget? badge;
  final Key? editKey;
  final String? editLabel;
  final VoidCallback? onEdit;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
          boxShadow: AppShadows.soft,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _header(),
            for (final Widget child in children) ...<Widget>[
              const SizedBox(height: 12),
              child,
            ],
          ],
        ),
      ),
    );
  }

  Widget _header() {
    return Row(
      children: <Widget>[
        ExcludeSemantics(
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: tone.tileBackground,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: tone.tileForeground),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 18 / 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              badge ??
                  Text(
                    value ?? '',
                    style: TextStyle(
                      fontSize: 20,
                      height: 26 / 20,
                      fontWeight: FontWeight.w800,
                      color: valueMuted
                          ? AppColors.textSecondary
                          : AppColors.textPrimary,
                      fontFeatures: _tabular,
                    ),
                  ),
            ],
          ),
        ),
        if (onEdit != null) ...<Widget>[
          const SizedBox(width: 12),
          _EditButton(key: editKey, label: editLabel ?? title, onTap: onEdit!),
        ],
      ],
    );
  }
}

class _EditButton extends StatelessWidget {
  const _EditButton({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        label: label,
        onTap: onTap,
        excludeSemantics: true,
        child: Material(
          color: AppColors.primaryLight,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: const SizedBox(
              width: 44,
              height: 44,
              child: Icon(
                Icons.edit_outlined,
                size: 18,
                color: AppColors.primary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 8px ilerleme çubuğu + açıklama (12/500 gri) ve oran (12/700).
class GoalProgress extends StatelessWidget {
  const GoalProgress({
    super.key,
    required this.fraction,
    required this.caption,
    required this.ratio,
    required this.tone,
    required this.semanticLabel,
  });

  /// 0..1 arası doluluk.
  final double fraction;
  final String caption;
  final String ratio;
  final GoalTone tone;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final double value = fraction.clamp(0, 1).toDouble();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Semantics(
          label: semanticLabel,
          value: '%${(value * 100).round()}',
          child: Container(
            height: 8,
            alignment: Alignment.centerLeft,
            decoration: BoxDecoration(
              color: tone.track,
              borderRadius: BorderRadius.circular(999),
            ),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(end: value),
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
              builder: (context, animated, _) => FractionallySizedBox(
                widthFactor: animated,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: tone.bar,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        LayoutBuilder(
          builder: (context, constraints) {
            final Widget captionText = Text(caption, style: _captionStyle);
            final Widget ratioText = Text(ratio, style: _ratioStyle);
            // Oran sağda; açıklamaya yer kalmıyorsa (dar ekran / büyük yazı)
            // oran alt satıra iner — taşma olmaz.
            final bool fits =
                _textWidth(context, ratio, _ratioStyle) + 8 + _captionMin <=
                constraints.maxWidth;
            if (!fits) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[captionText, ratioText],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(child: captionText),
                const SizedBox(width: 8),
                ratioText,
              ],
            );
          },
        ),
      ],
    );
  }

  static const double _captionMin = 96;

  static const TextStyle _captionStyle = TextStyle(
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w500,
    color: AppColors.textSecondary,
  );

  static const TextStyle _ratioStyle = TextStyle(
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
    fontFeatures: _tabular,
  );
}

/// Ölçümde kullanılan stil: çizimdeki gibi ortam `DefaultTextStyle`'ı (temanın
/// Inter ailesi, harf aralığı vb.) ile birleştirilir. Yalnız [style] ile
/// ölçmek motorun varsayılan fontuna düşer ve çizilenden farklı genişlik verir.
TextStyle goalMeasureStyle(BuildContext context, TextStyle style) =>
    DefaultTextStyle.of(context).style.merge(style);

/// Metnin çizildiği stil ve geçerli yazı ölçeğiyle tek satır genişliği
/// (yerleşim kararları için).
double _textWidth(BuildContext context, String text, TextStyle style) {
  final TextPainter painter = TextPainter(
    text: TextSpan(text: text, style: goalMeasureStyle(context, style)),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();
  final double width = painter.width;
  painter.dispose();
  return width;
}

/// Kartın gövdesindeki açıklama paragrafı (13/18/500).
class GoalNote extends StatelessWidget {
  const GoalNote(this.text, {super.key, this.color = AppColors.textSecondary});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 13,
        height: 18 / 13,
        fontWeight: FontWeight.w500,
        color: color,
      ),
    );
  }
}

/// Ücretsiz üyede değer yerine gösterilen "Premium" kilit hapı.
class GoalPremiumPill extends StatelessWidget {
  const GoalPremiumPill({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(minHeight: 24),
        padding: const EdgeInsets.fromLTRB(7, 0, 9, 0),
        decoration: BoxDecoration(
          color: AppColors.warningSurfaceStrong,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(
              Icons.lock_outline_rounded,
              size: 13,
              color: AppColors.warningText,
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.warningText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Lacivert çerçeveli 44px "Premium'a geç" düğmesi.
class GoalUpgradeButton extends StatelessWidget {
  const GoalUpgradeButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.lock_outline_rounded, size: 16),
      // Yazı stili Text'te: ButtonStyle.textStyle temanın Inter yazı ailesini ezer.
      label: Text(
        label,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
      ),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(44),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        foregroundColor: AppColors.primary,
        backgroundColor: AppColors.surface,
        side: const BorderSide(color: AppColors.primary),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}

/// Yerinde düzenleyici: üst çizgi, [children] (anahtar, adımlayıcı, ipucu) ve
/// iki sütun `Vazgeç` / `Kaydet` (48px). Açılırken 200 ms soluklaşarak iner.
class GoalEditor extends StatelessWidget {
  const GoalEditor({
    super.key,
    required this.children,
    required this.cancelLabel,
    required this.saveLabel,
    required this.onCancel,
    required this.onSave,
    this.busy = false,
  });

  final List<Widget> children;
  final String cancelLabel;
  final String saveLabel;
  final VoidCallback onCancel;
  final VoidCallback onSave;

  /// Kayıt sürerken düğmeler pasif, Kaydet'te dönen gösterge.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, -4 * (1 - t)),
          child: child,
        ),
      ),
      child: Container(
        padding: const EdgeInsets.only(top: 12),
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.divider)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (final Widget child in children) ...<Widget>[
              child,
              const SizedBox(height: 12),
            ],
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton(
                    onPressed: busy ? null : onCancel,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      foregroundColor: AppColors.primary,
                      backgroundColor: AppColors.surface,
                      side: const BorderSide(color: AppColors.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      cancelLabel,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TimerPrimaryButton(
                    label: saveLabel,
                    busy: busy,
                    minHeight: 48,
                    onPressed: onSave,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Düzenleyicideki "Haftalık hedef koy" / "Net hedefi koy" satırı.
class GoalSwitchRow extends StatelessWidget {
  const GoalSwitchRow({
    super.key,
    required this.label,
    required this.on,
    required this.onTap,
    this.enabled = true,
  });

  final String label;
  final bool on;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Row(
        children: <Widget>[
          Expanded(
            child: ExcludeSemantics(
              child: Text(label, style: _editorLabelStyle),
            ),
          ),
          const SizedBox(width: 12),
          AppSwitch(
            key: goalSwitchKey,
            on: on,
            label: label,
            enabled: enabled,
            onTap: onTap,
          ),
        ],
      ),
    );
  }
}

const TextStyle _editorLabelStyle = TextStyle(
  fontSize: 14,
  height: 20 / 14,
  fontWeight: FontWeight.w600,
  color: AppColors.textPrimary,
);

const TextStyle _stepperValueStyle = TextStyle(
  fontSize: 20,
  height: 24 / 20,
  fontWeight: FontWeight.w800,
  color: AppColors.textPrimary,
  fontFeatures: _tabular,
);

/// "Günde  [−] 1 sa [+]" adımlayıcı: 44px kare düğmeler, ortada 20/800 değer
/// (en az 84 geniş). Yerleşim **o kartın alabileceği en geniş değere**
/// ([widestValueText]) göre bir kez seçilir; böylece adımlarken düğmeler parmağın
/// altından kaymaz. Satıra sığmıyorsa (dar ekran / büyük yazı) etiket üste
/// geçer, düğmeler kenarlara yaslanır — taşma olmaz.
class GoalStepper extends StatelessWidget {
  const GoalStepper({
    super.key,
    required this.label,
    required this.valueText,
    required this.widestValueText,
    required this.decreaseLabel,
    required this.increaseLabel,
    required this.onDecrease,
    required this.onIncrease,
  });

  final String label;
  final String valueText;

  /// Bu adımlayıcının gösterebileceği en geniş değer (ör. "49 sa 30 dk").
  final String widestValueText;
  final String decreaseLabel;
  final String increaseLabel;

  /// Sınıra gelindiğinde null → düğme pasif.
  final VoidCallback? onDecrease;
  final VoidCallback? onIncrease;

  static const double _button = 44;
  static const double _gap = 12;
  static const double _valueMin = 84;

  @override
  Widget build(BuildContext context) {
    final Widget minus = StepSquareButton(
      key: goalMinusKey,
      icon: Icons.remove_rounded,
      tooltip: decreaseLabel,
      onPressed: onDecrease,
    );
    final Widget plus = StepSquareButton(
      key: goalPlusKey,
      icon: Icons.add_rounded,
      tooltip: increaseLabel,
      onPressed: onIncrease,
    );
    final Widget value = Semantics(
      liveRegion: true,
      child: Text(
        valueText,
        textAlign: TextAlign.center,
        style: _stepperValueStyle,
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final double widest = _textWidth(
          context,
          widestValueText,
          _stepperValueStyle,
        );
        // Sabit değer kutusu: hem − hem + düğmesi adımlarken yerinde kalır.
        final double valueBox = (widest > _valueMin ? widest : _valueMin)
            .ceilToDouble();
        final double needed =
            _textWidth(context, label, _editorLabelStyle) +
            _gap * 3 +
            _button * 2 +
            valueBox;
        if (needed <= constraints.maxWidth) {
          return Row(
            children: <Widget>[
              Expanded(child: Text(label, style: _editorLabelStyle)),
              const SizedBox(width: _gap),
              minus,
              const SizedBox(width: _gap),
              SizedBox(width: valueBox, child: value),
              const SizedBox(width: _gap),
              plus,
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(label, style: _editorLabelStyle),
            const SizedBox(height: 8),
            Row(
              // Değer sarılıp uzasa da düğmeler üstte, yerinde kalır.
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                minus,
                const SizedBox(width: _gap),
                Expanded(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: _button),
                    child: Center(child: value),
                  ),
                ),
                const SizedBox(width: _gap),
                plus,
              ],
            ),
          ],
        );
      },
    );
  }
}

/// Düzenleyicideki ipucu satırı (12/17/500 gri).
class GoalHint extends StatelessWidget {
  const GoalHint(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        height: 17 / 12,
        fontWeight: FontWeight.w500,
        color: AppColors.textSecondary,
      ),
    );
  }
}
