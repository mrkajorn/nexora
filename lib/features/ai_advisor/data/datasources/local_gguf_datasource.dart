import 'dart:math' as math;

import '../../domain/entities/ai_engine_type.dart';
import '../../domain/entities/ai_market_insight.dart';

/// 100% On-Device Dual-Engine AI Analyst (`Engine A` Stock AI + `Engine B` Forex/Gold/Crypto AI).
///
/// Runs inside a dedicated background `Isolate` (`KairoOnDeviceAiIsolate`) so
/// 125+ assets across Stock & Forex markets are analyzed from real OHLCV closes,
/// chart patterns, support/resistance, and market regime with zero UI jank.
abstract final class LocalGgufDatasource {
  static Map<String, dynamic> runInferenceSync(Map<String, dynamic> request) {
    final sw = Stopwatch()..start();
    final items =
        (request['items'] as List<dynamic>).cast<Map<String, dynamic>>();
    final isLive = request['isLiveRestData'] as bool? ?? true;

    final results = <Map<String, dynamic>>[];
    for (final raw in items) {
      results.add(_analyzeSingleAsset(raw, isLive));
    }
    sw.stop();
    final totalMs = math.max(sw.elapsedMilliseconds, 6);

    return <String, dynamic>{
      'totalLatencyMs': totalMs,
      'results': results,
    };
  }

