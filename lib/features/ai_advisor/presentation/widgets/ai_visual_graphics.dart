import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/kairo_colors.dart';
import '../../../../core/utils/kairo_formatters.dart';
import '../../domain/entities/ai_market_insight.dart';

/// Compact animated circular AI Score Ring (0..100).
class AiScoreRing extends StatelessWidget {
  const AiScoreRing({
    super.key,
    required this.score,
    this.size = 42,
    this.strokeWidth = 4.0,
  });

  final int score;
  final double size;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    final clamped = score.clamp(0, 100);
    final ringColor = clamped >= 66
        ? KairoColors.buyEmerald
        : clamped >= 48
            ? KairoColors.holdAmber
            : KairoColors.sellCoral;

    return SizedBox(
      width: size,
      height: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: clamped / 100.0),
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (BuildContext context, double progress, _) {
          return CustomPaint(
            painter: _ScoreRingPainter(
              progress: progress,
              color: ringColor,
              trackColor: palette.border,
              strokeWidth: strokeWidth,
            ),
            child: Center(
              child: Text(
                '$clamped',
                style: TextStyle(
                  fontFamily: 'Plus Jakarta Sans',
                  fontSize: size * 0.31,
                  fontWeight: FontWeight.w800,
                  color: palette.inkPrimary,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ScoreRingPainter extends CustomPainter {
  const _ScoreRingPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
    required this.strokeWidth,
  });

  final double progress;
  final Color color;
  final Color trackColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..color = trackColor,
    );

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _ScoreRingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

/// Smooth Dime!-style gradient mini sparkline drawn inside every asset card.
class AiSparklineMini extends StatelessWidget {
  const AiSparklineMini({
    super.key,
    required this.points,
    required this.color,
    this.width = 88,
    this.height = 36,
  });

  final List<double> points;
  final Color color;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: _SparklinePainter(points: points, color: color),
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  const _SparklinePainter({
    required this.points,
    required this.color,
  });

  final List<double> points;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    final minV = points.reduce(math.min);
    final maxV = points.reduce(math.max);
    final span = math.max(maxV - minV, 1e-9);

    final path = Path();
    final coords = <Offset>[];
    for (var i = 0; i < points.length; i++) {
      final x = (i / (points.length - 1)) * (size.width - 6) + 3;
      final normY = (points[i] - minV) / span;
      final y = (size.height - 5) - (normY * (size.height - 10));
      coords.add(Offset(x, y));
    }

    path.moveTo(coords.first.dx, coords.first.dy);
    for (var i = 1; i < coords.length; i++) {
      final prev = coords[i - 1];
      final curr = coords[i];
      final midX = (prev.dx + curr.dx) / 2;
      path.cubicTo(midX, prev.dy, midX, curr.dy, curr.dx, curr.dy);
    }

    final fillPath = Path.from(path)
      ..lineTo(coords.last.dx, size.height)
      ..lineTo(coords.first.dx, size.height)
      ..close();

    canvas.drawPath(
      fillPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            color.withValues(alpha: 0.24),
            color.withValues(alpha: 0.0),
          ],
        ).createShader(Offset.zero & size),
    );

    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round
        ..color = color,
    );

    canvas.drawCircle(coords.last, 3.2, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) =>
      oldDelegate.points != points || oldDelegate.color != color;
}

/// 5-Axis AI Radar Polygon showing multi-dimensional strengths in friendly Thai.
class AiRadarChart5Axis extends StatelessWidget {
  const AiRadarChart5Axis({
    super.key,
    required this.insight,
  });

  final AiMarketInsight insight;

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    final scores = <double>[
      insight.radarValuation / 100.0,
      insight.radarTrend / 100.0,
      insight.radarSafety / 100.0,
      insight.radarYield / 100.0,
      insight.radarTiming / 100.0,
    ];
    final labels = <String>[
      'ความคุ้มค่า (${insight.radarValuation})',
      'แนวโน้มขาขึ้น (${insight.radarTrend})',
      'ความนิ่งปลอดภัย (${insight.radarSafety})',
      'ปันผล/กำไร (${insight.radarYield})',
      'จังหวะเข้าซื้อ (${insight.radarTiming})',
    ];

