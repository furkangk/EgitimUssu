import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:egitim_ussu_mobile/features/parent/domain/parent_contracts.dart';
import 'package:egitim_ussu_mobile/features/parent/presentation/widgets/child_avatar.dart';
import 'package:flutter/material.dart';

/// Veli ekranlarının ortak çocuk seçicisi (S2 / ÖM5): harfli yuvarlak avatar +
/// altında ilk ad, yatay kayan şerit.
///
/// - 2'den az çocukta hiçbir şey çizmez.
/// - Şerit, çağıranın yatay boşluğunun (16) içine taşarak sayfa kenarına kadar
///   kayar; böylece 6. çocuk yarım görünür ve kaydırılabildiği anlaşılır.
/// - Renk, [children] listesindeki sıraya göre verilir ([childAvatarColors]).
class ChildAvatarSelector extends StatefulWidget {
  const ChildAvatarSelector({
    super.key,
    required this.children,
    required this.selectedId,
    required this.onSelect,
  });

  final List<ChildLink> children;
  final String? selectedId;
  final ValueChanged<String> onSelect;

  static const double itemWidth = 62;
  static const double gap = 4;
  static const double height = 76;

  @override
  State<ChildAvatarSelector> createState() => _ChildAvatarSelectorState();
}

class _ChildAvatarSelectorState extends State<ChildAvatarSelector> {
  final ScrollController _controller = ScrollController();

  @override
  void initState() {
    super.initState();
    _revealSelectedAfterLayout();
  }

  @override
  void didUpdateWidget(covariant ChildAvatarSelector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedId != widget.selectedId ||
        oldWidget.children.length != widget.children.length) {
      _revealSelectedAfterLayout();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _revealSelectedAfterLayout() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_controller.hasClients) return;
      final index = widget.children.indexWhere(
        (c) => c.studentId == widget.selectedId,
      );
      if (index < 0) return;
      const step = ChildAvatarSelector.itemWidth + ChildAvatarSelector.gap;
      final position = _controller.position;
      final left = index * step;
      final right = left + ChildAvatarSelector.itemWidth;
      double? target;
      if (left < position.pixels) {
        target = left;
      } else if (right > position.pixels + position.viewportDimension) {
        target = right - position.viewportDimension;
      }
      if (target == null) return;
      _controller.jumpTo(
        target.clamp(position.minScrollExtent, position.maxScrollExtent),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final kids = widget.children;
    if (kids.length < 2) return const SizedBox.shrink();
    // Ad satırı sistem yazı boyutuyla büyür (en çok 1.5x); şerit de onunla uzar.
    final nameScaler = MediaQuery.textScalerOf(
      context,
    ).clamp(maxScaleFactor: 1.5);
    return SizedBox(
      height: ChildAvatarSelector.height - 16 + nameScaler.scale(16) + 1,
      child: ListView.separated(
        controller: _controller,
        scrollDirection: Axis.horizontal,
        // Kenara taşma: öğeler çağıranın yatay boşluğuna kadar görünür.
        clipBehavior: Clip.none,
        itemCount: kids.length,
        separatorBuilder: (_, _) =>
            const SizedBox(width: ChildAvatarSelector.gap),
        itemBuilder: (context, index) {
          final child = kids[index];
          return _ChildAvatarItem(
            nameScaler: nameScaler,
            name: child.displayName,
            colorIndex: index,
            selected: child.studentId == widget.selectedId,
            onTap: () => widget.onSelect(child.studentId),
          );
        },
      ),
    );
  }
}

class _ChildAvatarItem extends StatelessWidget {
  const _ChildAvatarItem({
    required this.nameScaler,
    required this.name,
    required this.colorIndex,
    required this.selected,
    required this.onTap,
  });

  final TextScaler nameScaler;
  final String name;
  final int colorIndex;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final firstName = name.trim().split(RegExp(r'\s+')).first;
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: name,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          width: ChildAvatarSelector.itemWidth,
          child: Column(
            children: <Widget>[
              AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: 56,
                height: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? AppColors.primary : Colors.transparent,
                    width: 2,
                  ),
                ),
                child: ChildAvatar(name: name, colorIndex: colorIndex),
              ),
              const SizedBox(height: 4),
              Text(
                firstName,
                textScaler: nameScaler,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  height: 16 / 12.5,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected ? AppColors.primary : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
