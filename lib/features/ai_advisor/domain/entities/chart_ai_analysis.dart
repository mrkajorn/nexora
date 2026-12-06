import 'dart:math' as math;

import 'chart_pattern_engine.dart';
import 'ohlcv_candle.dart';

class TrendlineAnchor {
  const TrendlineAnchor({
    required this.index,
    required this.timeSec,
    required this.price,
  });

  final int index;
  final int timeSec;
  final double price;
}

/// Price zone used for Demand Zone, Supply Zone, FVG, and Order Block.
class SmcPriceZone {
  const SmcPriceZone({
    required this.low,
    required this.high,
    required this.isBullish,
    required this.timeSec,
    required this.labelThai,
  });

  final double low;
  final double high;
  final bool isBullish;
  final int timeSec;
  final String labelThai;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'low': low,
        'high': high,
        'isBullish': isBullish,
        'timeSec': timeSec,
        'label': labelThai,
      };
}

/// Complete 9-Technique Institutional / Smart Money Concepts + Adaptive Market Regime AI Brain.
class ChartAiAnalysis {
  const ChartAiAnalysis({
    required this.ema20,
    required this.ema50,
    required this.ema200,
    required this.latestEma20,
    required this.latestEma50,
    required this.latestEma200,
    required this.rsi14,
    required this.macdHistogram,
    required this.adx14,
    required this.support1,
    required this.support2,
    required this.resistance1,
    required this.resistance2,
    required this.trendline,
    required this.isUptrend,
    required this.emaAlignmentThai,
    required this.rsiStatusThai,
    required this.macdStatusThai,
    required this.patternThai,
    required this.beginnerReadThai,
    // 9 Institutional & Adaptive SMC Techniques
    required this.demandZone,
    required this.supplyZone,
    required this.fvgZone,
    required this.orderBlockZone,
    required this.divergenceThai,
    required this.structureTagThai,
    required this.liquiditySweepThai,
    required this.premiumDiscountThai,
    required this.volumeClimaxThai,
    required this.marketRegimeThai,
    required this.aiSelectedCombo,
    required this.aiStrategyReasonThai,
    required this.fib382,
    required this.fib500,
    required this.fib618,
    required this.fib786,
    required this.fiboEntryNoteThai,
    required this.patternVerdict,
  });

  final List<double?> ema20;
  final List<double?> ema50;
  final List<double?> ema200;
  final double? latestEma20;
  final double? latestEma50;
  final double? latestEma200;
  final double rsi14;
  final double macdHistogram;
  final double adx14;
  final double support1;
  final double support2;
  final double resistance1;
  final double resistance2;
  final List<TrendlineAnchor> trendline;
  final bool isUptrend;
  final String emaAlignmentThai;
  final String rsiStatusThai;
  final String macdStatusThai;
  final String patternThai;
  final String beginnerReadThai;

  final SmcPriceZone? demandZone;
  final SmcPriceZone? supplyZone;
  final SmcPriceZone? fvgZone;
  final SmcPriceZone? orderBlockZone;
  final String divergenceThai;
  final String structureTagThai;
  final String liquiditySweepThai;
  final String premiumDiscountThai;
  final String volumeClimaxThai;
  final String marketRegimeThai;
  final List<String> aiSelectedCombo;
  final String aiStrategyReasonThai;
  final double fib382;
  final double fib500;
  final double fib618;
  final double fib786;
  final String fiboEntryNoteThai;
  final ChartPatternVerdict patternVerdict;