    return SizedBox(
      height: 230,
      width: double.infinity,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0.2, end: 1.0),
        duration: const Duration(milliseconds: 650),
        curve: Curves.easeOutBack,
        builder: (BuildContext context, double factor, _) {
          return CustomPaint(
            painter: _Radar5Painter(
              values: scores.map((double v) => (v * factor).clamp(0.0, 1.0)).toList(),
              labels: labels,
              gridColor: palette.border,
              fillColor: KairoColors.dimeMint,
              labelColor: palette.inkMuted,
            ),
          );
        },
      ),
    );
  }
}

class _Radar5Painter extends CustomPainter {
  const _Radar5Painter({
    required this.values,
    required this.labels,
    required this.gridColor,
    required this.fillColor,
    required this.labelColor,
  });

  final List<double> values;
  final List<String> labels;
  final Color gridColor;
  final Color fillColor;
  final Color labelColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 + 6);
    final radius = math.min(size.width, size.height) * 0.33;
    const count = 5;

    // Concentric pentagon rings
    for (final level in <double>[0.33, 0.66, 1.0]) {
      final ringPath = Path();
      for (var i = 0; i < count; i++) {
        final angle = (-math.pi / 2) + (i * 2 * math.pi / count);
        final pt = Offset(
          center.dx + math.cos(angle) * radius * level,
          center.dy + math.sin(angle) * radius * level,
        );
        if (i == 0) {
          ringPath.moveTo(pt.dx, pt.dy);
        } else {
          ringPath.lineTo(pt.dx, pt.dy);
        }
      }
      ringPath.close();
      canvas.drawPath(
        ringPath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0
          ..color = gridColor,
      );
    }

    // Spokes + Labels
    for (var i = 0; i < count; i++) {
      final angle = (-math.pi / 2) + (i * 2 * math.pi / count);
      final outer = Offset(
        center.dx + math.cos(angle) * radius,
        center.dy + math.sin(angle) * radius,
      );
      canvas.drawLine(
        center,
        outer,
        Paint()
          ..strokeWidth = 1.0
          ..color = gridColor,
      );

      final labelPos = Offset(
        center.dx + math.cos(angle) * (radius + 24),
        center.dy + math.sin(angle) * (radius + 18),
      );
      final tp = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: TextStyle(
            fontFamily: 'IBM Plex Sans Thai',
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: labelColor,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(labelPos.dx - tp.width / 2, labelPos.dy - tp.height / 2),
      );
    }

    // Data polygon
    final poly = Path();
    final vertices = <Offset>[];
    for (var i = 0; i < count; i++) {
      final angle = (-math.pi / 2) + (i * 2 * math.pi / count);
      final pt = Offset(
        center.dx + math.cos(angle) * radius * values[i],
        center.dy + math.sin(angle) * radius * values[i],
      );
      vertices.add(pt);
      if (i == 0) {
        poly.moveTo(pt.dx, pt.dy);
      } else {
        poly.lineTo(pt.dx, pt.dy);
      }
    }
    poly.close();

    canvas.drawPath(
      poly,
      Paint()
        ..style = PaintingStyle.fill
        ..color = fillColor.withValues(alpha: 0.22),
    );
    canvas.drawPath(
      poly,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = fillColor,
    );
    for (final v in vertices) {
      canvas.drawCircle(v, 3.8, Paint()..color = fillColor);
    }
  }

  @override
  bool shouldRepaint(covariant _Radar5Painter oldDelegate) =>
      oldDelegate.values != values;
}

/// Visual Bull vs Bear Tug-of-War meter.
class BullBearPowerBar extends StatelessWidget {
  const BullBearPowerBar({
    super.key,
    required this.bullPct,
  });

