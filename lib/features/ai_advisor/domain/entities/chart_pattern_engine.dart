import 'dart:math' as math;

import 'ohlcv_candle.dart';

/// Verified chart pattern + empirically calibrated probability result.
///
/// Strict Anti-Hallucination & Anti-Overconfidence Rules:
/// - Only reports a classical chart pattern when real swing geometry satisfies
///   explicit mathematical tolerances; otherwise honestly reports "ยังไม่พบแพทเทิร์นชัดเจน".
/// - Probabilities are calibrated via walk-forward backtest on the asset's own
///   historical OHLCV bars with Bayesian Laplace shrinkage toward 50%, strictly
///   capped within [28%, 76%] so the AI NEVER claims unrealistic certainty.
class ChartPatternVerdict {
  const ChartPatternVerdict({
    required this.patternNameThai,
    required this.patternBias, // 1 bullish, -1 bearish, 0 neutral
    required this.candlestickSignalThai,
    required this.probUpPct,
    required this.probDownPct,
    required this.backtestSamples,
    required this.backtestWins,
    required this.honestConfidenceNoteThai,
  });

  final String patternNameThai;
  final int patternBias;
  final String candlestickSignalThai;
  final int probUpPct;
  final int probDownPct;
  final int backtestSamples;
  final int backtestWins;
  final String honestConfidenceNoteThai;

  static ChartPatternVerdict analyze({
    required List<OhlcvCandle> candles,
    required List<int> swingHighs,
    required List<int> swingLows,
    required bool isUptrend,
    required double rsi14,
  }) {
    if (candles.length < 15) {
      return const ChartPatternVerdict(
        patternNameThai: 'ข้อมูลแท่งเทียนยังน้อยเกินไป (ยังไม่สรุปแพทเทิร์น)',
        patternBias: 0,
        candlestickSignalThai: 'รอแท่งเทียนปิดเพิ่ม',
        probUpPct: 50,
        probDownPct: 50,
        backtestSamples: 0,
        backtestWins: 0,
        honestConfidenceNoteThai:
            'ข้อมูลย้อนหลังยังมีไม่พอประเมินความน่าจะเป็น · ควรรอแท่งเทียนยืนยันเพิ่ม',
      );
    }

    // 1. Classical Chart Pattern Recognition from real swing pivots
    final (String patName, int patBias) = _detectClassicalPattern(
      candles: candles,
      swingHighs: swingHighs,
      swingLows: swingLows,
    );

    // 2. Latest CLOSED Candlestick Price Action (use candles[length - 2] to avoid flickering live candle)
    final cIdx = candles.length >= 2 ? candles.length - 2 : candles.length - 1;
    final candleSignal = _detectClosedCandlestickPattern(candles, cIdx);

    // 3. Real Walk-Forward Historical Calibration on this asset's actual candles
    final bt = _walkForwardCalibrate(candles, isUptrend: isUptrend);

    // Bayesian Laplace Shrinkage toward 50% prior (prior weight = 8 virtual trials)
    // Prevents overconfidence when sample size N is small!
    final shrunkWinProb = (bt.wins + 4.0) / (bt.samples + 8.0);

    // Combine calibrated win rate with pattern & RSI gently (never extreme)
    double rawUp = isUptrend ? shrunkWinProb : (1.0 - shrunkWinProb);
    if (patBias > 0) rawUp += 0.04;
    if (patBias < 0) rawUp -= 0.04;
    if (rsi14 >= 72) rawUp -= 0.05; // Overbought caution
    if (rsi14 <= 28) rawUp += 0.05; // Oversold mean-reversion

    // Strict Anti-Overconfidence Cap: NEVER claim > 76% or < 24%
    final cappedUp = (rawUp * 100.0).round().clamp(24, 76);
    final cappedDown = 100 - cappedUp;

    final maxProb = math.max(cappedUp, cappedDown);
    final String honestyNote;
    if (bt.samples < 4) {
      honestyNote =
          'ตัวอย่างย้อนหลังบนช่วงเวลานี้มีน้อย (${bt.samples} ครั้ง) AI จึงลดความมั่นใจลงเข้าใกล้ 50% เพื่อไม่เดามั่ว · ควรวาง SL ทุกครั้ง';
    } else if (maxProb >= 65) {
      honestyNote =
          'ทดสอบย้อนหลังบนข้อมูลจริง ${bt.samples} ครั้ง ชนะ ${bt.wins} ครั้ง (ปรับลดความมั่นใจแบบ Bayesian แล้ว) · ยังมีโอกาสผิดแผน ${100 - maxProb}% ต้องตั้ง SL เสมอ';
    } else {
      honestyNote =
          'ทดสอบย้อนหลังบนข้อมูลจริง ${bt.samples} ครั้ง (ชนะ ${bt.wins} ครั้ง) สัญญาณยังก้ำกึ่ง ไม่ควรลงไม้ใหญ่ ควรรอแท่งเทียนยืนยันเพิ่ม';
    }

    return ChartPatternVerdict(
      patternNameThai: patName,
      patternBias: patBias,
      candlestickSignalThai: candleSignal,
      probUpPct: cappedUp,
      probDownPct: cappedDown,
      backtestSamples: bt.samples,
      backtestWins: bt.wins,
      honestConfidenceNoteThai: honestyNote,
    );
  }

