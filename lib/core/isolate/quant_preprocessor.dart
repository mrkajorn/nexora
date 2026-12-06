import 'dart:math' as math;

/// Pure-Dart quantitative preprocessor executed inside the background AI Isolate.
///
/// Computes Fibonacci retracement zones, moving averages, and volatility ratios
/// from raw OHLCV candles so the local GGUF model receives structured context.
/// None of these raw technical terms are exposed on Kairo's beginner UI.
class QuantMetrics {
  const QuantMetrics({
    required this.latestClose,
    required this.weeklyChangePct,
    required this.sixtyDayLow,
    required this.sixtyDayHigh,
    required this.fib382,
    required this.fib618,
    required this.sma20,
    required this.rangePosition,
    required this.dailyVolatilityPct,
    required this.todaySwingPct,
    required this.volatilityRatio,
  });

  final double latestClose;
  final double weeklyChangePct;
  final double sixtyDayLow;
  final double sixtyDayHigh;
  final double fib382;
  final double fib618;
  final double sma20;

  /// `0.0` = at 60-day low, `1.0` = at 60-day high.
  final double rangePosition;

  /// Average daily high-low swing % across recent sessions.
  final double dailyVolatilityPct;

  /// Most recent session's high-low swing %.
  final double todaySwingPct;

  /// Ratio of today's swing vs typical daily swing (`> 1.45` means unusually choppy).
  final double volatilityRatio;
}

abstract final class QuantPreprocessor {
  static QuantMetrics analyzeRawCandles(List<Map<String, dynamic>> rawCandles) {
    if (rawCandles.isEmpty) {
      return const QuantMetrics(
        latestClose: 100.0,
        weeklyChangePct: 0.0,
        sixtyDayLow: 95.0,
        sixtyDayHigh: 105.0,
        fib382: 98.8,
        fib618: 101.2,
        sma20: 100.0,
        rangePosition: 0.5,
        dailyVolatilityPct: 1.0,
        todaySwingPct: 1.0,
        volatilityRatio: 1.0,
      );
    }

    final closes = rawCandles
        .map((Map<String, dynamic> c) => (c['c'] as num).toDouble())
        .toList(growable: false);
    final highs = rawCandles
        .map((Map<String, dynamic> c) => (c['h'] as num).toDouble())
        .toList(growable: false);
    final lows = rawCandles
        .map((Map<String, dynamic> c) => (c['l'] as num).toDouble())
        .toList(growable: false);

    final latestClose = closes.last;
    final weekAgoIndex = math.max(0, closes.length - 6);
    final weekAgoClose = closes[weekAgoIndex];
    final weeklyChangePct = weekAgoClose == 0
        ? 0.0
        : ((latestClose - weekAgoClose) / weekAgoClose) * 100.0;

    final sixtyDayLow = lows.reduce(math.min);
    final sixtyDayHigh = highs.reduce(math.max);
    final span = math.max(sixtyDayHigh - sixtyDayLow, 1e-6);

    // Classic Fibonacci comfort levels within the 60-day trading range
    final fib382 = sixtyDayLow + (span * 0.382);
    final fib618 = sixtyDayLow + (span * 0.618);

    final smaWindow = math.min(20, closes.length);
    var smaSum = 0.0;
    for (var i = closes.length - smaWindow; i < closes.length; i++) {
      smaSum += closes[i];
    }
    final sma20 = smaSum / smaWindow;

    final rangePosition = ((latestClose - sixtyDayLow) / span).clamp(0.0, 1.0);

    // Compute 14-period average daily range % to detect choppy / volatile days
    final volWindow = math.min(14, rawCandles.length);
    var swingPctSum = 0.0;
    for (var i = rawCandles.length - volWindow; i < rawCandles.length; i++) {
      final c = math.max(closes[i].abs(), 1e-6);
      swingPctSum += ((highs[i] - lows[i]).abs() / c) * 100.0;
    }
    final dailyVolatilityPct = math.max(swingPctSum / volWindow, 0.08);
    final todaySwingPct =
        ((highs.last - lows.last).abs() / math.max(latestClose.abs(), 1e-6)) *
            100.0;
    final volatilityRatio = todaySwingPct / dailyVolatilityPct;

    return QuantMetrics(
      latestClose: latestClose,
      weeklyChangePct: weeklyChangePct,
      sixtyDayLow: sixtyDayLow,
      sixtyDayHigh: sixtyDayHigh,
      fib382: fib382,
      fib618: fib618,
      sma20: sma20,
      rangePosition: rangePosition,
      dailyVolatilityPct: dailyVolatilityPct,
      todaySwingPct: todaySwingPct,
      volatilityRatio: volatilityRatio,
    );
  }
}
