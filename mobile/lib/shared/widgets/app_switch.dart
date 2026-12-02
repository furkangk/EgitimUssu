import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// Ortak açma/kapama anahtarı (paylaşım kartı ve hedef düzenleyicisi).
///
/// 52×32 görünür gövde, ≥48 dokunma alanı. Açık: lacivert dolgu + 24px beyaz
/// düğme. Kapalı: 2px gri çerçeve, `tabBackground` zemin + 16px gri düğme.
/// Ekran okuyucu [label] ile açık/kapalı durumunu okur.
class AppSwitch extends StatelessWidget {
  const AppSwitch({
    super.key,
    required this.on,
    required this.label,
    required this.onTap,
    this.enabled = true,
  });

  final bool on;
  final String label;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      toggled: on,
      enabled: enabled,
      label: label,
      child: InkResponse(
        onTap: enabled ? onTap : null,
        radius: 28,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 52, minHeight: 48),
          child: Center(
            child: Container(
              width: 52,
              height: 32,
              decoration: BoxDecoration(
                color: on ? AppColors.primary : AppColors.tabBackground,
                borderRadius: BorderRadius.circular(999),
                border: on
                    ? null
                    : Border.all(color: AppColors.textSecondary, width: 2),
              ),
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 160),
                alignment: on ? Alignment.centerRight : Alignment.centerLeft,
                child: Padding(
                  padding: EdgeInsets.all(on ? 4 : 6),
                  child: Container(
                    width: on ? 24 : 16,
                    height: on ? 24 : 16,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: on ? Colors.white : AppColors.textSecondary,
                    ),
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