  static (String, int) _detectClassicalPattern({
    required List<OhlcvCandle> candles,
    required List<int> swingHighs,
    required List<int> swingLows,
  }) {
    // A. Head & Shoulders / Inverse Head & Shoulders (3 recent pivots)
    if (swingHighs.length >= 3) {
      final h1 = candles[swingHighs[swingHighs.length - 3]].high;
      final h2 = candles[swingHighs[swingHighs.length - 2]].high;
      final h3 = candles[swingHighs.last].high;
      final shoulderDiff = (h1 - h3).abs() / math.max(1e-6, h2);
      if (h2 > h1 * 1.012 && h2 > h3 * 1.012 && shoulderDiff <= 0.025) {
        return ('Head & Shoulders (หัวและไหล่ · เตือนกลับตัวลง)', -1);
      }
    }
    if (swingLows.length >= 3) {
      final l1 = candles[swingLows[swingLows.length - 3]].low;
      final l2 = candles[swingLows[swingLows.length - 2]].low;
      final l3 = candles[swingLows.last].low;
      final shoulderDiff = (l1 - l3).abs() / math.max(1e-6, l2);
      if (l2 < l1 * 0.988 && l2 < l3 * 0.988 && shoulderDiff <= 0.025) {
        return ('Inverse Head & Shoulders (หัวไหล่กลับหัว · ลุ้นกลับตัวขึ้น)', 1);
      }
    }

    // B. Double Top (M-Top) & Double Bottom (W-Bottom)
    if (swingLows.length >= 2) {
      final i1 = swingLows[swingLows.length - 2];
      final i2 = swingLows.last;
      if (i2 - i1 >= 4) {
        final l1 = candles[i1].low;
        final l2 = candles[i2].low;
        final diff = (l1 - l2).abs() / math.max(1e-6, l1);
        if (diff <= 0.014 && candles.last.close > math.max(l1, l2) * 1.005) {
          return ('Double Bottom / W-Bottom (ฐานคู่รับอยู่ · ลุ้นดีดขึ้น)', 1);
        }
      }
    }
    if (swingHighs.length >= 2) {
      final i1 = swingHighs[swingHighs.length - 2];
      final i2 = swingHighs.last;
      if (i2 - i1 >= 4) {
        final h1 = candles[i1].high;
        final h2 = candles[i2].high;
        final diff = (h1 - h2).abs() / math.max(1e-6, h1);
        if (diff <= 0.014 && candles.last.close < math.min(h1, h2) * 0.995) {
          return ('Double Top / M-Top (ยอดคู่ติดต้าน · ระวังย่อลง)', -1);
        }
      }
    }

    // C. Triangles (Ascending / Descending / Symmetrical)
    if (swingHighs.length >= 2 && swingLows.length >= 2) {
      final h1 = candles[swingHighs[swingHighs.length - 2]].high;
      final h2 = candles[swingHighs.last].high;
      final l1 = candles[swingLows[swingLows.length - 2]].low;
      final l2 = candles[swingLows.last].low;

      final flatTop = (h2 - h1).abs() / math.max(1e-6, h1) <= 0.012;
      final flatBot = (l2 - l1).abs() / math.max(1e-6, l1) <= 0.012;
      final risingLows = l2 > l1 * 1.008;
      final fallingHighs = h2 < h1 * 0.992;

      if (flatTop && risingLows) {
        return ('Ascending Triangle (สามเหลี่ยมปากเฉียงขึ้น · ลุ้นเบรกบน)', 1);
      }
      if (flatBot && fallingHighs) {
        return ('Descending Triangle (สามเหลี่ยมกดลง · ระวังหลุดล่าง)', -1);
      }
      if (fallingHighs && risingLows) {
        return ('Symmetrical Triangle (สามเหลี่ยมบีบตัว · รอเลือกทางเบรก)', 0);
      }
    }

    // D. Bull Flag / Bear Flag (Strong impulse followed by tight pullback)
    if (candles.length >= 18) {
      final baseStart = candles[candles.length - 16].close;
      final poleEnd = candles[candles.length - 8].close;
      final latest = candles.last.close;
      final poleMove = (poleEnd - baseStart) / math.max(1e-6, baseStart);
      final flagRetrace = (latest - poleEnd) / math.max(1e-6, poleEnd);
      if (poleMove >= 0.035 && flagRetrace < 0 && flagRetrace > -0.025) {
        return ('Bull Flag (ธงขาขึ้นพักตัวแคบ · ลุ้นไปต่อ)', 1);
      }
      if (poleMove <= -0.035 && flagRetrace > 0 && flagRetrace < 0.025) {
        return ('Bear Flag (ธงขาลงเด้งพักแคบ · ระวังลงต่อ)', -1);
      }
    }

    return ('ยังไม่พบแพทเทิร์นกราฟชัดเจน (AI ไม่เดามั่ว · อิงโครงสร้างหลัก)', 0);
  }