  static ChartAiAnalysis compute(
    List<OhlcvCandle> candles, {
    double? fallbackPrice,
  }) {
    if (candles.isEmpty) {
      final p = fallbackPrice ?? 100.0;
      return ChartAiAnalysis(
        ema20: const <double?>[],
        ema50: const <double?>[],
        ema200: const <double?>[],
        latestEma20: p,
        latestEma50: p,
        latestEma200: p,
        rsi14: 50,
        macdHistogram: 0,
        adx14: 20,
        support1: p * 0.96,
        support2: p * 0.92,
        resistance1: p * 1.04,
        resistance2: p * 1.08,
        trendline: const <TrendlineAnchor>[],
        isUptrend: true,
        emaAlignmentThai: 'กำลังโหลดข้อมูลเส้น EMA...',
        rsiStatusThai: 'รอข้อมูลแท่งเทียน',
        macdStatusThai: 'สมดุล',
        patternThai: 'รอข้อมูลกราฟ',
        beginnerReadThai:
            'กำลังดึงข้อมูลแท่งเทียนจริงเพื่อคำนวณแนวรับ แนวต้าน และกลยุทธ์ SMC',
        demandZone: null,
        supplyZone: null,
        fvgZone: null,
        orderBlockZone: null,
        divergenceThai: 'รอข้อมูล',
        structureTagThai: 'รอโครงสร้าง',
        liquiditySweepThai: 'ยังไม่พบการกวาด SL',
        premiumDiscountThai: 'Equilibrium (50%)',
        volumeClimaxThai: 'ปกติ',
        marketRegimeThai: 'กำลังประเมินสภาวะตลาด',
        aiSelectedCombo: const <String>['EMA Pullback'],
        aiStrategyReasonThai: 'กำลังวิเคราะห์สภาวะตลาดจากแท่งเทียนจริง...',
        fib382: p * 0.98,
        fib500: p * 0.96,
        fib618: p * 0.94,
        fib786: p * 0.92,
        fiboEntryNoteThai: 'กำลังคำนวณกรอบ Fibonacci Golden Pocket...',
        patternVerdict: const ChartPatternVerdict(
          patternNameThai: 'รอข้อมูลแท่งเทียน',
          patternBias: 0,
          candlestickSignalThai: 'รอข้อมูล',
          probUpPct: 50,
          probDownPct: 50,
          backtestSamples: 0,
          backtestWins: 0,
          honestConfidenceNoteThai: 'กำลังโหลดแท่งเทียนจริงเพื่อคำนวณสถิติ...',
        ),
      );
    }

    final closes =
        candles.map((OhlcvCandle c) => c.close).toList(growable: false);
    final ema20 = _computeEma(closes, 20);
    final ema50 = _computeEma(closes, 50);
    final ema200 = _computeEma(closes, 200);

    final latestClose = closes.last;
    final e20 = ema20.last ?? latestClose;
    final e50 = ema50.last ?? e20;
    final e200 = ema200.last ?? e50;

    final rsiSeries = _computeRsiSeries(closes, 14);
    final rsi14 = rsiSeries.isNotEmpty ? rsiSeries.last : 50.0;
    final macdHist = _computeLatestMacdHistogram(closes);
    final adx14 = _computeAdx(candles, 14);

    // Swing highs & lows
    final swingHighs = <int>[];
    final swingLows = <int>[];
    const window = 3;
    for (int i = window; i < candles.length - window; i++) {
      final h = candles[i].high;
      final l = candles[i].low;
      bool isHigh = true;
      bool isLow = true;
      for (int j = i - window; j <= i + window; j++) {
        if (j == i) continue;
        if (candles[j].high > h) isHigh = false;
        if (candles[j].low < l) isLow = false;
      }
      if (isHigh) swingHighs.add(i);
      if (isLow) swingLows.add(i);
    }

    final recentSlice = candles.length > 45
        ? candles.sublist(candles.length - 45)
        : candles;
    final minRecent =
        recentSlice.map((OhlcvCandle c) => c.low).reduce(math.min);
    final maxRecent =
        recentSlice.map((OhlcvCandle c) => c.high).reduce(math.max);

    final belowSupports = swingLows
        .map((int i) => candles[i].low)
        .where((double p) => p < latestClose * 0.999)
        .toList()
      ..sort((double a, double b) => b.compareTo(a));
    final aboveResistances = swingHighs
        .map((int i) => candles[i].high)
        .where((double p) => p > latestClose * 1.001)
        .toList()
      ..sort();

    final support1 = belowSupports.isNotEmpty
        ? belowSupports.first
        : math.min(minRecent, latestClose * 0.975);
    final support2 = belowSupports.length >= 2
        ? belowSupports[1]
        : math.min(
            support1 * 0.97,
            candles.map((OhlcvCandle c) => c.low).reduce(math.min),
          );
    final resistance1 = aboveResistances.isNotEmpty
        ? aboveResistances.first
        : math.max(maxRecent, latestClose * 1.025);
    final resistance2 = aboveResistances.length >= 2
        ? aboveResistances[1]
        : math.max(
            resistance1 * 1.03,
            candles.map((OhlcvCandle c) => c.high).reduce(math.max),
          );

    final isUptrend = e20 >= e50 && latestClose >= e50 * 0.995;

    final trendline = _buildTrendline(
      candles: candles,
      swingHighs: swingHighs,
      swingLows: swingLows,
      isUptrend: isUptrend,
    );

    // --- 9 INSTITUTIONAL / SMC TECHNIQUES ---
    // 1. RSI Divergence
    final divergenceThai = _detectDivergence(
      candles: candles,
      rsiSeries: rsiSeries,
      swingHighs: swingHighs,
      swingLows: swingLows,
    );

    // 2 & 3. Demand Zone & Supply Zone
    final demandZone = _detectDemandZone(candles, swingLows, support1);
    final supplyZone = _detectSupplyZone(candles, swingHighs, resistance1);

    // 4. Fair Value Gap (FVG)
    final fvgZone = _detectLatestFvg(candles);

    // 5. Order Block (Bullish or Bearish OB)
    final orderBlockZone = _detectLatestOrderBlock(candles, isUptrend);

    // 6. BOS / CHoCH Market Structure
    final structureTagThai = _detectBosChoch(
      candles: candles,
      swingHighs: swingHighs,
      swingLows: swingLows,
      isUptrend: isUptrend,
    );

    // 7. Liquidity Sweep / Stop Hunt
    final liquiditySweepThai = _detectLiquiditySweep(
      candles: candles,
      swingHighs: swingHighs,
      swingLows: swingLows,
    );

    // 8. Premium & Discount Zone (50% Equilibrium) + Fibonacci Retracement (0.382 / 0.5 / 0.618 / 0.786)
    final rangeSpan = math.max(1e-6, maxRecent - minRecent);
    final posRatio = ((latestClose - minRecent) / rangeSpan).clamp(0.0, 1.0);
    final double fib382 =
        isUptrend ? maxRecent - rangeSpan * 0.382 : minRecent + rangeSpan * 0.382;
    final double fib500 =
        isUptrend ? maxRecent - rangeSpan * 0.500 : minRecent + rangeSpan * 0.500;
    final double fib618 =
        isUptrend ? maxRecent - rangeSpan * 0.618 : minRecent + rangeSpan * 0.618;
    final double fib786 =
        isUptrend ? maxRecent - rangeSpan * 0.786 : minRecent + rangeSpan * 0.786;
    final gpLo = math.min(fib500, fib618);
    final gpHi = math.max(fib500, fib618);
    final inGoldenPocket =
        latestClose >= gpLo * 0.995 && latestClose <= gpHi * 1.005;
    final fiboEntryNoteThai = inGoldenPocket
        ? '🎯 ราคาอยู่ใน Fibonacci Golden Pocket (0.5–0.618) — จุดเข้าความแม่นยำสูง!'
        : 'AI ใช้กรอบ Fibo Golden Pocket (0.500–0.618) เป็นโซนดักเข้าหลัก';
    final String premiumDiscountThai;
    if (posRatio < 0.42) {
      premiumDiscountThai =
          'Discount ${(posRatio * 100).round()}% (โซนของถูก · ได้เปรียบฝั่งซื้อ)';
    } else if (posRatio > 0.58) {
      premiumDiscountThai =
          'Premium ${(posRatio * 100).round()}% (โซนของแพง · ระวังไล่ซื้อ / เด่นฝั่งขาย)';
    } else {
      premiumDiscountThai =
          'Equilibrium ${(posRatio * 100).round()}% (กลางกรอบ · รอเลือกทาง)';
    }

    // 9. Volume Climax / Absorption
    final volumeClimaxThai = _detectVolumeClimax(candles);

    // 10. Verified Classical Chart Pattern + Walk-Forward Bayesian Probability
    final patternVerdict = ChartPatternVerdict.analyze(
      candles: candles,
      swingHighs: swingHighs,
      swingLows: swingLows,
      isUptrend: isUptrend,
      rsi14: rsi14,
    );

    // --- ADAPTIVE AI BRAIN: REGIME & STRATEGY SELECTOR ---
    final bool isStrongTrend = adx14 >= 25;
    final bool isSideway = adx14 < 20;
    final bool hasDiv = !divergenceThai.startsWith('ยังไม่พบ');
    final bool hasSweep = !liquiditySweepThai.startsWith('ยังไม่พบ');
    final bool hasChoch = structureTagThai.contains('CHoCH');

    final String marketRegimeThai;
    final List<String> aiSelectedCombo;
    final String aiStrategyReasonThai;

    if (hasSweep && (hasDiv || hasChoch)) {
      marketRegimeThai =
          'จุดกลับตัวรายใหญ่ (Reversal · ADX ${adx14.toStringAsFixed(0)})';
      aiSelectedCombo = <String>[
        'Liquidity Sweep',
        if (hasDiv) 'RSI Divergence',
        if (hasChoch) 'CHoCH',
        'Demand / Supply',
      ];
      aiStrategyReasonThai =
          'AI ตรวจพบการกวาด SL ($liquiditySweepThai) ร่วมกับสัญญาณเตือนกลับตัว จึงเลือกใช้กลยุทธ์ดักกลับตัวที่โซน Demand/Supply แทนการไล่ตามเทรนด์เดิม';
    } else if (isStrongTrend) {
      marketRegimeThai =
          'ตลาดเทรนด์แข็งแรง (Trending · ADX ${adx14.toStringAsFixed(0)})';
      aiSelectedCombo = <String>[
        'Fibo Golden Pocket (0.5–0.618)',
        'Order Block',
        if (fvgZone != null) 'FVG (ช่องว่างราคา)',
        'EMA 20 Pullback',
      ];
      aiStrategyReasonThai =
          'ADX สูงระดับ ${adx14.toStringAsFixed(0)} แปลว่าตลาดวิ่งมีทิศทางชัด AI จึงเลือกใช้ Order Block ผสม FVG และเส้น EMA 20 เพื่อรอจังหวะย่อแล้วไปต่อตามเทรนด์หลัก';
    } else if (isSideway) {
      marketRegimeThai =
          'ตลาดแกว่งออกข้าง (Sideway · ADX ${adx14.toStringAsFixed(0)})';
      aiSelectedCombo = <String>[
        'Demand / Supply Zone',
        'Premium / Discount',
        'RSI Divergence',
      ];
      aiStrategyReasonThai =
          'ADX ต่ำกว่า 20 ตลาดกำลังแกว่งในกรอบ AI จึงปิดแผนไล่เบรกเอาท์ และสลับมาใช้กรอบ Demand/Supply + โซนของถูก/ของแพง เพื่อซื้อขอบล่าง–ขายขอบบน';
    } else {
      marketRegimeThai =
          'ช่วงสะสมพลังเปลี่ยนรอบ (Transitional · ADX ${adx14.toStringAsFixed(0)})';
      aiSelectedCombo = <String>[
        'Demand / Supply Zone',
        if (orderBlockZone != null) 'Order Block',
        if (fvgZone != null) 'FVG',
        'Premium / Discount',
      ];
      aiStrategyReasonThai =
          'ตลาดอยู่กึ่งกลางระหว่างพักตัวกับเริ่มเทรนด์ใหม่ AI จึงผสมโซน Demand/Supply กับ Order Block และรอแท่งเทียนยืนยันก่อนเข้าไม้เต็ม';
    }

    // Plain-Thai EMA Alignment
    final String emaAlignmentThai;
    if (latestClose > e20 && e20 > e50 && e50 >= e200 * 0.998) {
      emaAlignmentThai = 'EMA 20 > 50 > 200 · เทรนด์ขาขึ้นแข็งแกร่ง';
    } else if (latestClose < e20 && e20 < e50 && e50 <= e200 * 1.002) {
      emaAlignmentThai = 'EMA 20 < 50 < 200 · เทรนด์ขาลงชัด ระวังเด้งลงต่อ';
    } else if (e20 > e50) {
      emaAlignmentThai = 'EMA 20 ตัดขึ้นเหนือ EMA 50 · เริ่มฟื้นตัวขาขึ้น';
    } else if (e20 < e50) {
      emaAlignmentThai = 'EMA 20 ต่ำกว่า EMA 50 · กำลังพักฐาน/อ่อนแรง';
    } else {
      emaAlignmentThai = 'เส้น EMA เกาะกลุ่ม · ตลาดแกว่งออกข้าง (Sideway)';
    }

    final String rsiStatusThai;
    if (rsi14 >= 70) {
      rsiStatusThai =
          'RSI ${rsi14.toStringAsFixed(1)} · ซื้อมากเกินไป (ระวังย่อพัก)';
    } else if (rsi14 <= 30) {
      rsiStatusThai =
          'RSI ${rsi14.toStringAsFixed(1)} · ขายมากเกินไป (ลุ้นเด้งรีบาวด์)';
    } else if (rsi14 >= 52) {
      rsiStatusThai =
          'RSI ${rsi14.toStringAsFixed(1)} · แรงซื้อคุมตลาด ยังไปต่อได้';
    } else {
      rsiStatusThai =
          'RSI ${rsi14.toStringAsFixed(1)} · แรงขายยังนำ รอสัญญาณกลับตัว';
    }

    final macdStatusThai = macdHist >= 0
        ? 'MACD บวก · โมเมนตัมฝั่งขึ้นได้เปรียบ'
        : 'MACD ลบ · โมเมนตัมฝั่งลงยังกดดัน';

    final patternThai = structureTagThai;
    final beginnerReadThai = aiStrategyReasonThai;

    return ChartAiAnalysis(
      ema20: ema20,
      ema50: ema50,
      ema200: ema200,
      latestEma20: e20,
      latestEma50: e50,
      latestEma200: e200,
      rsi14: rsi14,
      macdHistogram: macdHist,
      adx14: adx14,
      support1: support1,
      support2: support2,
      resistance1: resistance1,
      resistance2: resistance2,
      trendline: trendline,
      isUptrend: isUptrend,
      emaAlignmentThai: emaAlignmentThai,
      rsiStatusThai: rsiStatusThai,
      macdStatusThai: macdStatusThai,
      patternThai: patternThai,
      beginnerReadThai: beginnerReadThai,
      demandZone: demandZone,
      supplyZone: supplyZone,
      fvgZone: fvgZone,
      orderBlockZone: orderBlockZone,
      divergenceThai: divergenceThai,
      structureTagThai: structureTagThai,
      liquiditySweepThai: liquiditySweepThai,
      premiumDiscountThai: premiumDiscountThai,
      volumeClimaxThai: volumeClimaxThai,
      marketRegimeThai: marketRegimeThai,
      aiSelectedCombo: aiSelectedCombo,
      aiStrategyReasonThai: aiStrategyReasonThai,
      fib382: fib382,
      fib500: fib500,
      fib618: fib618,
      fib786: fib786,
      fiboEntryNoteThai: fiboEntryNoteThai,
      patternVerdict: patternVerdict,
    );
  }