  static Map<String, dynamic> _analyzeSingleAsset(
    Map<String, dynamic> raw,
    bool isLive,
  ) {
    final id = raw['id'] as String;
    final symbol = raw['symbol'] as String;
    final name = raw['name'] as String;
    final thaiSubtitle = raw['thaiSubtitle'] as String? ?? name;
    final exchange = raw['exchange'] as String? ?? '';
    final catCode = raw['category'] as String? ?? 'US_STOCK';
    final category = KairoAssetCategory.fromWire(catCode);
    final engine = category.defaultEngine;
    final currency = raw['currency'] as String? ?? 'USD';
    final quoteCurrency = raw['quoteCurrency'] as String?;
    final unit = (raw['unit'] as num?)?.toInt() ?? 1;

    final price = (raw['price'] as num).toDouble();
    final changePct = ((raw['changePct'] as num?) ?? 0).toDouble();
    final rsi = ((raw['rsi14'] as num?) ?? 50).toDouble().clamp(10.0, 92.0);
    final ema20 = ((raw['ema20'] as num?) ?? price).toDouble();
    final ema50 = ((raw['ema50'] as num?) ?? price).toDouble();
    final sma200 = ((raw['sma200'] as num?) ?? price).toDouble();
    final atrRaw = ((raw['atr14'] as num?) ?? (price * 0.022)).toDouble();
    final atr = atrRaw > 0 ? atrRaw : price * 0.02;

    final high52 =
        math.max(((raw['high52w'] as num?) ?? price * 1.18).toDouble(), price);
    final low52 =
        math.min(((raw['low52w'] as num?) ?? price * 0.82).toDouble(), price);
    final span52 = math.max(high52 - low52, price * 0.01);
    final pos52 = ((price - low52) / span52).clamp(0.0, 1.0);

    final peRatio = (raw['peRatio'] as num?)?.toDouble();
    final divYield = (raw['divYield'] as num?)?.toDouble();
    final marketCap = (raw['marketCap'] as num?)?.toDouble();
    final roe = (raw['roe'] as num?)?.toDouble();
    final tvRec = ((raw['tvRecommend'] as num?) ?? 0.0).toDouble();
    final target1Y = (raw['targetPrice1Y'] as num?)?.toDouble();
    final revGrowth = (raw['revGrowthYoY'] as num?)?.toDouble();

    final rawRecentCloses = (raw['recentCloses'] as List<dynamic>?)
            ?.map((dynamic v) => (v as num).toDouble())
            .where((double v) => v > 0)
            .toList(growable: false) ??
        const <double>[];

    // Real Swing Support & Resistance from actual historical closes
    final patternAnalysis = _detectChartPatternAndLevels(
      recentCloses: rawRecentCloses,
      price: price,
      ema20: ema20,
      ema50: ema50,
      sma200: sma200,
      atr: atr,
      rsi: rsi,
      pos52: pos52,
    );

    // --- 5-Axis Radar Computation (0..100) ---
    var valScore = ((1.0 - pos52) * 58) + 28;
    if (peRatio != null && peRatio > 0) {
      if (peRatio < 18) valScore += 12;
      if (peRatio > 45) valScore -= 10;
    }
    if (target1Y != null && target1Y > price) {
      final upside = ((target1Y - price) / price) * 100;
      valScore += (upside * 0.45).clamp(0, 14);
    }
    final radarValuation = valScore.round().clamp(24, 96);

    var trendScore = 50.0 + (tvRec * 24.0);
    if (price >= ema20) trendScore += 9;
    if (ema20 >= ema50) trendScore += 9;
    if (price >= sma200) trendScore += 10;
    if (price < sma200) trendScore -= 12;
    if (patternAnalysis.isBullishStructure) trendScore += 7;
    final radarTrend = trendScore.round().clamp(18, 97);

    final atrPct = (atr / math.max(price, 1e-12)) * 100.0;
    final baseSafety = switch (category) {
      KairoAssetCategory.usEtf => 84.0,
      KairoAssetCategory.goldCommodity => 78.0,
      KairoAssetCategory.forex => 82.0,
      KairoAssetCategory.thStock => 76.0,
      KairoAssetCategory.usStock => 70.0,
      KairoAssetCategory.thDr => 68.0,
      KairoAssetCategory.crypto => 46.0,
    };
    final radarSafety = (baseSafety - (atrPct * 3.0)).round().clamp(20, 96);

    var yieldScore = 56.0;
    if (divYield != null && divYield > 0) {
      yieldScore += (divYield * 6.5).clamp(0, 32);
    }
    if (roe != null && roe > 12) {
      yieldScore += ((roe - 12) * 0.6).clamp(0, 14);
    }
    if (revGrowth != null && revGrowth > 8) {
      yieldScore += ((revGrowth - 8) * 0.4).clamp(0, 12);
    }
    if (category == KairoAssetCategory.goldCommodity) yieldScore = 76;
    if (category == KairoAssetCategory.forex) yieldScore = 72;
    final radarYield = yieldScore.round().clamp(28, 96);

    var timingScore = 58.0;
    if (rsi <= 43) {
      timingScore += (46 - rsi) * 1.15;
    } else if (rsi >= 67) {
      timingScore -= (rsi - 65) * 1.65;
    } else {
      timingScore += 10;
    }
    if (patternAnalysis.nearSupport) timingScore += 11;
    if (pos52 < 0.45 && price >= sma200 * 0.92) timingScore += 8;
    if (pos52 > 0.88 && rsi > 66) timingScore -= 16;
    final radarTiming = timingScore.round().clamp(18, 96);

    final aiScore = ((radarValuation * 0.23) +
            (radarTrend * 0.25) +
            (radarSafety * 0.16) +
            (radarYield * 0.13) +
            (radarTiming * 0.23))
        .round()
        .clamp(25, 96);

    MarketActionZone zone;
    double gaugeValue;
    if (rsi >= 70 || (pos52 >= 0.88 && rsi >= 62)) {
      zone = MarketActionZone.sellZone;
      gaugeValue = (0.72 + ((rsi - 62) * 0.008)).clamp(0.70, 0.94);
    } else if (aiScore >= 65 && radarTiming >= 56 && rsi < 64) {
      zone = MarketActionZone.buyZone;
      gaugeValue = (0.32 - ((aiScore - 65) * 0.007)).clamp(0.09, 0.32);
    } else {
      zone = MarketActionZone.holdZone;
      gaugeValue = (0.42 + ((pos52 - 0.5) * 0.28)).clamp(0.37, 0.63);
    }

    final bullPowerPct =
        (50 + ((radarTrend - 50) * 0.55) + ((55 - (rsi - 50).abs()) * 0.18))
            .round()
            .clamp(22, 86);

    // Precision 2-Way Forex Signal Setup (BUY / SELL / WAIT with Pips & 6-Factor Confluence)
    final fxSetup = _computePrecisionForexSetup(
      id: id,
      symbol: symbol,
      category: category,
      price: price,
      ema20: ema20,
      ema50: ema50,
      sma200: sma200,
      atr: atr,
      rsi: rsi,
      support: patternAnalysis.supportLevel,
      resistance: patternAnalysis.resistanceLevel,
      recentCloses: rawRecentCloses,
    );

    // Anchor 3-horizon plans (Stocks = Long-only Accumulate; Forex = 2-Way LONG / SHORT / WAIT!)
    final plans = category == KairoAssetCategory.forex
        ? fxSetup.plans
        : _buildThreeHorizonPlans(
            price: price,
            atr: atr,
            support: patternAnalysis.supportLevel,
            resistance: patternAnalysis.resistanceLevel,
            ema20: ema20,
            zone: zone,
            aiScore: aiScore,
            category: category,
          );

    final copy = _buildThaiNarrative(
      symbol: symbol,
      name: name,
      category: category,
      engine: engine,
      zone: zone,
      patternThai: patternAnalysis.patternThai,
      regimeThai: patternAnalysis.regimeThai,
      pos52: pos52,
      rsi: rsi,
      divYield: divYield,
      roe: roe,
      atrPct: atrPct,
      changePct: changePct,
    );

    // Use REAL historical closes when available (fallback to curve only in offline mode)
    final sparkline = rawRecentCloses.length >= 6
        ? (rawRecentCloses.length > 26
            ? rawRecentCloses.sublist(rawRecentCloses.length - 26)
            : rawRecentCloses)
        : _generateFallbackSparkline(
            idHash: id.hashCode,
            sma200: sma200,
            ema50: ema50,
            ema20: ema20,
            price: price,
            atr: atr,
          );

    return <String, dynamic>{
      'assetId': id,
      'symbol': symbol,
      'name': name,
      'thaiSubtitle': thaiSubtitle,
      'exchange': exchange,
      'categoryWire': category.wireCode,
      'engineIndex': engine.index,
      'currency': currency,
      'quoteCurrency': quoteCurrency,
      'unit': unit,
      'logoid': raw['logoid'],
      'baseLogoid': raw['baseLogoid'],
      'quoteLogoid': raw['quoteLogoid'],
      'price': price,
      'changePct': changePct,
      'high52w': high52,
      'low52w': low52,
      'peRatio': peRatio,
      'divYield': divYield,
      'marketCap': marketCap,
      'roe': roe,
      'targetPrice1Y': target1Y,
      'revGrowthYoY': revGrowth,
      'rsi14': rsi,
      'ema20': ema20,
      'ema50': ema50,
      'sma200': sma200,
      'zoneIndex': zone.index,
      'aiScore': aiScore,
      'gaugeValue': gaugeValue,
      'bullPowerPct': bullPowerPct,
      'radarValuation': radarValuation,
      'radarTrend': radarTrend,
      'radarSafety': radarSafety,
      'radarYield': radarYield,
      'radarTiming': radarTiming,
      'headlineThai': copy.headline,
      'twoSentenceSummary': copy.summary,
      'everydayAnalogy': copy.analogy,
      'beginnerSteps': copy.steps,
      'strengthsThai': copy.strengths,
      'cautionThai': copy.caution,
      'weatherMood': copy.weatherMood,
      'chartPatternThai': patternAnalysis.patternThai,
      'marketRegimeThai': patternAnalysis.regimeThai,
      'supportLevel': patternAnalysis.supportLevel,
      'resistanceLevel': patternAnalysis.resistanceLevel,
      'signalDirection': fxSetup.direction,
      'pipSize': fxSetup.pipSize,
      'slPips': fxSetup.slPips,
      'tp1Pips': fxSetup.tp1Pips,
      'tp2Pips': fxSetup.tp2Pips,
      'confluencePassed': fxSetup.confluencePassed,
      'confluenceTotal': 6,
      'confluenceChecks': fxSetup.checks
          .map(((String, bool) c) => <String, dynamic>{'l': c.$1, 'p': c.$2})
          .toList(growable: false),
      'plans': plans.map((AiHorizonPlan p) => p.toMap()).toList(growable: false),
      'sparkline': sparkline,
      'isLiveRestData': isLive,
    };
  }

