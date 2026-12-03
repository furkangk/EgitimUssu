import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/core/theme/app_shadows.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Ç7 kısayolları: başlıksız, 4 sütun (Derslerim · Ödevlerim · Hedeflerim · Performans).
class HomeShortcuts extends StatelessWidget {
  const HomeShortcuts({super.key, required this.studentId});

  final String studentId;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _Shortcut(
          icon: Icons.menu_book_rounded,
          color: AppColors.primary,
          label: l10n.study_myLessons,
          onTap: () => context.go('/student/lessons'),
        ),
        _Shortcut(
          icon: Icons.assignment_rounded,
          color: AppColors.purpleText,
          label: l10n.p19list_myAssignments,
          onTap: () =>
              context.push('/student/assignments?studentId=$studentId'),
        ),
        _Shortcut(
          icon: Icons.flag_rounded,
          color: AppColors.successText,
          label: l10n.study_myGoals,
          onTap: () =>
              context.push('/student/goals-overview?studentId=$studentId'),
        ),
        _Shortcut(
          icon: Icons.insights_rounded,
          color: AppColors.warningText,
          label: l10n.study_myPerformance,
          onTap: () => context.go('/student/performance'),
        ),
      ],
    );
  }
}

class _Shortcut extends StatelessWidget {
  const _Shortcut({
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        button: true,
        label: label,
        // excludeSemantics alt ağacın dokunma eylemini de siler: ekran okuyucu için ayrıca.
        onTap: onTap,
        excludeSemantics: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Column(
            children: <Widget>[
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                  boxShadow: AppShadows.soft,
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
