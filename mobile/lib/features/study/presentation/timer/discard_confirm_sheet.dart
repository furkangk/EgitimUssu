import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

/// Kronometredeki × için alttan açılan onay (K6 "İptal"). Yalnız "İptal et"
/// `true` döner; "Çalışmaya dön", dışarı dokunma ve sistem geri `false`.
Future<bool> showDiscardConfirm(
  BuildContext context, {
  required int elapsedMinutes,
}) {
  final AppLocalizations l10n = AppLocalizations.of(context);
  return showDangerConfirm(
    context,
    title: l10n.krono_confirmTitle,
    body: l10n.krono_confirmBody(elapsedMinutes),
    keepLabel: l10n.krono_confirmBack,
    confirmLabel: l10n.krono_confirmDiscard,
    keepKey: const Key('krono-confirm-back'),
    confirmKey: const Key('krono-confirm-discard'),
  );
}

/// Geri alınamaz işlem için alttan açılan onay (K6 kalıbı): başlık, açıklama,
/// [keepLabel] lacivert dolu, [confirmLabel] kırmızı çerçeveli. Yalnız onay
/// `true` döner; vazgeç, dışarı dokunma ve sistem geri `false`.
Future<bool> showDangerConfirm(
  BuildContext context, {
  required String title,
  required String body,
  required String keepLabel,
  required String confirmLabel,
  Key? keepKey,
  Key? confirmKey,
}) async {
  final bool? result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => _DangerConfirmSheet(
      title: title,
      body: body,
      keepLabel: keepLabel,
      confirmLabel: confirmLabel,
      keepKey: keepKey,
      confirmKey: confirmKey,
    ),
  );
  return result ?? false;
}

class _DangerConfirmSheet extends StatelessWidget {
  const _DangerConfirmSheet({
    required this.title,
    required this.body,
    required this.keepLabel,
    required this.confirmLabel,
    this.keepKey,
    this.confirmKey,
  });

  final String title;
  final String body;
  final String keepLabel;
  final String confirmLabel;
  final Key? keepKey;
  final Key? confirmKey;

  @override
  Widget build(BuildContext context) {
    final double bottom = MediaQuery.paddingOf(context).bottom;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 28 + bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Semantics(
            header: true,
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                height: 24 / 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            body,
            style: const TextStyle(
              fontSize: 14,
              height: 20 / 14,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: _SheetButton(
                  key: keepKey,
                  label: keepLabel,
                  background: AppColors.primary,
                  foreground: AppColors.surface,
                  onTap: () => Navigator.of(context).pop(false),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _SheetButton(
                  key: confirmKey,
                  label: confirmLabel,
                  background: AppColors.surface,
                  foreground: AppColors.error,
                  border: AppColors.errorBorder,
                  onTap: () => Navigator.of(context).pop(true),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 52px, köşe 12, 15/700 yazılı onay düğmesi; uzun metinde iki satıra iner.
class _SheetButton extends StatelessWidget {
  const _SheetButton({
    super.key,
    required this.label,
    required this.background,
    required this.foreground,
    required this.onTap,
    this.border,
  });

  final String label;
  final Color background;
  final Color foreground;
  final Color? border;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(12);
    return Semantics(
      button: true,
      child: Material(
        color: background,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: border == null ? BorderSide.none : BorderSide(color: border!),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Center(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: foreground,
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