  static List<double?> _computeEma(List<double> closes, int period) {
    final result = List<double?>.filled(closes.length, null);
    if (closes.isEmpty) return result;
    final effectivePeriod = math.min(period, closes.length);
    if (effectivePeriod <= 1) {
      for (int i = 0; i < closes.length; i++) {
        result[i] = closes[i];
      }
      return result;
    }

    double sum = 0;
    for (int i = 0; i < effectivePeriod; i++) {
      sum += closes[i];
    }
    double ema = sum / effectivePeriod;
    result[effectivePeriod - 1] = ema;

    final k = 2.0 / (period + 1);
    for (int i = effectivePeriod; i < closes.length; i++) {
      ema = (closes[i] - ema) * k + ema;
      result[i] = ema;
    }
    return result;
  }

  static List<double> _computeRsiSeries(List<double> closes, int period) {
    final out = List<double>.filled(closes.length, 50.0);
    if (closes.length < period + 1) return out;
    double gains = 0;
    double losses = 0;
    for (int i = 1; i <= period; i++) {
      final diff = closes[i] - closes[i - 1];
      if (diff >= 0) {
        gains += diff;
      } else {
        losses += -diff;
      }
    }
    double avgGain = gains / period;
    double avgLoss = losses / period;
    out[period] =
        avgLoss == 0 ? 100.0 : 100.0 - (100.0 / (1.0 + avgGain / avgLoss));
    for (int i = period + 1; i < closes.length; i++) {
      final diff = closes[i] - closes[i - 1];
      final g = diff > 0 ? diff : 0.0;
      final l = diff < 0 ? -diff : 0.0;
      avgGain = ((avgGain * (period - 1)) + g) / period;
      avgLoss = ((avgLoss * (period - 1)) + l) / period;
      out[i] =
          avgLoss == 0 ? 100.0 : 100.0 - (100.0 / (1.0 + avgGain / avgLoss));
    }
    return out;
  }

