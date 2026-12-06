import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/kairo_colors.dart';
import '../../../../core/utils/kairo_formatters.dart';
import '../../domain/entities/ai_market_insight.dart';
import '../../domain/entities/chart_ai_analysis.dart';
import '../../domain/entities/ohlcv_candle.dart';

/// Detected candlestick wick rejection near a key technical level.
class WickRejectionSignal {
  const WickRejectionSignal({
    required this.index,
    required this.isBullish,
    required this.price,
    required this.strength,
  });

  final int index;
  final bool isBullish;
  final double price;
  final double strength;
}

/// Fibonacci retracement levels derived from the visible swing range.
class FibLevels {
  const FibLevels({
    required this.swingHigh,
    required this.swingLow,
    required this.isUptrend,
    required this.fib382,
    required this.fib500,
    required this.fib618,
    required this.fib786,
  });

  final double swingHigh;
  final double swingLow;
  final bool isUptrend;
  final double fib382;
  final double fib500;
  final double fib618;
  final double fib786;

  static FibLevels compute(List<OhlcvCandle> candles, bool isUptrend) {
    if (candles.isEmpty) {
      return const FibLevels(
        swingHigh: 100,
        swingLow: 90,
        isUptrend: true,
        fib382: 96.18,
        fib500: 95.0,
        fib618: 93.82,
        fib786: 92.14,
      );
    }
    double hi = candles.first.high;
    double lo = candles.first.low;
    for (final c in candles) {
      if (c.high > hi) hi = c.high;
      if (c.low < lo) lo = c.low;
    }
    final range = math.max(1e-6, hi - lo);
    if (isUptrend) {
      return FibLevels(
        swingHigh: hi,
        swingLow: lo,
        isUptrend: true,
        fib382: hi - range * 0.382,
        fib500: hi - range * 0.500,
        fib618: hi - range * 0.618,
        fib786: hi - range * 0.786,
      );
    } else {
      return FibLevels(
        swingHigh: hi,
        swingLow: lo,
        isUptrend: false,
        fib382: lo + range * 0.382,
        fib500: lo + range * 0.500,
        fib618: lo + range * 0.618,
        fib786: lo + range * 0.786,
      );
    }
  }
}

/// Editorial Hero Price Header:
/// - Striking `Newsreader` Serif current price
/// - Clean `JetBrains Mono` technical strip (Forex: Spread/Pips/Volume vs Equities: Volume/P/E/Div)
class EditorialTradingPriceHeader extends StatelessWidget {
  const EditorialTradingPriceHeader({
    super.key,
    required this.insight,
    required this.livePrice,
    required this.activePlan,
    required this.latestVolume,
    required this.formatPrice,
    required this.isForex,
  });

  final AiMarketInsight insight;
  final double livePrice;
  final AiHorizonPlan activePlan;
  final double latestVolume;
  final String Function(double) formatPrice;
  final bool isForex;

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    final up = insight.changePct >= 0;
    final chgColor = up ? KairoColors.buyEmerald : KairoColors.sellCoral;