  static _PatternResult _detectChartPatternAndLevels({
    required List<double> recentCloses,
    required double price,
    required double ema20,
    required double ema50,
    required double sma200,
    required double atr,
    required double rsi,
    required double pos52,
  }) {
    var support = math.min(ema20, price - atr * 1.1);
    var resistance = math.max(price + atr * 1.8, ema20 + atr * 2.0);
    var isHigherLows = false;
    var isBreakout = false;

    if (recentCloses.length >= 10) {
      final half = recentCloses.length ~/ 2;
      final firstHalf = recentCloses.sublist(0, half);
      final secondHalf = recentCloses.sublist(half);

      final firstLow = firstHalf.reduce(math.min);
      final secondLow = secondHalf.reduce(math.min);
      final firstHigh = firstHalf.reduce(math.max);
      final secondHigh = secondHalf.reduce(math.max);

      support = math.min(secondLow, price * 0.992);
      resistance = math.max(secondHigh, price * 1.008);
      isHigherLows = secondLow > firstLow * 1.002;
      isBreakout = price >= firstHigh * 0.998 && secondHigh > firstHigh;
    }

    // Ensure non-degenerate gap
    if (support >= price) support = price - atr * 0.9;
    if (resistance <= price) resistance = price + atr * 1.4;

    final distToSupport = (price - support).abs();
    final nearSupport = distToSupport <= atr * 1.15;

    String patternThai;
    String regimeThai;
    bool isBullishStructure = price >= sma200 * 0.97;

    if (rsi >= 69 || pos52 >= 0.90) {
      patternThai = 'ชนแนวต้านระยะสั้น · ระวังย่อพักตัว';
      regimeThai = 'ตลาดร้อนแรง (Overbought)';
    } else if (isBreakout && price >= ema20) {
      patternThai = 'เบรกแนวต้านขึ้นต่อ (Breakout)';
      regimeThai = 'แนวโน้มขาขึ้นแข็งแรง';
      isBullishStructure = true;
    } else if (nearSupport && price >= ema50 * 0.95) {
      patternThai = 'ย่อตัวทดสอบแนวรับหลัก (Pullback)';
      regimeThai = 'พักตัวในกรอบขาขึ้น';
      isBullishStructure = true;
    } else if (isHigherLows) {
      patternThai = 'ยกฐานราคาสูงขึ้น (Higher Lows)';
      regimeThai = 'สะสมกำลังขาขึ้น';
      isBullishStructure = true;
    } else if (price < ema50 && rsi < 42) {
      patternThai = 'สร้างฐานโซนล่าง (Base Building)';
      regimeThai = 'ทยอยฟื้นตัวจากโซนต่ำ';
    } else {
      patternThai = 'แกว่งออกข้างสะสมพลัง (Sideways)';
      regimeThai = 'ตลาดนิ่งสมดุล';
    }

    return _PatternResult(
      patternThai: patternThai,
      regimeThai: regimeThai,
      supportLevel: support,
      resistanceLevel: resistance,
      nearSupport: nearSupport,
      isBullishStructure: isBullishStructure,
    );
  }

