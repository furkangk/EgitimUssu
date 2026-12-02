import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/test_entry/entry_parts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/test_entry/test_entry_logic.dart';
import 'package:flutter/material.dart';

/// Genel denemenin "Bölümler" kartı: her bölüm = ad + bölüm neti ve altında
/// Soru / Doğru / Yanlış / Boş (Boş salt okunur). [removable] iken (Diğer)
/// satırların sağında `×` vardır. En altta Toplam net.
class SectionsCard extends StatelessWidget {
  const SectionsCard({
    super.key,
    required this.keyPrefix,
    required this.sections,
    required this.divisor,
    required this.onChanged,
    this.removable = false,
    this.onRemove,
    this.footer,
  });

  /// Kutu anahtarları: hazır sınavda `{prefix}-{i}-q`, Diğer'de `{prefix}-{ad}-q`.
  final String keyPrefix;
  final List<EntrySection> sections;
  final int? divisor;
  final void Function(int index, EntrySection section) onChanged;
  final bool removable;
  final ValueChanged<int>? onRemove;

  /// Diğer'de ders ekleme alanı (satırların altında, toplamın üstünde).
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final List<NetCalc> calcs = <NetCalc>[
      for (final EntrySection s in sections) calcNet(s.q, s.d, s.y, divisor),
    ];
    final double total = calcs.fold<double>(0, (a, c) => a + c.net);
    final int totalQ = calcs.fold<int>(0, (a, c) => a + c.q);
    final Widget? extra = footer;
    return EntryCard(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (final (int i, EntrySection s) in sections.indexed)
            _SectionRow(
              key: ValueKey<String>('row-${_rowId(i, s)}'),
              rowId: _rowId(i, s),
              section: s,
              calc: calcs[i],
              divider: i > 0,
              onChanged: (EntrySection v) => onChanged(i, v),
              onRemove: removable && onRemove != null
                  ? () => onRemove!(i)
                  : null,
            ),
          ?extra,
          if (sections.isNotEmpty)
            Container(
              padding: const EdgeInsets.only(top: 14),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: NetTotalRow(
                title: 'Toplam net',
                subtitle: '$totalQ soru · ${ruleText(divisor)}',
                net: formatNet(total),
              ),
            ),
        ],
      ),
    );
  }

  String _rowId(int i, EntrySection s) =>
      removable ? '$keyPrefix-${s.name}' : '$keyPrefix-$i';
}