  static double _computeLatestMacdHistogram(List<double> closes) {
    if (closes.length < 35) {
      if (closes.length < 2) return 0;
      return closes.last - closes.first;
    }
    final e12 = _computeEma(closes, 12);
    final e26 = _computeEma(closes, 26);
    final macd = <double>[];
    for (int i = 0; i < closes.length; i++) {
      if (e12[i] != null && e26[i] != null) {
        macd.add(e12[i]! - e26[i]!);
      }
    }
    if (macd.isEmpty) return 0;
    final sig = _computeEma(macd, 9);
    return macd.last - (sig.last ?? macd.last);
  }

  static double _computeAdx(List<OhlcvCandle> candles, int period) {
    if (candles.length < period + 2) return 22.0;
    double trSum = 0;
    double plusDmSum = 0;
    double minusDmSum = 0;
    final start = math.max(1, candles.length - period * 2);
    for (int i = start; i < candles.length; i++) {
      final cur = candles[i];
      final prev = candles[i - 1];
      final tr = math.max(
        cur.high - cur.low,
        math.max((cur.high - prev.close).abs(), (cur.low - prev.close).abs()),
      );
      final upMove = cur.high - prev.high;
      final downMove = prev.low - cur.low;
      final plusDm = (upMove > downMove && upMove > 0) ? upMove : 0.0;
      final minusDm = (downMove > upMove && downMove > 0) ? downMove : 0.0;
      trSum += tr;
      plusDmSum += plusDm;
      minusDmSum += minusDm;
    }
    if (trSum <= 0) return 20.0;
    final plusDi = 100.0 * (plusDmSum / trSum);
    final minusDi = 100.0 * (minusDmSum / trSum);
    final sumDi = plusDi + minusDi;
    if (sumDi <= 0) return 15.0;
    return (100.0 * ((plusDi - minusDi).abs() / sumDi)).clamp(8.0, 65.0);
  }

