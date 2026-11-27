import 'dart:math' as math;

import 'package:egitim_ussu_mobile/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// K6 kadranı: 6°'lik aralıkla 60 çentik (her 5.si 18px, diğerleri 12px).
/// İlk [filled] çentik çalışırken teal, molada turuncu; kalanlar gri.
/// Animasyonsuzdur — kronometre her saniye yeniden çizer.
class TickDial extends StatelessWidget {
  const TickDial({
    super.key,
    required this.filled,
    required this.onBreak,
    required this.child,
    this.semanticLabel,
    this.size = 248,
  });

  static const int tickCount = 60;

  /// Dolu çentik sayısı (0…60).
  final int filled;
  final bool onBreak;

  /// Kadranın ortasındaki içerik (süre, hedef, kalan).
  final Widget child;
  final String? semanticLabel;
  final double size;

  @override
  Widget build(BuildContext context) {
    final Color on = onBreak ? AppColors.accentOrange : AppColors.accentTeal;
    return Semantics(
      image: semanticLabel != null,
      label: semanticLabel,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          children: <Widget>[
            for (int i = 0; i < tickCount; i++)
              Positioned.fill(
                child: Transform.rotate(
                  angle: i * 6 * math.pi / 180,
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Container(
                      key: const ValueKey<String>('tick'),
                      width: 3,
                      height: i % 5 == 0 ? 18 : 12,
                      decoration: BoxDecoration(
                        color: i < filled ? on : AppColors.border,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                ),
              ),
            Positioned.fill(
              child: Padding(
                // En uzun çentiğin (18) içinde kalsın.
                padding: const EdgeInsets.all(26),
                child: Center(child: child),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
