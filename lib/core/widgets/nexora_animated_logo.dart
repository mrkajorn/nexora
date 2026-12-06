import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/kairo_colors.dart';

/// Next-Gen Motion Graphics Logo for NEXORA.
/// Features a 3D obsidian-emerald prism emblem, geometric kinetic "N" monogram
/// with a travelling neon light sweep, and optional orbital pulse rings.
class NexoraAnimatedLogo extends StatefulWidget {
  const NexoraAnimatedLogo({
    super.key,
    this.size = 44,
    this.showOrbit = false,
  });

  final double size;
  final bool showOrbit;

  @override
  State<NexoraAnimatedLogo> createState() => _NexoraAnimatedLogoState();
}

class _NexoraAnimatedLogoState extends State<NexoraAnimatedLogo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final totalSize = widget.showOrbit ? widget.size * 1.48 : widget.size;
    return SizedBox(
      width: totalSize,
      height: totalSize,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (BuildContext context, Widget? child) {
          return CustomPaint(
            painter: _NexoraLogoPainter(
              t: _ctrl.value,
              badgeSize: widget.size,
              showOrbit: widget.showOrbit,
            ),
          );
        },
      ),
    );
  }
}

class _NexoraLogoPainter extends CustomPainter {
  const _NexoraLogoPainter({
    required this.t,
    required this.badgeSize,
    required this.showOrbit,
  });

  final double t;
  final double badgeSize;
  final bool showOrbit;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final half = badgeSize / 2;
    final rect = Rect.fromCenter(
      center: center,
      width: badgeSize,
      height: badgeSize,
    );
    final rrect = RRect.fromRectAndRadius(
      rect,
      Radius.circular(badgeSize * 0.28),
    );

    // 1. Optional Orbital Motion Rings & Pulse Wave (Hero / Intro mode)
    if (showOrbit) {
      final pulse = (t * 2) % 1.0;
      final pulseRadius = half * (1.06 + pulse * 0.42);
      canvas.drawCircle(
        center,
        pulseRadius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = KairoColors.dimeMint.withValues(alpha: (1.0 - pulse) * 0.45),
      );

      // Rotating kinetic orbital arc
      final orbitRadius = half * 1.24;
      final orbitRect = Rect.fromCircle(center: center, radius: orbitRadius);
      canvas.drawArc(
        orbitRect,
        t * 2 * math.pi,
        math.pi * 0.65,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..strokeCap = StrokeCap.round
          ..shader = SweepGradient(
            startAngle: 0,
            endAngle: 2 * math.pi,
            colors: <Color>[
              KairoColors.dimeMint.withValues(alpha: 0.0),
              KairoColors.dimeMintBright,
              KairoColors.dimeMint.withValues(alpha: 0.0),
            ],
            transform: GradientRotation(t * 2 * math.pi),
          ).createShader(orbitRect),
      );

      // Orbiting bright node dot
      final angle = t * 2 * math.pi + math.pi * 0.65;
      final dotPos = Offset(
        center.dx + math.cos(angle) * orbitRadius,
        center.dy + math.sin(angle) * orbitRadius,
      );
      canvas.drawCircle(
        dotPos,
        badgeSize * 0.038,
        Paint()..color = KairoColors.dimeMintBright,
      );
    }

    // 2. Ambient 3D Emerald Glow Shadow behind badge
    canvas.drawRRect(
      rrect.shift(Offset(0, badgeSize * 0.06)),
      Paint()
        ..color = KairoColors.dimeMint.withValues(alpha: 0.34)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, badgeSize * 0.18),
    );

    // 3. Obsidian-Emerald 3D Gradient Prism Base
    final basePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[
          Color(0xFF062E22),
          Color(0xFF0A1411),
          Color(0xFF05241B),
        ],
      ).createShader(rect);
    canvas.drawRRect(rrect, basePaint);

    // Subtle glossy rim highlight
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.0, badgeSize * 0.028)
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            KairoColors.dimeMintBright.withValues(alpha: 0.85),
            KairoColors.dimeMint.withValues(alpha: 0.25),
            KairoColors.dimeMintBright.withValues(alpha: 0.65),
          ],
        ).createShader(rect),
    );

    // 4. Geometric Kinetic "N" Monogram
    final pad = badgeSize * 0.27;
    final left = rect.left + pad;
    final right = rect.right - pad;
    final top = rect.top + pad;
    final bottom = rect.bottom - pad;
    final strokeW = math.max(2.2, badgeSize * 0.105);

    final nPath = Path()
      ..moveTo(left, bottom)
      ..lineTo(left, top)
      ..lineTo(right, bottom)
      ..lineTo(right, top);

    // Base crisp white-mint geometric N
    canvas.drawPath(
      nPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            Colors.white,
            Color(0xFFA7F3D0),
            KairoColors.dimeMintBright,
          ],
        ).createShader(rect),
    );

    // 5. Travelling Neon Light Beam along the "N" path
    final metrics = nPath.computeMetrics().toList();
    if (metrics.isNotEmpty) {
      final m = metrics.first;
      final totalLen = m.length;
      final beamLen = totalLen * 0.26;
      final start = (t * (totalLen + beamLen)) - beamLen;
      final segStart = start.clamp(0.0, totalLen);
      final segEnd = (start + beamLen).clamp(0.0, totalLen);
      if (segEnd > segStart + 0.5) {
        final beam = m.extractPath(segStart, segEnd);
        canvas.drawPath(
          beam,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeW * 1.45
            ..strokeCap = StrokeCap.round
            ..color = KairoColors.dimeMintBright.withValues(alpha: 0.55)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, strokeW * 0.8),
        );
        canvas.drawPath(
          beam,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeW * 0.65
            ..strokeCap = StrokeCap.round
            ..color = Colors.white,
        );
      }
    }

    // 6. Top-right AI Sparkle Node
    final sparkAlpha = 0.55 + 0.45 * math.sin(t * 2 * math.pi);
    canvas.drawCircle(
      Offset(right, top),
      strokeW * 0.55,
      Paint()..color = KairoColors.dimeMintBright.withValues(alpha: sparkAlpha),
    );
  }

  @override
  bool shouldRepaint(covariant _NexoraLogoPainter oldDelegate) =>
      oldDelegate.t != t ||
      oldDelegate.badgeSize != badgeSize ||
      oldDelegate.showOrbit != showOrbit;
}
