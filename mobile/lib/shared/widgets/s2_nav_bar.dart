import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// [S2NavBar] içindeki tek sekme. Seçili olmayan sekmede çizgi [icon],
/// seçilide dolu [selectedIcon] çizilir.
class S2NavItem {
  const S2NavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;

  /// Seçili sekmede çağrılmaz; `null` ise sekme devre dışıdır.
  final VoidCallback? onTap;
}

/// Üç rolün (öğretmen/öğrenci/veli) ortak düz alt menüsü (S2): beyaz çubuk,
/// üstte 1px çizgi, seçili sekmede dolu ikon + lacivert etiket + 28x2 çizgi.
class S2NavBar extends StatelessWidget {
  const S2NavBar({super.key, required this.items});

  final List<S2NavItem> items;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.navBorder)),
      ),
      padding: EdgeInsets.fromLTRB(
        8,
        10,
        8,
        22 + MediaQuery.of(context).padding.bottom,
      ),
      child: Row(
        children: <Widget>[
          for (final item in items) Expanded(child: _S2NavTile(item: item)),
        ],
      ),
    );
  }
}

class _S2NavTile extends StatelessWidget {
  const _S2NavTile({required this.item});

  final S2NavItem item;

  @override
  Widget build(BuildContext context) {
    final selected = item.selected;
    final color = selected ? AppColors.primary : AppColors.navInactive;
    // Seçili sekmeye dokunmak bir şey yapmaz; ekran okuyucu onu "düğme" diye
    // duyurmasın, yalnız "seçili" desin (eylemsiz düğme olmasın).
    return Semantics(
      selected: selected,
      button: !selected,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: selected ? null : item.onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                key: selected ? const ValueKey('s2-indicator') : null,
                width: 28,
                height: 2,
                color: selected ? AppColors.primary : Colors.transparent,
              ),
              const SizedBox(height: 6),
              Icon(
                selected ? item.selectedIcon : item.icon,
                size: 23,
                color: color,
              ),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  item.label,
                  maxLines: 1,
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
