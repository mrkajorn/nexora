import 'package:flutter/material.dart';

/// Institutional-grade symmetric responsive grid where every cell in a row
/// shares the EXACT same width AND height (`IntrinsicHeight` + `Expanded`),
/// with invisible placeholders on any partial final row so cards never lean
/// left or stretch unevenly.
class KairoSymmetricGrid extends StatelessWidget {
  const KairoSymmetricGrid({
    super.key,
    required this.children,
    this.desktopColumns = 3,
    this.tabletColumns = 2,
    this.mobileColumns = 1,
    this.desktopBreakpoint = 1040,
    this.tabletBreakpoint = 640,
    this.horizontalGap = 16,
    this.verticalGap = 16,
  });

  final List<Widget> children;
  final int desktopColumns;
  final int tabletColumns;
  final int mobileColumns;
  final double desktopBreakpoint;
  final double tabletBreakpoint;
  final double horizontalGap;
  final double verticalGap;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) {
        final maxW = box.maxWidth;
        final cols = maxW >= desktopBreakpoint
            ? desktopColumns
            : maxW >= tabletBreakpoint
                ? tabletColumns
                : mobileColumns;
        final safeCols = cols < 1 ? 1 : cols;

        final rows = <Widget>[];
        for (var i = 0; i < children.length; i += safeCols) {
          final end =
              (i + safeCols < children.length) ? i + safeCols : children.length;
          final rowItems = children.sublist(i, end);

          final rowChildren = <Widget>[];
          for (var c = 0; c < safeCols; c++) {
            if (c > 0) {
              rowChildren.add(SizedBox(width: horizontalGap));
            }
            if (c < rowItems.length) {
              rowChildren.add(Expanded(child: rowItems[c]));
            } else {
              rowChildren.add(const Expanded(child: SizedBox.shrink()));
            }
          }

          if (rows.isNotEmpty) {
            rows.add(SizedBox(height: verticalGap));
          }
          rows.add(
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: rowChildren,
              ),
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: rows,
        );
      },
    );
  }
}