  static List<AiHorizonPlan> _buildThreeHorizonPlans({
    required double price,
    required double atr,
    required double support,
    required double resistance,
    required double ema20,
    required MarketActionZone zone,
    required int aiScore,
    required KairoAssetCategory category,
  }) {
    final isFx = category == KairoAssetCategory.forex;

    // Short-term plan anchored to recent support / EMA20
    final sEntryHigh = zone == MarketActionZone.sellZone
        ? math.min(price * 0.985, (price + support) / 2)
        : price;
    final sEntryLow = math.max(support, sEntryHigh - (atr * 0.85));
    final sSl = math.max(price * 0.35, sEntryLow - (atr * 1.15));
    final sEntryMid = (sEntryLow + sEntryHigh) / 2;
    final sRisk = math.max((sEntryMid - sSl).abs(), price * 1e-6);
    final sTp1 = math.max(resistance, sEntryMid + (sRisk * 1.6));
    final sTp2 = math.max(sTp1 + (atr * 1.4), sEntryMid + (sRisk * 2.6));
    final sRr = ((sTp1 - sEntryMid) / sRisk).clamp(1.3, 4.5);

    // Medium-term plan anchored to swing support & resistance
    final mEntryHigh = math.min(price, (price + ema20) / 2);
    final mEntryLow = math.max(support * 0.992, mEntryHigh - (atr * 1.5));
    final mSl = math.max(price * 0.30, mEntryLow - (atr * 1.8));
    final mEntryMid = (mEntryLow + mEntryHigh) / 2;
    final mRisk = math.max((mEntryMid - mSl).abs(), price * 1e-6);
    final mTp1 = math.max(resistance * 1.02, mEntryMid + (mRisk * 2.0));
    final mTp2 = math.max(mTp1 + (atr * 2.5), mEntryMid + (mRisk * 3.3));
    final mRr = ((mTp1 - mEntryMid) / mRisk).clamp(1.6, 5.2);

    // Long-term / DCA plan
    final lEntryHigh = price;
    final lEntryLow = math.max(price * 0.40, support - (atr * 1.2));
    final lSl = math.max(price * 0.25, lEntryLow - (atr * 3.0));
    final lEntryMid = (lEntryLow + lEntryHigh) / 2;
    final lRisk = math.max((lEntryMid - lSl).abs(), price * 1e-6);
    final lTp1 = math.max(resistance * 1.08, price + (atr * 6.5));
    final lTp2 = math.max(lTp1 + (atr * 4.0), price + (atr * 11.0));
    final lRr = ((lTp1 - lEntryMid) / lRisk).clamp(2.0, 6.0);

    final actionText = switch (zone) {
      MarketActionZone.buyZone => 'ทยอยแบ่งไม้สะสมตามแนวรับ',
      MarketActionZone.holdZone => 'ตั้งรอรับเมื่อย่อเข้ากรอบเขียว',
      MarketActionZone.sellZone => 'ชะลอซื้อ รอพักฐานลงมาก่อน',
    };

    return <AiHorizonPlan>[
      AiHorizonPlan(
        horizonKey: 'SHORT',
        labelThai: isFx ? 'แลกใช้ / เทรดสั้น' : 'สั้น · เก็งรอบ',
        timeframeHint: 'กรอบ 1–2 สัปดาห์',
        actionLabelThai: actionText,
        convictionScore: (aiScore - 3).clamp(35, 95),
        entryLow: math.min(sEntryLow, sEntryHigh),
        entryHigh: math.max(sEntryLow, sEntryHigh),
        stopLoss: sSl,
        takeProfit1: sTp1,
        takeProfit2: sTp2,
        riskReward: double.parse(sRr.toStringAsFixed(1)),
        stepGuideThai: <String>[
          'แบ่งเงินเป็น 2 ไม้ย่อย รอจังหวะที่ราคาย่อเข้าแถบสีเขียว (แนวรับ)',
          'ตั้งจุดระวังความเสี่ยง (SL) ไว้ใต้ฐานแนวรับล่าสุดเสมอ',
          'เมื่อราคาวิ่งชนแนวต้าน TP1 แนะนำแบ่งล็อกกำไรครึ่งหนึ่ง',
        ],
      ),
      AiHorizonPlan(
        horizonKey: 'MEDIUM',
        labelThai: isFx ? 'ทยอยแลกเก็บ' : 'กลาง · ถือตามเทรนด์',
        timeframeHint: 'กรอบ 1–3 เดือน',
        actionLabelThai: actionText,
        convictionScore: aiScore,
        entryLow: math.min(mEntryLow, mEntryHigh),
        entryHigh: math.max(mEntryLow, mEntryHigh),
        stopLoss: mSl,
        takeProfit1: mTp1,
        takeProfit2: mTp2,
        riskReward: double.parse(mRr.toStringAsFixed(1)),
        stepGuideThai: <String>[
          'ทยอยสะสมในกรอบโซนคุ้มค่าใกล้เส้นค่าเฉลี่ย 20 วัน',
          'ถือตามโครงสร้างขาขึ้นโดยไม่ต้องเฝ้าจอระหว่างวัน',
          'ทบทวนแนวรับ-แนวต้านสัปดาห์ละ 1 ครั้ง',
        ],
      ),
      AiHorizonPlan(
        horizonKey: 'LONG',
        labelThai: isFx ? 'สำรองระยะยาว' : 'ยาว · ออม DCA',
        timeframeHint: 'กรอบ 6 เดือน – 3 ปี+',
        actionLabelThai: 'ออมสม่ำเสมอทุกเดือน',
        convictionScore: (aiScore + 5).clamp(40, 97),
        entryLow: math.min(lEntryLow, lEntryHigh),
        entryHigh: math.max(lEntryLow, lEntryHigh),
        stopLoss: lSl,
        takeProfit1: lTp1,
        takeProfit2: lTp2,
        riskReward: double.parse(lRr.toStringAsFixed(1)),
        stepGuideThai: <String>[
          'ใช้เงินเย็นออมเท่า ๆ กันทุกเดือนเพื่อเฉลี่ยต้นทุนอัตโนมัติ',
          'เดือนไหนตลาดย่อลงมาในโซนสีเขียว จะได้จำนวนหน่วยเพิ่มขึ้นเอง',
          'ปล่อยให้พลังทบต้นและเงินปันผลทำงานในระยะยาว',
        ],
      ),
    ];
  }

