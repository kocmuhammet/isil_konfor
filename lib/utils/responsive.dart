import 'package:flutter/material.dart';

extension ResponsiveContext on BuildContext {
  double get screenWidth => MediaQuery.sizeOf(this).width;

  double get pagePadding => screenWidth >= 600 ? 24.0 : 16.0;
}

class AdaptiveGrid extends StatelessWidget {
  final List<Widget> children;
  final double minItemWidth;
  final int maxColumns;
  final double spacing;
  final double runSpacing;

  const AdaptiveGrid({
    super.key,
    required this.children,
    this.minItemWidth = 150,
    this.maxColumns = 2,
    this.spacing = 12,
    this.runSpacing = 12,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final calculatedCols = (width / minItemWidth).floor().clamp(1, maxColumns);
        final itemWidth =
            (width - spacing * (calculatedCols - 1)) / calculatedCols;

        return Wrap(
          spacing: spacing,
          runSpacing: runSpacing,
          children: [
            for (final child in children)
              SizedBox(
                width: itemWidth.clamp(80.0, width),
                child: child,
              ),
          ],
        );
      },
    );
  }
}