  static String _detectDivergence({
    required List<OhlcvCandle> candles,
    required List<double> rsiSeries,
    required List<int> swingHighs,
    required List<int> swingLows,
  }) {
    if (swingLows.length >= 2) {
      final i1 = swingLows[swingLows.length - 2];
      final i2 = swingLows.last;
      if (candles[i2].low < candles[i1].low && rsiSeries[i2] > rsiSeries[i1] + 2) {
        return 'Bullish Divergence (ราคาทำ Low ใหม่แต่ RSI ยกตัว · ลุ้นกลับตัวขึ้น)';
      }
      if (candles[i2].low > candles[i1].low && rsiSeries[i2] < rsiSeries[i1] - 2) {
        return 'Hidden Bullish Divergence (ยืนยันแรงซื้อไปต่อตามเทรนด์ขึ้น)';
      }
    }
    if (swingHighs.length >= 2) {
      final i1 = swingHighs[swingHighs.length - 2];
      final i2 = swingHighs.last;
      if (candles[i2].high > candles[i1].high &&
          rsiSeries[i2] < rsiSeries[i1] - 2) {
        return 'Bearish Divergence (ราคาทำ High ใหม่แต่ RSI อ่อนแรง · ระวังย่อแรง)';
      }
      if (candles[i2].high < candles[i1].high &&
          rsiSeries[i2] > rsiSeries[i1] + 2) {
        return 'Hidden Bearish Divergence (แรงขายยังกดดันตามเทรนด์ลง)';
      }
    }
    return 'ยังไม่พบ Divergence ชัดเจน (ราคาและ RSI วิ่งสอดคล้องกัน)';
  }