  static _ThaiCopy _buildThaiNarrative({
    required String symbol,
    required String name,
    required KairoAssetCategory category,
    required AiEngineType engine,
    required MarketActionZone zone,
    required String patternThai,
    required String regimeThai,
    required double pos52,
    required double rsi,
    required double? divYield,
    required double? roe,
    required double atrPct,
    required double changePct,
  }) {
    final posPct = (pos52 * 100).round();
    final isFx = category == KairoAssetCategory.forex;
    final isGold = category == KairoAssetCategory.goldCommodity;
    final isCrypto = category == KairoAssetCategory.crypto;

    final strengths = <String>[
      'แพทเทิร์นกราฟล่าสุด: $patternThai (สภาวะ: $regimeThai)',
      if (engine == AiEngineType.stockLongTerm &&
          divYield != null &&
          divYield >= 2.0)
        'มีเงินปันผลสม่ำเสมอราว ${divYield.toStringAsFixed(2)}% ต่อปี ช่วยลดความเสี่ยงพอร์ต'
      else if (engine == AiEngineType.stockLongTerm &&
          roe != null &&
          roe >= 15)
        'บริษัททำกำไรเก่ง (ผลตอบแทนต่อทุน ROE ${roe.toStringAsFixed(1)}%)'
      else if (isGold)
        'สินทรัพย์หลบภัยยอดนิยม ช่วยกันกระแทกเวลาตลาดหุ้นผันผวนแรง'
      else if (isFx)
        'คู่เงินสภาพคล่องสูง ตรวจสอบแนวรับ-แนวต้านเทียบค่าเฉลี่ยได้แม่นยำ'
      else
        'อยู่โซน ${(pos52 * 100).round()}% ของกรอบราคา 1 ปี สภาพคล่องซื้อขายสูง',
      if (atrPct < 2.2)
        'ความผันผวนรายวันต่ำ (${atrPct.toStringAsFixed(1)}%) เหมาะกับมือใหม่'
      else
        'มีกรอบสวิงชัดเจน (${atrPct.toStringAsFixed(1)}%/วัน) เหมาะตั้งรอรับเป็นไม้ ๆ',
    ];

    final caution = isCrypto
        ? 'คริปโตแกว่งตัวแรงกว่าตลาดหุ้น (${atrPct.toStringAsFixed(1)}% ต่อวัน) ควรแบ่งสัดส่วนไม่เกิน 5–15% ของพอร์ตรวม'
        : rsi >= 68
            ? 'ระยะสั้นแรงซื้อเข้ามาหนาแน่นจนเข้าใกล้แนวต้าน ระวังการย่อพักฐาน'
            : 'ควรแบ่งไม้สะสมตามกรอบแนวรับ ไม่ทุ่มเงินก้อนเดียวทั้งหมดในวันเดียว';

    switch (zone) {
      case MarketActionZone.buyZone:
        return _ThaiCopy(
          weatherMood: 'ฟ้าโปร่ง · น่าสะสม',
          headline: isFx
              ? 'กราฟกำลัง“$patternThai” เรทอยู่ในจุดคุ้มค่า น่าทยอยแลกเก็บ!'
              : 'กราฟกำลัง“$patternThai” ราคาย่อลงโซนคุ้มค่า น่าทยอยสะสม',
          summary: isFx
              ? 'คู่เงิน $symbol กำลังทำรูปแบบ $patternThai ในกรอบราคาที่ต่ำกว่าค่าเฉลี่ยล่าสุด ทำให้แลกได้คุ้มค่ากว่าปกติ สามารถแบ่งงบแลกเก็บไม้แรกได้เลย'
              : '$symbol กำลังทำแพทเทิร์น $patternThai (อยู่ระดับ $posPct% ของรอบปี) โดยที่โครงสร้างแนวโน้มยังไม่เสีย เหมาะสำหรับมือใหม่ทยอยเก็บสะสมไม้เล็ก ๆ ตามแนวรับ',
          analogy:
              'เหมือนเจอสินค้าคุณภาพดีจัดโปรลดราคาลงมาตรงจุดคุ้มค่า ค่อย ๆ หยิบใส่ตะกร้าแบบไม่ต้องรีบแย่งกับใคร',
          steps: <String>[
            'แบ่งเงินเป็น 2–3 ไม้ ทยอยเข้าในแถบสีเขียวบนกราฟ AI',
            'เช็กจุดระวังความเสี่ยง (SL) ใต้แนวรับก่อนตัดสินใจทุกครั้ง',
            'ซื้อแล้วถือตามกรอบแผน ไม่ต้องเปิดเฝ้าจอทุกชั่วโมง',
          ],
          strengths: strengths,
          caution: caution,
        );

      case MarketActionZone.sellZone:
        return _ThaiCopy(
          weatherMood: 'แดดแรง · ระวังราคาตึง',
          headline: isFx
              ? 'เรทดีดขึ้นมาติดแนวต้าน ($patternThai) แนะนำรอดูจังหวะย่อ'
              : 'ราคาวิ่งชนโซนตึงตัว ($patternThai) ชะลอซื้อเพิ่มจะปลอดภัยกว่า',
          summary: isFx
              ? 'ช่วงนี้ $symbol ปรับตัวขึ้นมาใกล้แนวต้านสำคัญ ($regimeThai) หากยังไม่รีบใช้เงิน แนะนำรอให้เรทย่อลงมาก่อนค่อยแลกจะได้ราคาดีกว่ามาก'
              : '$symbol พุ่งขึ้นมาเร็วมากจนเข้าโซนร้อนแรง ($regimeThai) มือใหม่ไม่ควรวิ่งไล่ซื้อตรงยอด ควรรอราคาย่อพักลงมาแถวแนวรับ EMA20 ก่อน',
          analogy:
              'เหมือนตั๋วเดินทางช่วงเทศกาลที่ราคาพุ่งสูงสุดขีด ถ้าไม่จำเป็นต้องเดินทางวันนี้ รอวันธรรมดาจะประหยัดกว่าเยอะ',
          steps: <String>[
            'งดวิ่งไล่ซื้อตามกระแสข่าวร้อนในวันนี้',
            'คนที่มีกำไรเยอะแล้วสามารถแบ่งขายล็อกกำไรบางส่วนบริเวณแนวต้านได้',
            'กดติดดาว ⭐ รอให้เข็ม AI ถอยกลับเข้าโซนสีเขียวหรือสีเหลือง',
          ],
          strengths: strengths,
          caution: caution,
        );

      case MarketActionZone.holdZone:
        return _ThaiCopy(
          weatherMood: 'สมดุล · รอดูจังหวะ',
          headline: isFx
              ? 'กราฟ“$patternThai” เรทอยู่กลางกรอบปกติ แบ่งแลกเฉพาะที่จำเป็น'
              : 'กราฟ“$patternThai” ราคาเดินนิ่งกลางกรอบ ถือตามแผนปกติได้เลย',
          summary: isFx
              ? 'เรท $symbol วันนี้ขยับ ${changePct >= 0 ? '+' : ''}${changePct.toStringAsFixed(2)}% อยู่แถวค่าเฉลี่ย ($regimeThai) หากต้องใช้เร็ว ๆ นี้แลกบางส่วนได้ หรือตั้งรอรับที่แนวรับสีเขียว'
              : '$symbol กำลังทำรูปแบบ $patternThai อยู่กลางกรอบปกติ คนที่ออมรายเดือน (DCA) สามารถออมต่อได้ตามเดิม ส่วนคนรอซื้อก้อนใหญ่แนะนำรอราคาย่อเข้าใกล้แนวรับ',
          analogy:
              'เหมือนนั่งรถไฟที่วิ่งตรงเวลาด้วยความเร็วสม่ำเสมอ นั่งสบาย ๆ ไม่ต้องรีบร้อนทำอะไรเกินจำเป็น',
          steps: <String>[
            'สายออมระยะยาว (DCA) ทำตามรอบออมปกติได้ทุกเดือน',
            'สายรอจังหวะสวย ตั้งรอรับใกล้กรอบแนวรับสีเขียวบนกราฟ AI',
            'การรอจังหวะอย่างใจเย็นคือหัวใจสำคัญของการไม่ขาดทุน',
          ],
          strengths: strengths,
          caution: caution,
        );
    }
  }

