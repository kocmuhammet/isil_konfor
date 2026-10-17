import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Ekran genişliğine göre sütun sayısını kendisi seçen, satırlardaki kartları
/// aynı yüksekliğe getiren ızgara. Dar telefonlarda 2, tablette 4 sütun olur.
/// Kartlar hiçbir ekranda taşmaz.
class AdaptiveGrid extends StatelessWidget {
  final List<Widget> children;
  final double spacing;
  final double minItemWidth;
  final int maxColumns;

  const AdaptiveGrid({
    super.key,
    required this.children,
    this.spacing = 12,
    this.minItemWidth = 140,
    this.maxColumns = 4,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        var cols = math.max(
          1,
          math.min(maxColumns, (constraints.maxWidth / minItemWidth).floor()),
        );
        // 4 kart 3 sütuna bölünürse son satır yetim kalır; 2 sütuna indir.
        while (cols > 1 && children.length > cols && children.length % cols != 0) {
          cols--;
        }

        final rows = <Widget>[];
        for (var i = 0; i < children.length; i += cols) {
          final slice = children.sublist(i, math.min(i + cols, children.length));
          rows.add(
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var j = 0; j < cols; j++) ...[
                    if (j > 0) SizedBox(width: spacing),
                    Expanded(child: j < slice.length ? slice[j] : const SizedBox.shrink()),
                  ],
                ],
              ),
            ),
          );
          if (i + cols < children.length) rows.add(SizedBox(height: spacing));
        }
        return Column(children: rows);
      },
    );
  }
}

extension ResponsiveContext on BuildContext {
  double get screenWidth => MediaQuery.sizeOf(this).width;

  /// 360 dp altı dar telefonlar için daha küçük kenar boşluğu.
  double get pagePadding => screenWidth < 360 ? 14 : 20;
}