    // Derive clean Forex Spread / Pips or Equity technical metrics
    final spreadPips = insight.symbol.contains('XAU')
        ? 2.4
        : insight.symbol.contains('JPY')
            ? 1.1
            : 0.8;
    final tp1Pips = ((activePlan.takeProfit1 - livePrice).abs() *
            (insight.symbol.contains('JPY')
                ? 100
                : insight.symbol.contains('XAU')
                    ? 10
                    : 10000))
        .round();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            palette.surface,
            palette.surfaceSoft.withValues(alpha: 0.75),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.border),
      ),
      child: Wrap(
        spacing: 20,
        runSpacing: 12,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                isForex ? 'SPOT PRICE · FOREX DESK' : 'LAST PRICE · EQUITY DESK',
                style: TextStyle(
                  fontFamily: 'JetBrains Mono',
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                  color: palette.inkSubtle,
                ),
              ),
              const SizedBox(height: 2),
              Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: <Widget>[
                  Text(
                    formatPrice(livePrice),
                    style: TextStyle(
                      fontFamily: 'Newsreader',
                      fontSize: 34,
                      fontWeight: FontWeight.w600,
                      height: 1.05,
                      letterSpacing: -0.6,
                      color: palette.inkPrimary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: chgColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      KairoFormatters.formatSignedPct(insight.changePct),
                      style: TextStyle(
                        fontFamily: 'JetBrains Mono',
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: chgColor,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          Wrap(
            spacing: 14,
            runSpacing: 8,
            children: isForex
                ? <Widget>[
                    _MonoStatCell(
                      label: 'SPREAD',
                      value: '${spreadPips.toStringAsFixed(1)} pips',
                    ),
                    _MonoStatCell(
                      label: 'DIST TO TP1',
                      value: '${KairoFormatters.commaInt(tp1Pips)} pips',
                    ),
                    _MonoStatCell(
                      label: 'ENTRY ZONE',
                      value:
                          '${formatPrice(activePlan.entryLow)}–${formatPrice(activePlan.entryHigh)}',
                    ),
                    _MonoStatCell(
                      label: 'SL / TP1',
                      value:
                          '${formatPrice(activePlan.stopLoss)} / ${formatPrice(activePlan.takeProfit1)}',
                    ),
                  ]
                : <Widget>[
                    _MonoStatCell(
                      label: 'VOLUME',
                      value: _formatCompactVol(latestVolume),
                    ),
                    _MonoStatCell(
                      label: 'ENTRY ZONE',
                      value:
                          '${formatPrice(activePlan.entryLow)}–${formatPrice(activePlan.entryHigh)}',
                    ),
                    _MonoStatCell(
                      label: 'STOP LOSS',
                      value: formatPrice(activePlan.stopLoss),
                      accent: KairoColors.sellCoral,
                    ),
                    _MonoStatCell(
                      label: 'TARGET TP1',
                      value: formatPrice(activePlan.takeProfit1),
                      accent: KairoColors.buyEmerald,
                    ),
                  ],
          ),
        ],
      ),
    );
  }

  static String _formatCompactVol(double v) {
    if (v >= 1e9) return '${(v / 1e9).toStringAsFixed(2)}B';
    if (v >= 1e6) return '${(v / 1e6).toStringAsFixed(2)}M';
    if (v >= 1e3) return '${(v / 1e3).toStringAsFixed(1)}K';
    return KairoFormatters.commaInt(v.round());
  }
}

class _MonoStatCell extends StatelessWidget {
  const _MonoStatCell({
    required this.label,
    required this.value,
    this.accent,
  });