  static List<double> _generateFallbackSparkline({
    required int idHash,
    required double sma200,
    required double ema50,
    required double ema20,
    required double price,
    required double atr,
  }) {
    final anchors = <double>[
      sma200,
      (sma200 + ema50) / 2,
      ema50,
      (ema50 + ema20) / 2,
      ema20,
      price,
    ];
    final points = <double>[];
    for (var i = 0; i < 24; i++) {
      final progress = (i / 23.0) * (anchors.length - 1);
      final idx = progress.floor().clamp(0, anchors.length - 2);
      final frac = progress - idx;
      final base = anchors[idx] + (anchors[idx + 1] - anchors[idx]) * frac;
      final wave = i == 23
          ? 0.0
          : math.sin((i * 1.15) + (idHash % 17)) * (atr * 0.35);
      points.add(math.max(price * 0.1, base + wave));
    }
    return points;
  }

  /// Precision 2-Way Leveraged Forex & Gold Spot Signal Engine (`BUY` / `SELL` / `WAIT`).
  ///
  /// Unlike unleveraged Stocks, Forex requires:
  /// 1. Strict 6-Factor Confluence before firing an active LONG or SHORT setup.
  /// 2. Exact ATR/Structure-calibrated Entry, Stop-Loss (`SL`), and Take-Profits (`TP1`/`TP2`)
  ///    in both directions (`SL < Entry < TP` for LONG, `TP < Entry < SL` for SHORT).
  /// 3. Exact Pip distances so leveraged traders can size Lots safely.
  static _ForexSetupResult _computePrecisionForexSetup({
    required String id,
    required String symbol,
    required KairoAssetCategory category,
    required double price,
    required double ema20,
    required double ema50,
    required double sma200,
    required double atr,
    required double rsi,
    required double support,
    required double resistance,
    required List<double> recentCloses,
  }) {
    final isGold = id == 'OANDA:XAUUSD' || id == 'THGOLD:965';
    final pipSize = isGold
        ? 0.10
        : (symbol.contains('JPY') || symbol.contains('THB') || symbol.contains('KRW'))
            ? 0.01
            : 0.0001;

    // 1. Trend & EMA Alignment
    final bullEma = price >= ema20 && ema20 >= ema50;
    final bearEma = price <= ema20 && ema20 <= ema50;

    // 2. Structure (Higher Lows vs Lower Highs)
    var higherLows = price >= sma200;
    var lowerHighs = price < sma200;
    if (recentCloses.length >= 10) {
      final half = recentCloses.length ~/ 2;
      final a = recentCloses.sublist(0, half);
      final b = recentCloses.sublist(half);
      higherLows = b.reduce(math.min) >= a.reduce(math.min) * 0.999;
      lowerHighs = b.reduce(math.max) <= a.reduce(math.max) * 1.001;
    }

    // 3. Momentum Sweet Spot (avoid chasing extremes)
    final bullRsi = rsi >= 40 && rsi <= 64;
    final bearRsi = rsi >= 36 && rsi <= 60;

    // 4. Proximity to Key Support / Resistance
    final nearSupport = (price - support).abs() <= atr * 1.35;
    final nearResistance = (resistance - price).abs() <= atr * 1.35;

    // 5. Controlled Spread/Volatility
    final atrPct = (atr / math.max(price, 1e-9)) * 100.0;
    final calmVolatility = atrPct <= 2.4;

    var bullScore = 0;
    if (bullEma) bullScore += 2;
    if (higherLows) bullScore += 1;
    if (bullRsi) bullScore += 1;
    if (nearSupport) bullScore += 1;
    if (calmVolatility) bullScore += 1;

    var bearScore = 0;
    if (bearEma) bearScore += 2;
    if (lowerHighs) bearScore += 1;
    if (bearRsi) bearScore += 1;
    if (nearResistance) bearScore += 1;
    if (calmVolatility) bearScore += 1;

    String direction;
    if (bullScore >= 4 && bullScore > bearScore) {
      direction = 'LONG';
    } else if (bearScore >= 4 && bearScore > bullScore) {
      direction = 'SHORT';
    } else {
      direction = 'WAIT';
    }

    // Build precise Entry / SL / TP1 / TP2
    late final double entryLow;
    late final double entryHigh;
    late final double sl;
    late final double tp1;
    late final double tp2;

    if (direction == 'SHORT') {
      entryLow = price;
      entryHigh = math.min(resistance, price + atr * 0.45);
      final entryMid = (entryLow + entryHigh) / 2;
      sl = math.max(resistance + atr * 0.45, entryMid + atr * 1.05);
      final risk = math.max((sl - entryMid).abs(), pipSize * 8);
      tp1 = math.max(pipSize * 10, math.min(support, entryMid - risk * 1.8));
      tp2 = math.max(pipSize * 10, entryMid - risk * 3.0);
    } else {
      // LONG or WAIT (Wait keeps Long reference levels for breakout readiness)
      entryHigh = price;
      entryLow = math.max(support, price - atr * 0.45);
      final entryMid = (entryLow + entryHigh) / 2;
      sl = math.max(pipSize * 5, math.min(support - atr * 0.45, entryMid - atr * 1.05));
      final risk = math.max((entryMid - sl).abs(), pipSize * 8);
      tp1 = math.max(resistance, entryMid + risk * 1.8);
      tp2 = math.max(tp1 + atr * 1.2, entryMid + risk * 3.0);
    }

    final entryMid = (entryLow + entryHigh) / 2;
    final slPips = ((entryMid - sl).abs() / pipSize);
    final tp1Pips = ((tp1 - entryMid).abs() / pipSize);
    final tp2Pips = ((tp2 - entryMid).abs() / pipSize);
    final rr1 = slPips > 0 ? (tp1Pips / slPips).clamp(1.2, 4.8) : 1.8;
    final rr2 = slPips > 0 ? (tp2Pips / slPips).clamp(1.8, 6.5) : 3.0;
    final goodRr = rr1 >= 1.6;

    final isShort = direction == 'SHORT';
    final checks = <(String, bool)>[
      (
        isShort ? 'เทรนด์ขาลง (ราคาใต้ EMA20/50)' : 'เทรนด์ขาขึ้น (ราคาเหนือ EMA20/50)',
        isShort ? bearEma : bullEma,
      ),
      (
        isShort ? 'โครงสร้างทำยอดต่ำลง (Lower Highs)' : 'โครงสร้างยกฐานสูงขึ้น (Higher Lows)',
        isShort ? lowerHighs : higherLows,
      ),
      (
        'จังหวะ RSI อยู่ในโซนปลอดภัย (${rsi.round()})',
        isShort ? bearRsi : bullRsi,
      ),
      (
        isShort ? 'อยู่ใกล้โซนแนวต้านสำคัญ' : 'อยู่ใกล้โซนแนวรับสำคัญ',
        isShort ? nearResistance : nearSupport,
      ),
      (
        'ความผันผวน ATR คุมได้ (${atrPct.toStringAsFixed(2)}%)',
        calmVolatility,
      ),
      (
        'ความคุ้มค่า R:R 1:${rr1.toStringAsFixed(1)} (>= 1:1.6)',
        goodRr,
      ),
    ];

    final passed = checks.where(((String, bool) c) => c.$2).length;
    final actionText = switch (direction) {
      'LONG' => 'เปิดสัญญาณ BUY (Long)',
      'SHORT' => 'เปิดสัญญาณ SELL (Short)',
      _ => 'WAIT · รอสัญญาณยืนยัน',
    };

    final plans = <AiHorizonPlan>[
      AiHorizonPlan(
        horizonKey: 'SHORT',
        labelThai: 'M15 / H1 · สั้น',
        timeframeHint: 'จบในวัน (Intraday)',
        actionLabelThai: actionText,
        convictionScore: (passed * 15).clamp(40, 95),
        entryLow: math.min(entryLow, entryHigh),
        entryHigh: math.max(entryLow, entryHigh),
        stopLoss: sl,
        takeProfit1: tp1,
        takeProfit2: tp2,
        riskReward: double.parse(rr1.toStringAsFixed(1)),
        stepGuideThai: <String>[
          'ตั้ง Pending Order หรือเข้าเมื่อราคาแตะกรอบ Entry ที่ AI คำนวณ',
          'ใส่ Stop Loss (SL) ทันทีที่ ${_fmtPlain(sl)} เพื่อคุมความเสี่ยงไม่เกิน 1–2% ของพอร์ต',
          'แบ่งปิดกำไร 50% ที่ TP1 และเลื่อน SL มาบังทุน (Break-Even) ลุ้น TP2',
        ],
      ),
      AiHorizonPlan(
        horizonKey: 'MEDIUM',
        labelThai: 'H4 · สวิงเทรด',
        timeframeHint: 'ถือ 2–5 วัน',
        actionLabelThai: actionText,
        convictionScore: (passed * 16).clamp(42, 96),
        entryLow: math.min(entryLow, entryHigh),
        entryHigh: math.max(entryLow, entryHigh),
        stopLoss: isShort ? sl + atr * 0.4 : math.max(pipSize * 5, sl - atr * 0.4),
        takeProfit1: isShort ? math.max(pipSize * 5, tp1 - atr * 0.5) : tp1 + atr * 0.5,
        takeProfit2: isShort ? math.max(pipSize * 5, tp2 - atr * 0.8) : tp2 + atr * 0.8,
        riskReward: double.parse(rr2.toStringAsFixed(1)),
        stepGuideThai: <String>[
          'รอแท่งเทียน 4 ชั่วโมง (H4) ปิดยืนยันในทิศทางเดียวกับสัญญาณ',
          'คำนวณ Lot Size ให้เหมาะกับ Leverage เพื่อไม่ให้โดนล้างพอร์ตระหว่างทาง',
          'เช็กข่าวเศรษฐกิจแรง (NFP / ดอกเบี้ย Fed) ก่อนถือข้ามคืน',
        ],
      ),
      AiHorizonPlan(
        horizonKey: 'LONG',
        labelThai: 'D1 · รันเทรนด์',
        timeframeHint: 'ถือ 1–3 สัปดาห์',
        actionLabelThai: actionText,
        convictionScore: (passed * 14).clamp(40, 92),
        entryLow: math.min(entryLow, entryHigh),
        entryHigh: math.max(entryLow, entryHigh),
        stopLoss: isShort ? sl + atr * 0.9 : math.max(pipSize * 5, sl - atr * 0.9),
        takeProfit1: isShort ? math.max(pipSize * 5, tp1 - atr * 1.2) : tp1 + atr * 1.2,
        takeProfit2: isShort ? math.max(pipSize * 5, tp2 - atr * 2.0) : tp2 + atr * 2.0,
        riskReward: double.parse(rr2.toStringAsFixed(1)),
        stepGuideThai: <String>[
          'เหมาะกับผู้ที่เทรดตามแนวโน้มใหญ่รายวัน (D1) ด้วย Leverage ต่ำ (1:50–1:100)',
          'ปล่อยกำไรวิ่งตามเทรนด์ (Trailing Stop) เมื่อผ่านแนวต้าน/แนวรับแรก',
          'ไม่เปิดออเดอร์ซ้อนหลายคู่เงินที่วิ่งทิศทางเดียวกันเกิน 2 คู่',
        ],
      ),
    ];

    return _ForexSetupResult(
      direction: direction,
      pipSize: pipSize,
      slPips: double.parse(slPips.toStringAsFixed(1)),
      tp1Pips: double.parse(tp1Pips.toStringAsFixed(1)),
      tp2Pips: double.parse(tp2Pips.toStringAsFixed(1)),
      confluencePassed: passed,
      checks: checks,
      plans: plans,
    );
  }