  static SmcPriceZone? _detectDemandZone(
    List<OhlcvCandle> candles,
    List<int> swingLows,
    double fallbackSupport,
  ) {
    if (candles.length < 6) return null;
    for (int k = swingLows.length - 1; k >= 0; k--) {
      final idx = swingLows[k];
      if (idx + 2 < candles.length &&
          candles[idx + 2].close > candles[idx].high) {
        final c = candles[idx];
        return SmcPriceZone(
          low: c.low,
          high: math.max(c.open, c.close),
          isBullish: true,
          timeSec: (c.timestampMs / 1000).round(),
          labelThai: 'Demand Zone (ฐานแรงซื้อ)',
        );
      }
    }
    final last = candles.last;
    return SmcPriceZone(
      low: fallbackSupport * 0.992,
      high: fallbackSupport * 1.003,
      isBullish: true,
      timeSec: (last.timestampMs / 1000).round(),
      labelThai: 'Demand Zone',
    );
  }

  static SmcPriceZone? _detectSupplyZone(
    List<OhlcvCandle> candles,
    List<int> swingHighs,
    double fallbackResistance,
  ) {
    if (candles.length < 6) return null;
    for (int k = swingHighs.length - 1; k >= 0; k--) {
      final idx = swingHighs[k];
      if (idx + 2 < candles.length &&
          candles[idx + 2].close < candles[idx].low) {
        final c = candles[idx];
        return SmcPriceZone(
          low: math.min(c.open, c.close),
          high: c.high,
          isBullish: false,
          timeSec: (c.timestampMs / 1000).round(),
          labelThai: 'Supply Zone (ฐานแรงขาย)',
        );
      }
    }
    final last = candles.last;
    return SmcPriceZone(
      low: fallbackResistance * 0.997,
      high: fallbackResistance * 1.008,
      isBullish: false,
      timeSec: (last.timestampMs / 1000).round(),
      labelThai: 'Supply Zone',
    );
  }