  final String label;
  final String value;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            label,
            style: TextStyle(
              fontFamily: 'JetBrains Mono',
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: palette.inkSubtle,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontFamily: 'JetBrains Mono',
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: accent ?? palette.inkPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Bespoke CustomPaint Editorial Candlestick Chart:
/// - Muted Sage (#2B5B44) & Terracotta (#B5493A) candlesticks
/// - Ultra-subtle dotted axes (no heavy grid lines)
/// - Translucent glassmorphic Fibonacci Retracement bands (38.2%–50%, 50%–61.8% Golden Pocket)
/// - Automatic Candlestick Wick Rejection radial halos
/// - EMA 20 / 50 / 200 + AI Trendline + Safe Entry / SL / TP1
class EditorialFibonacciWickChart extends StatefulWidget {
  const EditorialFibonacciWickChart({
    super.key,
    required this.candles,
    required this.analysis,
    required this.plan,
    required this.formatPrice,
    required this.showEma,
    required this.showFibonacci,
    required this.showWickRejections,
    required this.showTradePlan,
  });

  final List<OhlcvCandle> candles;
  final ChartAiAnalysis analysis;
  final AiHorizonPlan plan;
  final String Function(double) formatPrice;
  final bool showEma;
  final bool showFibonacci;
  final bool showWickRejections;
  final bool showTradePlan;

  @override
  State<EditorialFibonacciWickChart> createState() =>
      _EditorialFibonacciWickChartState();
}

class _EditorialFibonacciWickChartState
    extends State<EditorialFibonacciWickChart> {
  int? _scrubIndex;

  static List<WickRejectionSignal> detectWickRejections(
    List<OhlcvCandle> candles,
  ) {
    final signals = <WickRejectionSignal>[];
    for (int i = 2; i < candles.length; i++) {
      final c = candles[i];
      final body = math.max((c.close - c.open).abs(), c.close * 0.0005);
      final upperWick = c.high - math.max(c.open, c.close);
      final lowerWick = math.min(c.open, c.close) - c.low;
      if (lowerWick >= body * 1.9 && lowerWick > upperWick * 1.6) {
        signals.add(
          WickRejectionSignal(
            index: i,
            isBullish: true,
            price: c.low,
            strength: lowerWick / body,
          ),
        );
      } else if (upperWick >= body * 1.9 && upperWick > lowerWick * 1.6) {
        signals.add(
          WickRejectionSignal(
            index: i,
            isBullish: false,
            price: c.high,
            strength: upperWick / body,
          ),
        );
      }
    }
    if (signals.length > 6) {
      return signals.sublist(signals.length - 6);
    }
    return signals;
  }

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    final fib = FibLevels.compute(widget.candles, widget.analysis.isUptrend);
    final wicks = detectWickRejections(widget.candles);

    final active = _scrubIndex != null &&
            _scrubIndex! >= 0 &&
            _scrubIndex! < widget.candles.length
        ? widget.candles[_scrubIndex!]
        : widget.candles.last;
    final dt = DateTime.fromMillisecondsSinceEpoch(active.timestampMs);
    final dateLabel =
        '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

    return Container(
      decoration: BoxDecoration(
        color: palette.isDark ? const Color(0xFF161A18) : const Color(0xFFFBF8F3),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.border),
      ),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // Minimalist OHLC + Fib Golden Pocket micro-legend
          Wrap(
            spacing: 12,
            runSpacing: 4,
            alignment: WrapAlignment.spaceBetween,
            children: <Widget>[
              Text(
                'O ${widget.formatPrice(active.open)}  H ${widget.formatPrice(active.high)}  L ${widget.formatPrice(active.low)}  C ${widget.formatPrice(active.close)}  ($dateLabel)',
                style: TextStyle(
                  fontFamily: 'JetBrains Mono',
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: palette.inkPrimary,
                ),
              ),
              Text(
                'Golden Pocket 0.5–0.618: ${widget.formatPrice(fib.fib618)}–${widget.formatPrice(fib.fib500)} · Wick Rejections: ${wicks.length}',
                style: const TextStyle(
                  fontFamily: 'JetBrains Mono',
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: KairoColors.holdAmber,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints box) {
                void updateScrub(Offset pos) {
                  final chartW = box.maxWidth * 0.84;
                  final ratio = (pos.dx / chartW).clamp(0.0, 1.0);
                  final idx = (ratio * (widget.candles.length - 1)).round();
                  if (_scrubIndex != idx) setState(() => _scrubIndex = idx);
                }

                return MouseRegion(
                  onHover: (PointerEvent e) => updateScrub(e.localPosition),
                  onExit: (_) => setState(() => _scrubIndex = null),
                  child: GestureDetector(
                    onHorizontalDragUpdate: (DragUpdateDetails d) =>
                        updateScrub(d.localPosition),
                    onTapDown: (TapDownDetails d) =>
                        updateScrub(d.localPosition),
                    onHorizontalDragEnd: (_) =>
                        setState(() => _scrubIndex = null),
                    child: CustomPaint(
                      size: Size(box.maxWidth, box.maxHeight),
                      painter: _EditorialFibWickPainter(
                        candles: widget.candles,
                        analysis: widget.analysis,
                        fib: fib,
                        wicks: wicks,
                        plan: widget.plan,
                        scrubIndex: _scrubIndex,
                        palette: palette,
                        formatPrice: widget.formatPrice,
                        showEma: widget.showEma,
                        showFibonacci: widget.showFibonacci,
                        showWickRejections: widget.showWickRejections,
                        showTradePlan: widget.showTradePlan,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _EditorialFibWickPainter extends CustomPainter {
  const _EditorialFibWickPainter({
    required this.candles,
    required this.analysis,
    required this.fib,
    required this.wicks,
    required this.plan,
    required this.scrubIndex,
    required this.palette,
    required this.formatPrice,
    required this.showEma,
    required this.showFibonacci,
    required this.showWickRejections,
    required this.showTradePlan,
  });

  final List<OhlcvCandle> candles;
  final ChartAiAnalysis analysis;
  final FibLevels fib;
  final List<WickRejectionSignal> wicks;
  final AiHorizonPlan plan;
  final int? scrubIndex;
  final KairoPalette palette;
  final String Function(double) formatPrice;
  final bool showEma;
  final bool showFibonacci;
  final bool showWickRejections;
  final bool showTradePlan;

  @override
  void paint(Canvas canvas, Size size) {
    if (candles.isEmpty) return;

    final chartW = size.width * 0.84;
    final chartH = size.height - 16;

    double minP = candles.first.low;
    double maxP = candles.first.high;
    for (final c in candles) {
      minP = math.min(minP, c.low);
      maxP = math.max(maxP, c.high);
    }
    if (showTradePlan) {
      minP = math.min(minP, math.min(plan.stopLoss, plan.entryLow));
      maxP = math.max(maxP, math.max(plan.takeProfit1, plan.entryHigh));
    }
    final pad = (maxP - minP).abs() * 0.08;
    minP -= pad;
    maxP += pad;
    final span = math.max(1e-6, maxP - minP);

    double yOf(double p) =>
        (chartH - ((p - minP) / span) * chartH).clamp(6.0, chartH);
    double xOf(int i) => candles.length <= 1
        ? chartW / 2
        : 8 + (i / (candles.length - 1)) * (chartW - 16);

    // 1. Ultra-subtle dotted horizontal & vertical axes
    final dottedPaint = Paint()
      ..color = palette.inkSubtle.withValues(alpha: 0.22)
      ..strokeWidth = 0.9;
    final planYs = showTradePlan
        ? <double>[
            yOf((plan.entryLow + plan.entryHigh) / 2),
            yOf(plan.takeProfit1),
            yOf(plan.stopLoss),
          ]
        : const <double>[];
    for (int g = 0; g <= 4; g++) {
      final p = minP + (span * g / 4);
      final y = yOf(p);
      _drawDottedLine(canvas, Offset(0, y), Offset(chartW, y), dottedPaint, 3, 5);
      if (planYs.any((double py) => (py - y).abs() < 16)) continue;
      _drawRightAxisText(
        canvas,
        formatPrice(p),
        Offset(chartW + 8, y - 6),
        palette.inkSubtle,
      );
    }

    // 2. Translucent Glassmorphic Fibonacci Retracement Bands (0.382-0.500 & 0.500-0.618 Golden Pocket)
    if (showFibonacci) {
      final y382 = yOf(fib.fib382);
      final y500 = yOf(fib.fib500);
      final y618 = yOf(fib.fib618);

      // Soft warm band 0.382 - 0.500
      final r1 = Rect.fromLTRB(
        0,
        math.min(y382, y500),
        chartW,
        math.max(y382, y500),
      );
      canvas.drawRect(
        r1,
        Paint()..color = const Color(0xFF3D5A80).withValues(alpha: 0.07),
      );

      // Golden Pocket band 0.500 - 0.618
      final r2 = Rect.fromLTRB(
        0,
        math.min(y500, y618),
        chartW,
        math.max(y500, y618),
      );
      canvas.drawRect(
        r2,
        Paint()..color = KairoColors.holdAmber.withValues(alpha: 0.12),
      );
      _drawRightAxisText(
        canvas,
        'Fib 0.618',
        Offset(6, y618 - 13),
        KairoColors.holdAmber.withValues(alpha: 0.85),
      );
    }

    // 3. Safe Entry Zone translucent sage band + delicate SL/TP markers
    if (showTradePlan) {
      final yEntryTop = yOf(plan.entryHigh);
      final yEntryBot = yOf(plan.entryLow);
      final entryRect = Rect.fromLTRB(
        0,
        math.min(yEntryTop, yEntryBot),
        chartW,
        math.max(yEntryTop, yEntryBot),
      );
      canvas.drawRect(
        entryRect,
        Paint()..color = KairoColors.buyEmerald.withValues(alpha: 0.11),
      );
      _drawPlanTag(
        canvas,
        chartW,
        yOf((plan.entryLow + plan.entryHigh) / 2),
        'Entry ${formatPrice((plan.entryLow + plan.entryHigh) / 2)}',
        const Color(0xFF1D4ED8),
      );
      _drawPlanTag(
        canvas,
        chartW,
        yOf(plan.takeProfit1),
        'TP1 ${formatPrice(plan.takeProfit1)}',
        KairoColors.buyEmerald,
      );
      _drawPlanTag(
        canvas,
        chartW,
        yOf(plan.stopLoss),
        'SL ${formatPrice(plan.stopLoss)}',
        KairoColors.sellCoral,
      );
    }

    // 4. Candlestick Wick Rejection Radial Glows (drawn behind candles)
    if (showWickRejections) {
      for (final w in wicks) {
        final cx = xOf(w.index);
        final cy = yOf(w.price);
        final col = w.isBullish ? KairoColors.buyEmerald : KairoColors.sellCoral;
        final halo = Paint()
          ..shader = RadialGradient(
            colors: <Color>[
              col.withValues(alpha: 0.34),
              col.withValues(alpha: 0.0),
            ],
          ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: 18));
        canvas.drawCircle(Offset(cx, cy), 18, halo);
        canvas.drawCircle(
          Offset(cx, cy),
          3.2,
          Paint()..color = col.withValues(alpha: 0.9),
        );
      }
    }

    // 5. Minimalist Muted Sage / Terracotta Candlesticks
    final step = (chartW - 16) / math.max(1, candles.length);
    final bodyHalfW = math.max(1.6, math.min(5.5, step * 0.32));
    for (int i = 0; i < candles.length; i++) {
      final c = candles[i];
      final x = xOf(i);
      final up = c.close >= c.open;
      final col = up ? KairoColors.buyEmerald : KairoColors.sellCoral;

      // Wick
      canvas.drawLine(
        Offset(x, yOf(c.high)),
        Offset(x, yOf(c.low)),
        Paint()
          ..color = col.withValues(alpha: 0.85)
          ..strokeWidth = 1.2,
      );

      // Body
      final top = math.min(yOf(c.open), yOf(c.close));
      final bot = math.max(yOf(c.open), yOf(c.close));
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(
            x - bodyHalfW,
            top,
            x + bodyHalfW,
            math.max(top + 1.6, bot),
          ),
          const Radius.circular(1.5),
        ),
        Paint()..color = col,
      );
    }

    // 6. EMA 20 / 50 / 200
    if (showEma) {
      _drawEma(canvas, analysis.ema20, xOf, yOf, const Color(0xFF2563EB));
      _drawEma(canvas, analysis.ema50, xOf, yOf, const Color(0xFFD97706));
      _drawEma(canvas, analysis.ema200, xOf, yOf, const Color(0xFF7C3AED));
    }

    // 7. Scrubbing Crosshair
    if (scrubIndex != null && scrubIndex! >= 0 && scrubIndex! < candles.length) {
      final sx = xOf(scrubIndex!);
      final sy = yOf(candles[scrubIndex!].close);
      final crossPaint = Paint()
        ..color = palette.inkPrimary.withValues(alpha: 0.45)
        ..strokeWidth = 0.9;
      _drawDottedLine(canvas, Offset(sx, 0), Offset(sx, chartH), crossPaint, 3, 3);
      _drawDottedLine(canvas, Offset(0, sy), Offset(chartW, sy), crossPaint, 3, 3);
    }
  }

  void _drawEma(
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
          ..color = color.withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
    }
  }

  void _drawPlanTag(
    Canvas canvas,
    double chartW,
    double y,
    String label,
    Color color,
  ) {
    _drawDottedLine(
      canvas,
      Offset(0, y),
      Offset(chartW, y),
      Paint()
        ..color = color.withValues(alpha: 0.65)
        ..strokeWidth = 1.1,
      4,
      4,
    );
    final tp = TextPainter(
      text: TextSpan(
        text: label,
        style: const TextStyle(
          fontFamily: 'JetBrains Mono',
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final pill = RRect.fromRectAndRadius(
      Rect.fromLTWH(chartW + 4, y - 9, tp.width + 10, 18),
      const Radius.circular(5),
    );
    canvas.drawRRect(pill, Paint()..color = color);
    tp.paint(canvas, Offset(chartW + 9, y - 6));
  }

  void _drawRightAxisText(
    Canvas canvas,
    String text,
    Offset offset,
    Color color,
  ) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'JetBrains Mono',
          fontSize: 9.5,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, offset);
  }

  void _drawDottedLine(
    Canvas canvas,
    Offset a,
    Offset b,
    Paint paint,
    double dash,
    double gap,
  ) {
    final total = (b - a).distance;
    if (total <= 0) return;
    final dir = (b - a) / total;
    double d = 0;
    while (d < total) {
      final p1 = a + dir * d;
      final p2 = a + dir * math.min(total, d + dash);
      canvas.drawLine(p1, p2, paint);
      d += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _EditorialFibWickPainter oldDelegate) => true;
}

/// Tactile Editorial Actionable Trade Panel:
/// - AI Conviction Score & Safe Entry Zone Gauge
/// - Organic micro-gradient Buy / Sell / Hold execution planning buttons
/// - Cleanly separates Forex nuances (Spread/Leverage/Lot) from Equity nuances (Accumulate/Target/Hold)
class EditorialActionableTradePanel extends StatelessWidget {
  const EditorialActionableTradePanel({
    super.key,
    required this.insight,
    required this.livePrice,
    required this.activePlan,
    required this.formatPrice,
    required this.isForex,
  });

  final AiMarketInsight insight;
  final double livePrice;
  final AiHorizonPlan activePlan;
  final String Function(double) formatPrice;
  final bool isForex;

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    final score = insight.aiScore.clamp(0, 100);
    final inEntry = livePrice >= activePlan.entryLow * 0.996 &&
        livePrice <= activePlan.entryHigh * 1.004;
    final gaugeColor = score >= 70
        ? KairoColors.buyEmerald
        : score >= 50
            ? KairoColors.holdAmber
            : KairoColors.sellCoral;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            palette.surface,
            palette.surfaceSoft,
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.border),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: palette.isDark ? 0.25 : 0.04),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints box) {
          final wide = box.maxWidth >= 680;
          final gaugeBlock = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Text(
                    'AI CONVICTION SCORE',
                    style: TextStyle(
                      fontFamily: 'JetBrains Mono',
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: palette.inkSubtle,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '$score / 100',
                    style: TextStyle(
                      fontFamily: 'JetBrains Mono',
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: gaugeColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: SizedBox(
                  height: 8,
                  child: Stack(
                    children: <Widget>[
                      Container(color: palette.border),
                      FractionallySizedBox(
                        widthFactor: score / 100.0,
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: <Color>[
                                gaugeColor.withValues(alpha: 0.72),
                                gaugeColor,
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                inEntry
                    ? '🟢 Safe Entry Zone: ราคาอยู่ในกรอบปลอดภัย (${formatPrice(activePlan.entryLow)}–${formatPrice(activePlan.entryHigh)})'
                    : '⏳ Safe Entry Zone: รอราคาเข้ากรอบ ${formatPrice(activePlan.entryLow)}–${formatPrice(activePlan.entryHigh)}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: inEntry ? KairoColors.buyEmerald : palette.inkMuted,
                ),
              ),
            ],
          );

          final dir = insight.signalDirection;
          final zoneName = isForex
              ? (dir == 'LONG'
                  ? 'buyZone'
                  : dir == 'SHORT'
                      ? 'cautionSell'
                      : 'holdWait')
              : switch (insight.zone) {
                  MarketActionZone.buyZone => 'buyZone',
                  MarketActionZone.holdZone => 'holdWait',
                  MarketActionZone.sellZone => 'cautionSell',
                };
          final actionButtons = Wrap(
            spacing: 10,
            runSpacing: 10,
            children: isForex
                ? <Widget>[
                    _TactileActionButton(
                      label: 'แผน Buy (Long)',
                      sublabel: 'TP1 ${formatPrice(activePlan.takeProfit1)}',
                      baseColor: KairoColors.buyEmerald,
                      highlighted: zoneName == 'buyZone',
                    ),
                    _TactileActionButton(
                      label: 'รอจังหวะ (Hold)',
                      sublabel: 'ดูแนวรับ/ต้าน',
                      baseColor: KairoColors.holdAmber,
                      highlighted: zoneName == 'holdWait',
                    ),
                    _TactileActionButton(
                      label: 'แผน Sell (Short)',
                      sublabel: 'SL ${formatPrice(activePlan.stopLoss)}',
                      baseColor: KairoColors.sellCoral,
                      highlighted: zoneName == 'cautionSell',
                    ),
                  ]
                : <Widget>[
                    _TactileActionButton(
                      label: 'ทยอยสะสม (Buy)',
                      sublabel: 'เป้า ${formatPrice(activePlan.takeProfit1)}',
                      baseColor: KairoColors.buyEmerald,
                      highlighted: zoneName == 'buyZone',
                    ),
                    _TactileActionButton(
                      label: 'ถือรอ (Hold)',
                      sublabel: 'รันเทรนด์ต่อ',
                      baseColor: KairoColors.holdAmber,
                      highlighted: zoneName == 'holdWait',
                    ),
                    _TactileActionButton(
                      label: 'ลดพอร์ต (Trim)',
                      sublabel: 'ระวัง ${formatPrice(activePlan.stopLoss)}',
                      baseColor: KairoColors.sellCoral,
                      highlighted: zoneName == 'cautionSell',
                    ),
                  ],
          );

          if (wide) {
            return Row(
              children: <Widget>[
                Expanded(flex: 5, child: gaugeBlock),
                const SizedBox(width: 20),
                Expanded(
                  flex: 6,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: actionButtons,
                  ),
                ),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              gaugeBlock,
              const SizedBox(height: 14),
              actionButtons,
            ],
          );
        },
      ),
    );
  }
}

class _TactileActionButton extends StatelessWidget {
  const _TactileActionButton({
    required this.label,
    required this.sublabel,
    required this.baseColor,
    required this.highlighted,
  });

  final String label;
  final String sublabel;
  final Color baseColor;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: highlighted
              ? <Color>[baseColor, baseColor.withValues(alpha: 0.86)]
              : <Color>[palette.surface, palette.surfaceSoft],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: highlighted ? baseColor : palette.border,
          width: highlighted ? 1.5 : 1.0,
        ),
        boxShadow: highlighted
            ? <BoxShadow>[
                BoxShadow(
                  color: baseColor.withValues(alpha: 0.24),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : const <BoxShadow>[],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: highlighted ? Colors.white : palette.inkPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            sublabel,
            style: TextStyle(
              fontFamily: 'JetBrains Mono',
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: highlighted
                  ? Colors.white.withValues(alpha: 0.9)
                  : palette.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}
