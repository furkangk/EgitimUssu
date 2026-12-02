import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

/// Profil PR2 alttan açılan sayfaları (K6 onay sayfası görünümü).

/// Veli talebi yanıtı.
enum ParentRequestAnswer { approve, reject }

/// "Kimi eklemek istiyorsun?" seçimi.
enum ProfileAddChoice { teacher, parent }

Future<T?> _showProfileSheet<T>(BuildContext context, WidgetBuilder builder) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (BuildContext sheetContext) {
      final double bottom = MediaQuery.paddingOf(sheetContext).bottom;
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
            builder(sheetContext),
          ],
        ),
      );
    },
  );
}

const TextStyle _titleStyle = TextStyle(
  fontSize: 18,
  height: 24 / 18,
  fontWeight: FontWeight.w800,
  color: AppColors.textPrimary,
);

const TextStyle _bodyStyle = TextStyle(
  fontSize: 14,
  height: 20 / 14,
  fontWeight: FontWeight.w500,
  color: AppColors.textBody,
);

/// Bekleyen veli talebi: [ParentRequestAnswer] ya da kapatılırsa `null`.
Future<ParentRequestAnswer?> showParentRequestSheet(
  BuildContext context, {
  required String name,
  required String initials,
}) {
  return _showProfileSheet<ParentRequestAnswer>(context, (
    BuildContext sheetContext,
  ) {
    final AppLocalizations l = AppLocalizations.of(sheetContext);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            ExcludeSemantics(
              child: Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: AppColors.warningSurfaceStrong,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  initials,
                  textScaler: TextScaler.noScaling,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.warningText,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  l.profile_parentRequestTitle(name),
                  style: _titleStyle,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(l.profile_parentRequestBody, style: _bodyStyle),
        const SizedBox(height: 20),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: ProfileSheetButton(
                key: const Key('profile-parent-reject'),
                label: l.profile_reject,
                background: AppColors.surface,
                foreground: AppColors.textBody,
                border: AppColors.dashedBorder,
                onTap: () =>
                    Navigator.of(sheetContext).pop(ParentRequestAnswer.reject),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ProfileSheetButton(
                key: const Key('profile-parent-approve'),
                label: l.profile_approve,
                background: AppColors.primary,
                foreground: AppColors.surface,
                onTap: () =>
                    Navigator.of(sheetContext).pop(ParentRequestAnswer.approve),
              ),
            ),
          ],
        ),
      ],
    );
  });
}

/// "Kimi eklemek istiyorsun?" — öğretmen kodu ya da veli daveti.
Future<ProfileAddChoice?> showProfileAddSheet(BuildContext context) {
  return _showProfileSheet<ProfileAddChoice>(context, (
    BuildContext sheetContext,
  ) {
    final AppLocalizations l = AppLocalizations.of(sheetContext);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Semantics(
          header: true,
          child: Text(l.profile_addTitle, style: _titleStyle),
        ),
        const SizedBox(height: 12),
        _AddOption(
          icon: Icons.school_outlined,
          tone: AppColors.primaryLight,
          ink: AppColors.primary,
          title: l.profile_addTeacher,
          help: l.profile_addTeacherHelp,
          onTap: () => Navigator.of(sheetContext).pop(ProfileAddChoice.teacher),
        ),
        const SizedBox(height: 8),
        _AddOption(
          icon: Icons.family_restroom_outlined,
          tone: AppColors.tabBackground,
          ink: AppColors.textBody,
          title: l.profile_inviteParent,
          help: l.profile_inviteParentHelp,
          onTap: () => Navigator.of(sheetContext).pop(ProfileAddChoice.parent),
        ),
      ],
    );
  });
}

/// Çıkış onayı: yalnız "Çıkış yap" `true` döner.
Future<bool> showLogoutConfirm(BuildContext context) async {
  final bool? result = await _showProfileSheet<bool>(context, (
    BuildContext sheetContext,
  ) {
    final AppLocalizations l = AppLocalizations.of(sheetContext);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Semantics(
          header: true,
          child: Text(l.profile_logoutTitle, style: _titleStyle),
        ),
        const SizedBox(height: 12),
        Text(l.profile_logoutBody, style: _bodyStyle),
        const SizedBox(height: 20),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: ProfileSheetButton(
                key: const Key('profile-logout-cancel'),
                label: l.profile_cancel,
                background: AppColors.primary,
                foreground: AppColors.surface,
                onTap: () => Navigator.of(sheetContext).pop(false),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ProfileSheetButton(
                key: const Key('profile-logout-confirm'),
                label: l.profile_logout,
                background: AppColors.surface,
                foreground: AppColors.error,
                border: AppColors.errorBorder,
                onTap: () => Navigator.of(sheetContext).pop(true),
              ),
            ),
          ],
        ),
      ],
    );
  });
  return result ?? false;
}

/// Alttan sayfa düğmesi (48px, köşe 12).
class ProfileSheetButton extends StatelessWidget {
  const ProfileSheetButton({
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
            constraints: const BoxConstraints(minHeight: 48),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    height: 20 / 15,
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

class _AddOption extends StatelessWidget {
  const _AddOption({
    required this.icon,
    required this.tone,
    required this.ink,
    required this.title,
    required this.help,
    required this.onTap,
  });

  final IconData icon;
  final Color tone;
  final Color ink;
  final String title;
  final String help;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(14);
    return Semantics(
      button: true,
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: const BorderSide(color: AppColors.border),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: tone,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, size: 19, color: ink),
                  ),
                  const SizedBox(width: 12),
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
                          help,
                          style: const TextStyle(
                            fontSize: 13,
                            height: 18 / 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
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