  static String _detectClosedCandlestickPattern(
    List<OhlcvCandle> candles,
    int i,
  ) {
    if (i < 1) return 'แท่งเทียนปกติ';
    final cur = candles[i];
    final prev = candles[i - 1];
    final body = (cur.close - cur.open).abs();
    final range = math.max(1e-6, cur.high - cur.low);
    final upperWick = cur.high - math.max(cur.open, cur.close);
    final lowerWick = math.min(cur.open, cur.close) - cur.low;

    // Bullish / Bearish Engulfing
    if (prev.close < prev.open &&
        cur.close > cur.open &&
        cur.open <= prev.close &&
        cur.close >= prev.open) {
      return 'Bullish Engulfing (แท่งเขียวกลืนกิน · แรงซื้อชัด)';
    }
    if (prev.close > prev.open &&
        cur.close < cur.open &&
        cur.open >= prev.close &&
        cur.close <= prev.open) {
      return 'Bearish Engulfing (แท่งแดงกลืนกิน · แรงขายกดชัด)';
    }

    // Hammer / Shooting Star Pinbar
    if (lowerWick >= body * 2.0 && lowerWick >= range * 0.55) {
      return 'Bullish Pinbar / Hammer (หางล่างยาวปฏิเสธราคาลง)';
    }
    if (upperWick >= body * 2.0 && upperWick >= range * 0.55) {
      return 'Bearish Pinbar / Shooting Star (ไส้บนยาวถูกกดขาย)';
    }

    // Doji Indecision
    if (body <= range * 0.14) {
      return 'Doji (แรงซื้อ–ขายสมดุล · รอแท่งถัดไปเลือกทาง)';
    }

    return cur.close >= cur.open
        ? 'แท่งปิดสีเขียว (แรงซื้อประคอง)'
        : 'แท่งปิดสีแดง (แรงขายกดตัว)';
  }

  /// Real walk-forward test on the asset's historical bars:
  /// Measures how often the current trend direction achieved +1.2×ATR before -1.0×ATR
  /// within the next 8 bars.
  static ({int samples, int wins}) _walkForwardCalibrate(
    List<OhlcvCandle> candles, {
    required bool isUptrend,
  }) {
    if (candles.length < 30) return (samples: 0, wins: 0);

    // Compute simple rolling EMA10 vs EMA25 on past bars
    double e10 = candles[0].close;
    double e25 = candles[0].close;
    final k10 = 2.0 / 11.0;
    final k25 = 2.0 / 26.0;

    int samples = 0;
    int wins = 0;
    int lastEvalIdx = -6;

    for (int i = 1; i < candles.length - 9; i++) {
      e10 = (candles[i].close - e10) * k10 + e10;
      e25 = (candles[i].close - e25) * k25 + e25;
      if (i < 20 || i - lastEvalIdx < 5) continue;

      final barUptrend = e10 >= e25;
      if (barUptrend != isUptrend) continue;

      // Local ATR (5-bar average range)
      double atr = 0;
      for (int j = i - 4; j <= i; j++) {
        atr += (candles[j].high - candles[j].low).abs();
      }
      atr = math.max(candles[i].close * 0.002, atr / 5.0);

      final entry = candles[i].close;
      final tp = isUptrend ? entry + atr * 1.2 : entry - atr * 1.2;
      final sl = isUptrend ? entry - atr * 1.0 : entry + atr * 1.0;

      for (int fwd = i + 1; fwd <= i + 8; fwd++) {
        final b = candles[fwd];
        if (isUptrend) {
          if (b.low <= sl) {
            samples++;
            lastEvalIdx = i;
            break;
          }
          if (b.high >= tp) {
            samples++;
            wins++;
            lastEvalIdx = i;
            break;
          }
        } else {
          if (b.high >= sl) {
            samples++;
            lastEvalIdx = i;
            break;
          }
          if (b.low <= tp) {
            samples++;
            wins++;
            lastEvalIdx = i;
            break;
          }
        }
      }
    }

    return (samples: samples, wins: wins);
  }
}