  static SmcPriceZone? _detectLatestFvg(List<OhlcvCandle> candles) {
    if (candles.length < 5) return null;
    for (int i = candles.length - 2; i >= 2; i--) {
      final prev2 = candles[i - 2];
      final cur = candles[i];
      if (cur.low > prev2.high && (cur.low - prev2.high) > cur.close * 0.0008) {
        return SmcPriceZone(
          low: prev2.high,
          high: cur.low,
          isBullish: true,
          timeSec: (candles[i - 1].timestampMs / 1000).round(),
          labelThai: 'Bullish FVG (ช่องว่างฝั่งซื้อ)',
        );
      }
      if (cur.high < prev2.low && (prev2.low - cur.high) > cur.close * 0.0008) {
        return SmcPriceZone(
          low: cur.high,
          high: prev2.low,
          isBullish: false,
          timeSec: (candles[i - 1].timestampMs / 1000).round(),
          labelThai: 'Bearish FVG (ช่องว่างฝั่งขาย)',
        );
      }
    }
    return null;
  }

  static SmcPriceZone? _detectLatestOrderBlock(
    List<OhlcvCandle> candles,
    bool isUptrend,
  ) {
    if (candles.length < 6) return null;
    final avgBody = candles
            .sublist(math.max(0, candles.length - 20))
            .map((OhlcvCandle c) => (c.close - c.open).abs())
            .reduce((a, b) => a + b) /
        math.min(20, candles.length);

    for (int i = candles.length - 3; i >= 2; i--) {
      final ob = candles[i];
      final impulse = candles[i + 1];
      final impulseBody = (impulse.close - impulse.open).abs();
      if (isUptrend &&
          ob.close < ob.open &&
          impulse.close > impulse.open &&
          impulseBody >= avgBody * 1.4) {
        return SmcPriceZone(
          low: ob.low,
          high: ob.open,
          isBullish: true,
          timeSec: (ob.timestampMs / 1000).round(),
          labelThai: 'Bullish Order Block (OB)',
        );
      }
      if (!isUptrend &&
          ob.close > ob.open &&
          impulse.close < impulse.open &&
          impulseBody >= avgBody * 1.4) {
        return SmcPriceZone(
          low: ob.open,
          high: ob.high,
          isBullish: false,
          timeSec: (ob.timestampMs / 1000).round(),
          labelThai: 'Bearish Order Block (OB)',
        );
      }
    }
    return null;
  }

  static String _detectBosChoch({
    required List<OhlcvCandle> candles,
    required List<int> swingHighs,
    required List<int> swingLows,
    required bool isUptrend,
  }) {
    final lastClose = candles.last.close;
    if (swingHighs.length >= 2 && swingLows.length >= 2) {
      final lastHi = candles[swingHighs.last].high;
      final prevHi = candles[swingHighs[swingHighs.length - 2]].high;
      final lastLo = candles[swingLows.last].low;
      final prevLo = candles[swingLows[swingLows.length - 2]].low;

      if (lastClose > lastHi && lastHi > prevHi) {
        return 'Bullish BOS (เบรกโครงสร้างขาขึ้นไปต่อ)';
      }
      if (lastClose < lastLo && lastLo < prevLo) {
        return 'Bearish BOS (หลุดโครงสร้างขาลงต่อ)';
      }
      if (!isUptrend && lastClose > lastHi) {
        return 'Bullish CHoCH (สัญญาณเปลี่ยนโครงสร้างเป็นขาขึ้น!)';
      }
      if (isUptrend && lastClose < lastLo) {
        return 'Bearish CHoCH (สัญญาณเปลี่ยนโครงสร้างเป็นขาลง!)';
      }
    }
    return isUptrend
        ? 'โครงสร้างขาขึ้น (ยก High / ยก Low)'
        : 'โครงสร้างพักตัว / แรงขายคุมกรอบ';
  }

