import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/core/theme/app_shadows.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/test_entry/entry_parts.dart';
import 'package:egitim_ussu_mobile/features/study/presentation/test_entry/test_entry_logic.dart';
import 'package:flutter/material.dart';

/// Kayıttan sonra gösterilen özetin verisi.
class EntrySummaryData {
  const EntrySummaryData({
    required this.title,
    required this.subtitle,
    required this.net,
    required this.rows,
    this.comparison,
  });

  final String title;
  final String subtitle;
  final double net;
  final List<(String, String)> rows;

  /// Yalnız önceki kayıt bulunduysa (`comparisonOf`).
  final ({String text, bool up})? comparison;
}

/// Özet: yeşil onay, başlık, alt satır, 44px net, karşılaştırma hapı, satırlar;
/// **Yeni sonuç gir** · **Tamam**.
class EntrySummaryView extends StatelessWidget {
  const EntrySummaryView({
    super.key,
    required this.data,
    required this.onAgain,
    required this.onDone,
  });

  final EntrySummaryData data;
  final VoidCallback onAgain;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final ({String text, bool up})? cmp = data.comparison;
    final double bottom = MediaQuery.paddingOf(context).bottom;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 24 + bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
              boxShadow: AppShadows.soft,
            ),
            child: Column(
              children: <Widget>[
                const ExcludeSemantics(
                  child: CircleAvatar(
                    radius: 28,
                    backgroundColor: AppColors.successSurface,
                    child: Icon(
                      Icons.check_rounded,
                      size: 28,
                      color: AppColors.successText,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Semantics(
                  header: true,
                  child: Text(
                    data.title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 22,
                      height: 28 / 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  data.subtitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 20 / 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.end,
                  spacing: 6,
                  children: <Widget>[
                    Text(
                      formatNet(data.net),
                      style: const TextStyle(
                        fontSize: 44,
                        height: 48 / 44,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                        fontFeatures: <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.only(bottom: 6),
                      child: Text(
                        'net',
                        style: TextStyle(
                          fontSize: 16,
                          height: 20 / 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textBody,
                        ),
                      ),
                    ),
                  ],
                ),
                if (cmp != null) ...<Widget>[
                  const SizedBox(height: 8),
                  Container(
                    constraints: const BoxConstraints(minHeight: 28),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: cmp.up
                          ? AppColors.successSurface
                          : AppColors.tabBackground,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      cmp.text,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: cmp.up
                            ? AppColors.successText
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                for (final (String k, String v) in data.rows)
                  _SummaryRow(label: k, value: v),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              Expanded(
                child: _SummaryButton(
                  label: 'Yeni sonuç gir',
                  filled: false,
                  onTap: onAgain,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SummaryButton(
                  label: 'Tamam',
                  filled: true,
                  onTap: onDone,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.divider)),
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              value,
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
    );
  }
}

class _SummaryButton extends StatelessWidget {
  const _SummaryButton({
    required this.label,
    required this.filled,
    required this.onTap,
  });

  final String label;
  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ButtonStyle style = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll<Size>(Size(0, 52)),
      padding: const WidgetStatePropertyAll<EdgeInsets>(
        EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      shape: WidgetStatePropertyAll<OutlinedBorder>(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      textStyle: const WidgetStatePropertyAll<TextStyle>(
        TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
    );
    final Text text = Text(label, textAlign: TextAlign.center);
    return filled
        ? FilledButton(
            onPressed: onTap,
            style: style.copyWith(
              backgroundColor: const WidgetStatePropertyAll<Color>(
                AppColors.primary,
              ),
              foregroundColor: const WidgetStatePropertyAll<Color>(
                AppColors.surface,
              ),
            ),
            child: text,
          )
        : OutlinedButton(
            onPressed: onTap,
            style: style.copyWith(
              foregroundColor: const WidgetStatePropertyAll<Color>(
                AppColors.primary,
              ),
              side: const WidgetStatePropertyAll<BorderSide>(
                BorderSide(color: kEntryControlBorder),
              ),
              backgroundColor: const WidgetStatePropertyAll<Color>(
                AppColors.surface,
              ),
            ),
            child: text,
          );
  }
}
