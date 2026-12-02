import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/reporting/presentation/analysis/analysis_format.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

/// PDF satırının hali.
/// - [open]: "Son bir ayın özeti" + Oluştur
/// - [plus]: üyelik Premium değil (biliniyor ya da sunucu 402 döndü) → Plus'a geç
/// - [empty]: rapora girecek veri yok → pasif Oluştur
/// - [blocked]: iki tür de paylaşılmıyor → pasif Oluştur
enum ReportRowMode { open, plus, empty, blocked }

/// AN3: tek satırlık PDF gelişim raporu kartı.
class AnalysisReportRow extends StatelessWidget {
  const AnalysisReportRow({
    super.key,
    required this.mode,
    required this.generating,
    this.onGenerate,
    this.onPlus,
  });

  final ReportRowMode mode;
  final bool generating;
  final VoidCallback? onGenerate;
  final VoidCallback? onPlus;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String sub = switch (mode) {
      ReportRowMode.open => l10n.analysis_reportOpen,
      ReportRowMode.plus => l10n.analysis_reportPlus,
      ReportRowMode.empty => l10n.analysis_reportEmpty,
      ReportRowMode.blocked => l10n.analysis_reportBlocked,
    };
    final ButtonStyle filled = FilledButton.styleFrom(
      backgroundColor: AppColors.primary,
      foregroundColor: AppColors.surface,
      disabledBackgroundColor: AppColors.border,
      disabledForegroundColor: AppColors.textBody,
      minimumSize: const Size(0, 44),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
    );
    final Widget action = switch (mode) {
      ReportRowMode.open => FilledButton(
        style: filled,
        onPressed: generating ? null : onGenerate,
        child: Text(
          generating ? l10n.analysis_reportBusy : l10n.analysis_reportCreate,
        ),
      ),
      ReportRowMode.plus => OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.border),
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
        onPressed: onPlus,
        child: Text(l10n.perf_goPlus),
      ),
      ReportRowMode.empty || ReportRowMode.blocked => FilledButton(
        style: filled,
        onPressed: null,
        child: Text(l10n.analysis_reportCreate),
      ),
    };

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      decoration: analysisCardDecoration(),
      child: Row(
        children: <Widget>[
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.infoSurface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.picture_as_pdf_outlined,
              size: 20,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  l10n.analysis_reportTitle,
                  style: const TextStyle(
                    fontSize: 15,
                    height: 20 / 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  sub,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 16 / 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textBody,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          action,
        ],
      ),
    );
  }
}
