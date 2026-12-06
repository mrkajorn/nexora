import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/kairo_colors.dart';
import 'tv_chart_config.dart';

class KairoTradingViewChart extends StatelessWidget {
  const KairoTradingViewChart({
    super.key,
    required this.config,
  });

  final KairoTvChartConfig config;

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    return Container(
      decoration: BoxDecoration(
        color: palette.surfaceSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.border),
      ),
      padding: const EdgeInsets.all(10),
      child: CustomPaint(
        painter: _FallbackTvPainter(config: config, palette: palette),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _FallbackTvPainter extends CustomPainter {
  const _FallbackTvPainter({
    required this.config,
    required this.palette,
  });

  final KairoTvChartConfig config;
  final KairoPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final candles = config.candles;
    if (candles.isEmpty) return;

    final chartWidth = size.width * 0.84;
    double minP = candles.first.low;
    double maxP = candles.first.high;
    for (final c in candles) {
      minP = math.min(minP, c.low);
      maxP = math.max(maxP, c.high);
    }
    if (config.showTradePlan) {
      minP = math.min(minP, config.stopLoss);
      maxP = math.max(maxP, config.tp1);
    }
    final pad = (maxP - minP).abs() * 0.08;
    minP -= pad;
    maxP += pad;
    final span = math.max(1e-6, maxP - minP);

    double yOf(double p) => size.height - ((p - minP) / span) * size.height;
    double xOf(int i) =>
        candles.length <= 1 ? chartWidth / 2 : (i / (candles.length - 1)) * chartWidth;

    final step = chartWidth / math.max(1, candles.length);
    for (int i = 0; i < candles.length; i++) {
      final c = candles[i];
      final x = xOf(i);
      final up = c.close >= c.open;
      final col = up ? KairoColors.buyEmerald : KairoColors.sellCoral;
      final paint = Paint()
        ..color = col
        ..strokeWidth = 1.3;
      canvas.drawLine(Offset(x, yOf(c.high)), Offset(x, yOf(c.low)), paint);
      final top = math.min(yOf(c.open), yOf(c.close));
      final bot = math.max(yOf(c.open), yOf(c.close));
      canvas.drawRect(
        Rect.fromLTRB(
          x - math.max(1.5, step * 0.28),
          top,
          x + math.max(1.5, step * 0.28),
          math.max(top + 1.5, bot),
        ),
        paint..style = PaintingStyle.fill,
      );
    }

    if (config.showEma) {
      _drawLine(canvas, config.analysis.ema20, xOf, yOf, const Color(0xFF2563EB));
      _drawLine(canvas, config.analysis.ema50, xOf, yOf, const Color(0xFFD97706));
      _drawLine(canvas, config.analysis.ema200, xOf, yOf, const Color(0xFF7C3AED));
    }

    if (config.showTradePlan) {
      _drawLevel(canvas, chartWidth, yOf(config.tp1), KairoColors.buyEmerald);
      _drawLevel(canvas, chartWidth, yOf(config.entryMid), const Color(0xFF1D4ED8));
      _drawLevel(canvas, chartWidth, yOf(config.stopLoss), KairoColors.sellCoral);
    }
  }

  void _drawLine(
    Canvas canvas,
    List<double?> vals,
    double Function(int) xOf,
    double Function(double) yOf,
    Color color,
  ) {
    final path = Path();
    bool started = false;
    for (int i = 0; i < vals.length; i++) {
      final v = vals[i];
      if (v == null) continue;
      final pt = Offset(xOf(i), yOf(v));
      if (!started) {
        path.moveTo(pt.dx, pt.dy);
        started = true;
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    if (started) {
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
    }
  }

  void _drawLevel(Canvas canvas, double w, double y, Color color) {
    canvas.drawLine(
      Offset(0, y),
      Offset(w, y),
      Paint()
        ..color = color
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(covariant _FallbackTvPainter oldDelegate) => true;
}