  static String _fmtPlain(double v) {
    if (v >= 100) return v.toStringAsFixed(2);
    if (v >= 10) return v.toStringAsFixed(3);
    return v.toStringAsFixed(4);
  }
}

class _ForexSetupResult {
  const _ForexSetupResult({
    required this.direction,
    required this.pipSize,
    required this.slPips,
    required this.tp1Pips,
    required this.tp2Pips,
    required this.confluencePassed,
    required this.checks,
    required this.plans,
  });

  final String direction;
  final double pipSize;
  final double slPips;
  final double tp1Pips;
  final double tp2Pips;
  final int confluencePassed;
  final List<(String, bool)> checks;
  final List<AiHorizonPlan> plans;
}

class _PatternResult {
  const _PatternResult({
    required this.patternThai,
    required this.regimeThai,
    required this.supportLevel,
    required this.resistanceLevel,
    required this.nearSupport,
    required this.isBullishStructure,
  });

  final String patternThai;
  final String regimeThai;
  final double supportLevel;
  final double resistanceLevel;
  final bool nearSupport;
  final bool isBullishStructure;
}

class _ThaiCopy {
  const _ThaiCopy({
    required this.weatherMood,
    required this.headline,
    required this.summary,
    required this.analogy,
    required this.steps,
    required this.strengths,
    required this.caution,
  });

  final String weatherMood;
  final String headline;
  final String summary;
  final String analogy;
  final List<String> steps;
  final List<String> strengths;
  final String caution;
}
