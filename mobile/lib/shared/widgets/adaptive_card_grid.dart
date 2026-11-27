import 'package:flutter/material.dart';

/// Small card groups size to their content; larger text reduces the columns.
class AdaptiveCardGrid extends StatelessWidget {
  const AdaptiveCardGrid({
    super.key,
    required this.children,
    this.maxColumns = 2,
    this.minCardWidth = 140,
    this.spacing = 12,
  });
  final List<Widget> children;
  final int maxColumns;
  final double minCardWidth;
  final double spacing;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
      final columns =
          ((constraints.maxWidth + spacing) / (minCardWidth * scale + spacing))
              .floor()
              .clamp(1, maxColumns);
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var start = 0; start < children.length; start += columns) ...[
            if (start > 0) SizedBox(height: spacing),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var offset = 0; offset < columns; offset++) ...[
                    if (offset > 0) SizedBox(width: spacing),
                    Expanded(
                      child: start + offset < children.length
                          ? children[start + offset]
                          : const SizedBox(),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      );
    },
  );
}