/// "Net" / "Toplam net" satırı: solda başlık + kural, sağda 32px net.
class NetTotalRow extends StatelessWidget {
  const NetTotalRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.net,
    this.netKey,
  });

  final String title;
  final String subtitle;
  final String net;
  final Key? netKey;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  height: 20 / 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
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
        Text(
          net,
          key: netKey,
          style: const TextStyle(
            fontSize: 32,
            height: 36 / 32,
            fontWeight: FontWeight.w800,
            color: AppColors.primary,
            fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _SectionRow extends StatelessWidget {
  const _SectionRow({
    super.key,
    required this.rowId,
    required this.section,
    required this.calc,
    required this.divider,
    required this.onChanged,
    this.onRemove,
  });

  final String rowId;
  final EntrySection section;
  final NetCalc calc;
  final bool divider;
  final ValueChanged<EntrySection> onChanged;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final VoidCallback? remove = onRemove;
    final String name = section.name;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        border: divider
            ? const Border(top: BorderSide(color: AppColors.divider))
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 24),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    name,
                    style: const TextStyle(
                      fontSize: 15,
                      height: 20 / 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  formatNet(calc.net),
                  style: const TextStyle(
                    fontSize: 17,
                    height: 22 / 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                    fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 6),
                const Text(
                  'net',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                // Kaydırma (translate) yok: 44×44 alanın tamamı satırın
                // sınırları içinde kalmalı, yoksa kenarlar dokunma almaz.
                if (remove != null)
                  EntryIconButton(
                    icon: Icons.close_rounded,
                    label: '$name dersini çıkar',
                    onPressed: remove,
                    bordered: false,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Expanded(
                child: _Cell(
                  label: 'Soru',
                  labelColor: AppColors.textBody,
                  child: _box('q', section.q, 'Soru', calc.q == 0, (v) {
                    onChanged(section.copyWith(q: v));
                  }),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _Cell(
                  label: 'Doğru',
                  labelColor: AppColors.successText,
                  bold: true,
                  child: _box('d', section.d, 'Doğru', calc.over, (v) {
                    onChanged(section.copyWith(d: v));
                  }),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _Cell(
                  label: 'Yanlış',
                  labelColor: AppColors.error,
                  bold: true,
                  child: _box('y', section.y, 'Yanlış', calc.over, (v) {
                    onChanged(section.copyWith(y: v));
                  }),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _Cell(
                  label: 'Boş',
                  labelColor: AppColors.textBody,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 44),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.tabBackground,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      calc.over ? '—' : '${calc.b}',
                      semanticsLabel:
                          '$name boş ${calc.over ? 'hesaplanamadı' : calc.b}',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textBody,
                        fontFeatures: <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _box(
    String field,
    String value,
    String label,
    bool error,
    ValueChanged<String> onChanged,
  ) {
    return CountField(
      key: ValueKey<String>('$rowId-$field'),
      value: value,
      onChanged: onChanged,
      semanticLabel: '${section.name} $label',
      error: error,
      fontSize: 17,
      fontWeight: FontWeight.w700,
      radius: 10,
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({
    required this.label,
    required this.labelColor,
    required this.child,
    this.bold = false,
  });

  final String label;
  final Color labelColor;
  final bool bold;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ExcludeSemantics(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              height: 16 / 12,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
              color: labelColor,
            ),
          ),
        ),
        const SizedBox(height: 4),
        child,
      ],
    );
  }
}

/// Diğer'de yerinde açılan ders ekleme alanı. Bölüm yokken başlık
/// "Denemedeki dersleri ekle" + ipucu; varken "Başka ders ekle" + Bitti.
class OtherAddArea extends StatelessWidget {
  const OtherAddArea({
    super.key,
    required this.hasSections,
    required this.chips,
    required this.naming,
    required this.onPick,
    required this.onOpenNaming,
    required this.onAddNew,
    required this.canAddNew,
    required this.onDone,
  });

  final bool hasSections;
  final List<String> chips;
  final bool naming;
  final ValueChanged<String> onPick;
  final VoidCallback onOpenNaming;
  final ValueChanged<String> onAddNew;
  final bool Function(String name) canAddNew;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        border: hasSections
            ? const Border(top: BorderSide(color: AppColors.divider))
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: EntryLabel(
                  hasSections ? 'Başka ders ekle' : 'Denemedeki dersleri ekle',
                ),
              ),
              if (hasSections)
                TextButton(
                  onPressed: onDone,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(44, 44),
                    foregroundColor: AppColors.infoText,
                    textStyle: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  child: const Text('Bitti'),
                ),
            ],
          ),
          if (!hasSections) ...<Widget>[
            const SizedBox(height: 4),
            const Text(
              'Denemendeki dersleri seç ya da adını yaz; her birinin soru '
              'sayısını sen girersin.',
              style: TextStyle(
                fontSize: 13,
                height: 18 / 13,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final String c in chips)
                EntryChip(
                  label: c,
                  style: EntryChipStyle.add,
                  onTap: () => onPick(c),
                ),
              if (!naming)
                EntryChip(
                  label: 'Yeni ders',
                  style: EntryChipStyle.dashed,
                  onTap: onOpenNaming,
                ),
            ],
          ),
          if (naming) ...<Widget>[
            const SizedBox(height: 8),
            InlineNameField(
              fieldKey: const ValueKey<String>('other-new-field'),
              hintText: 'Ders adı',
              semanticLabel: 'Yeni dersin adı',
              canAdd: canAddNew,
              onAdd: onAddNew,
            ),
          ],
        ],
      ),
    );
  }
}

/// Diğer'de bölüm varken ders eklemeyi açan kesik kenarlı düğme.
class AddSectionButton extends StatelessWidget {
  const AddSectionButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.divider)),
      ),
      child: Semantics(
        button: true,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onTap,
            child: CustomPaint(
              painter: const DashedPillPainter(
                color: AppColors.dashedBorder,
                radius: 12,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Icon(
                        Icons.add_rounded,
                        size: 18,
                        color: AppColors.primary,
                      ),
                      SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Ders ekle',
                          textAlign: TextAlign.center,
                          style: TextStyle(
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
      ),
    );
  }
}