  static String _detectLiquiditySweep({
    required List<OhlcvCandle> candles,
    required List<int> swingHighs,
    required List<int> swingLows,
  }) {
    if (candles.length < 6) return 'ยังไม่พบการกวาด SL';
    final checkBars = candles.sublist(math.max(0, candles.length - 5));
    if (swingLows.isNotEmpty) {
      final refLow = candles[swingLows.last].low;
      for (final c in checkBars) {
        if (c.low < refLow && c.close > refLow) {
          return 'Bullish Liquidity Sweep (กวาด SL ฝั่งล่างแล้วดึงกลับขึ้น)';
        }
      }
    }
    if (swingHighs.isNotEmpty) {
      final refHigh = candles[swingHighs.last].high;
      for (final c in checkBars) {
        if (c.high > refHigh && c.close < refHigh) {
          return 'Bearish Liquidity Sweep (กวาด SL ฝั่งบนแล้วทุบกลับลง)';
        }
      }
    }
    return 'ยังไม่พบการกวาด SL ชัดเจน';
  }

  static String _detectVolumeClimax(List<OhlcvCandle> candles) {
    final vols = candles
        .map((OhlcvCandle c) => c.volume)
        .where((double v) => v > 0)
        .toList(growable: false);
    if (vols.length < 10) return 'Volume ปกติ (ตลาด Forex/Spot)';
    final recent = vols.sublist(math.max(0, vols.length - 20));
    final avg = recent.reduce((a, b) => a + b) / recent.length;
    final latest = vols.last;
    if (latest >= avg * 1.85) {
      return 'Volume Climax (${(latest / avg).toStringAsFixed(1)}× ค่าเฉลี่ย · รายใหญ่ขยับแรง)';
    }
    return 'Volume ปกติ (${(latest / math.max(1e-6, avg)).toStringAsFixed(1)}× ค่าเฉลี่ย)';
  }

  static List<TrendlineAnchor> _buildTrendline({
    required List<OhlcvCandle> candles,
    required List<int> swingHighs,
    required List<int> swingLows,
    required bool isUptrend,
  }) {
    if (candles.length < 8) return const <TrendlineAnchor>[];

    int i1;
    int i2;
    double p1;
    double p2;

    if (isUptrend) {
      final pts = swingLows.length >= 2
          ? swingLows.sublist(math.max(0, swingLows.length - 4))
          : <int>[
              (candles.length * 0.25).round(),
              (candles.length * 0.72).round(),
            ];
      i1 = pts.first;
      i2 = pts.last;
      if (i2 <= i1) i2 = math.min(candles.length - 1, i1 + 4);
      p1 = candles[i1].low;
      p2 = candles[i2].low;
    } else {
      final pts = swingHighs.length >= 2
          ? swingHighs.sublist(math.max(0, swingHighs.length - 4))
          : <int>[
              (candles.length * 0.25).round(),
              (candles.length * 0.72).round(),
            ];
      i1 = pts.first;
      i2 = pts.last;
      if (i2 <= i1) i2 = math.min(candles.length - 1, i1 + 4);
      p1 = candles[i1].high;
      p2 = candles[i2].high;
    }

    final lastIdx = candles.length - 1;
    final span = math.max(1, i2 - i1);
    final slope = (p2 - p1) / span;
    final pEnd = p1 + slope * (lastIdx - i1);

    return <TrendlineAnchor>[
      TrendlineAnchor(
        index: i1,
        timeSec: (candles[i1].timestampMs / 1000).round(),
        price: p1,
      ),
      TrendlineAnchor(
        index: lastIdx,
        timeSec: (candles[lastIdx].timestampMs / 1000).round(),
        price: pEnd,
      ),
    ];
  }
}