  final int bullPct;

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    final bull = bullPct.clamp(10, 90);
    final bear = 100 - bull;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Flexible(
              child: Text(
                'แรงซื้อสะสม $bull%',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: KairoColors.buyEmerald,
                ),
              ),
            ),
            Flexible(
              child: Text(
                'แรงขายทำกำไร $bear%',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: KairoColors.sellCoral,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: SizedBox(
            height: 10,
            child: Row(
              children: <Widget>[
                Expanded(
                  flex: bull,
                  child: Container(color: KairoColors.buyEmerald),
                ),
                Container(width: 3, color: palette.surface),
                Expanded(
                  flex: bear,
                  child: Container(
                    color: KairoColors.sellCoral.withValues(alpha: 0.78),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Visual AI Trade Geometry Track: SL -> Green Entry Zone -> Current Pin -> TP1 / TP2.
class TradeRangeTrackBar extends StatelessWidget {
  const TradeRangeTrackBar({
    super.key,
    required this.insight,
    required this.plan,
    required this.displayInThb,
    required this.usdThbRate,
  });

  final AiMarketInsight insight;
  final AiHorizonPlan plan;
  final bool displayInThb;
  final double usdThbRate;

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    final minVal = math.min(plan.stopLoss, math.min(insight.price, plan.entryLow)) * 0.992;
    final maxVal = math.max(plan.takeProfit2, math.max(insight.price, plan.entryHigh)) * 1.008;
    final span = math.max(maxVal - minVal, 1e-9);

    double norm(double v) => ((v - minVal) / span).clamp(0.02, 0.98);

    final slPos = norm(plan.stopLoss);
    final eLoPos = norm(plan.entryLow);
    final eHiPos = norm(plan.entryHigh);
    final curPos = norm(insight.price);
    final tp1Pos = norm(plan.takeProfit1);

    String fmt(double v) => KairoFormatters.formatPrice(
          v,
          nativeCurrency: insight.currency,
          displayInThb: displayInThb,
          usdThbRate: usdThbRate,
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SizedBox(
          height: 36,
          width: double.infinity,
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final w = constraints.maxWidth;
              final zoneLeft = math.min(eLoPos, eHiPos) * w;
              final zoneWidth = math.max((eHiPos - eLoPos).abs() * w, 14.0);

              return Stack(
                alignment: Alignment.centerLeft,
                children: <Widget>[
                  Container(
                    height: 8,
                    width: w,
                    decoration: BoxDecoration(
                      color: palette.surfaceSoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  // Green AI Entry Zone Band
                  Positioned(
                    left: zoneLeft,
                    width: zoneWidth,
                    child: Container(
                      height: 12,
                      decoration: BoxDecoration(
                        color: KairoColors.buyEmerald.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: KairoColors.buyEmerald),
                      ),
                    ),
                  ),
                  // SL Dot
                  Positioned(
                    left: (slPos * w - 5).clamp(0, w - 10),
                    child: const _TrackDot(color: KairoColors.sellCoral, size: 10),
                  ),
                  // TP1 Dot
                  Positioned(
                    left: (tp1Pos * w - 5).clamp(0, w - 10),
                    child: const _TrackDot(color: KairoColors.dimeMint, size: 10),
                  ),
                  // Current Price Pin
                  Positioned(
                    left: (curPos * w - 8).clamp(0, w - 16),
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: palette.inkPrimary,
                        shape: BoxShape.circle,
                        border: Border.all(color: palette.surface, width: 2.5),
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.2),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 12,
          runSpacing: 4,
          alignment: WrapAlignment.spaceBetween,
          children: <Widget>[
            Text(
              'ระวังความเสี่ยง ${fmt(plan.stopLoss)}',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: KairoColors.sellCoral,
              ),
            ),
            Text(
              'โซนสะสม ${fmt(plan.entryLow)}–${fmt(plan.entryHigh)}',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: KairoColors.buyEmerald,
              ),
            ),
            Text(
              'เป้ากำไร ${fmt(plan.takeProfit1)}',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: KairoColors.dimeMintDeep,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _TrackDot extends StatelessWidget {
  const _TrackDot({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
      ),
    );
  }
}

/// Editorial 52-Week Price Range Thermometer showing beginners where today's
/// price sits between the 1-year low and 1-year high at a single glance.
class YearlyRangeBar extends StatelessWidget {
  const YearlyRangeBar({
    super.key,
    required this.position,
    required this.lowLabel,
    required this.highLabel,
    required this.accentColor,
  });

  final double position; // 0.0..1.0
  final String lowLabel;
  final String highLabel;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    final clamped = position.clamp(0.04, 0.96);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Flexible(
              child: Text(
                'ต่ำสุด 1 ปี $lowLabel',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'JetBrains Mono',
                  fontSize: 10,
                  color: palette.inkSubtle,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                'สูงสุด 1 ปี $highLabel',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
                style: TextStyle(
                  fontFamily: 'JetBrains Mono',
                  fontSize: 10,
                  color: palette.inkSubtle,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        SizedBox(
          height: 12,
          width: double.infinity,
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints box) {
              final w = box.maxWidth;
              return Stack(
                alignment: Alignment.centerLeft,
                children: <Widget>[
                  Container(
                    height: 4,
                    width: w,
                    decoration: BoxDecoration(
                      color: palette.surfaceSoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  Container(
                    height: 4,
                    width: w * clamped,
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  Positioned(
                    left: (w * clamped - 5).clamp(0, w - 10),
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: accentColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: palette.surface, width: 1.8),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
