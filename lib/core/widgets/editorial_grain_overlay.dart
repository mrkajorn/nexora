import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Subtle tactile film-grain / fine archival paper texture overlay.
///
/// Breaks digital sterility without hurting readability or blocking pointer events.
class EditorialGrainOverlay extends StatelessWidget {
  const EditorialGrainOverlay({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Stack(
      children: <Widget>[
        child,
        Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _PaperGrainPainter(isDark: isDark),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PaperGrainPainter extends CustomPainter {
  const _PaperGrainPainter({required this.isDark});

  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final rng = math.Random(20261207);
    final speckColor = isDark
        ? Colors.white.withValues(alpha: 0.022)
        : const Color(0xFF3E382E).withValues(alpha: 0.024);
    final paint = Paint()..color = speckColor;

    // Deterministic organic paper speckles across a tiled 240x240 pattern
    const tile = 240.0;
    final dots = <Offset>[];
    for (var i = 0; i < 95; i++) {
      dots.add(Offset(rng.nextDouble() * tile, rng.nextDouble() * tile));
    }

    for (double y = 0; y < size.height; y += tile) {
      for (double x = 0; x < size.width; x += tile) {
        for (final d in dots) {
          final px = x + d.dx;
          final py = y + d.dy;
          if (px < size.width && py < size.height) {
            canvas.drawRect(Rect.fromLTWH(px, py, 1.2, 1.2), paint);
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PaperGrainPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}
