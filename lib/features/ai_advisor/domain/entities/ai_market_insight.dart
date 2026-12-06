import 'ai_engine_type.dart';

/// Easy-to-understand 3-zone action verdict in friendly Thai.
enum MarketActionZone {
  buyZone(
    label: 'โซนน่าสะสม',
    friendlyState: 'ราคาคุ้มค่า น่าทยอยเก็บ',
    shortHint: 'จังหวะดี น่าสะสม',
  ),
  holdZone(
    label: 'ถือ / รอดูจังหวะ',
    friendlyState: 'ราคากลางกรอบ ไม่ต้องรีบ',
    shortHint: 'รอดูอย่างใจเย็น',
  ),
  sellZone(
    label: 'ระวังราคาตึง',
    friendlyState: 'ราคาพุ่งแรง ระวังดอย/แบ่งขาย',
    shortHint: 'ชะลอซื้อเพิ่ม',
  );

  const MarketActionZone({
    required this.label,
    required this.friendlyState,
    required this.shortHint,
  });

  final String label;
  final String friendlyState;
  final String shortHint;
}

/// Multi-horizon AI Trade / Investment Plan (Short, Medium, Long/DCA).
class AiHorizonPlan {
  const AiHorizonPlan({
    required this.horizonKey,
    required this.labelThai,
    required this.timeframeHint,
    required this.actionLabelThai,
    required this.convictionScore,
    required this.entryLow,
    required this.entryHigh,
    required this.stopLoss,
    required this.takeProfit1,
    required this.takeProfit2,
    required this.riskReward,
    required this.stepGuideThai,
  });

  final String horizonKey; // SHORT | MEDIUM | LONG
  final String labelThai;
  final String timeframeHint;
  final String actionLabelThai;
  final int convictionScore;
  final double entryLow;
  final double entryHigh;
  final double stopLoss;
  final double takeProfit1;
  final double takeProfit2;
  final double riskReward;
  final List<String> stepGuideThai;

  Map<String, dynamic> toMap() => <String, dynamic>{
        'k': horizonKey,
        'lt': labelThai,
        'tf': timeframeHint,
        'act': actionLabelThai,
        'cs': convictionScore,
        'el': entryLow,
        'eh': entryHigh,
        'sl': stopLoss,
        'tp1': takeProfit1,
        'tp2': takeProfit2,
        'rr': riskReward,
        'steps': stepGuideThai,
      };

  factory AiHorizonPlan.fromMap(Map<String, dynamic> map) {
    return AiHorizonPlan(
      horizonKey: map['k'] as String,
      labelThai: map['lt'] as String,
      timeframeHint: map['tf'] as String,
      actionLabelThai: map['act'] as String,
      convictionScore: (map['cs'] as num).toInt(),
      entryLow: (map['el'] as num).toDouble(),
      entryHigh: (map['eh'] as num).toDouble(),
      stopLoss: (map['sl'] as num).toDouble(),
      takeProfit1: (map['tp1'] as num).toDouble(),
      takeProfit2: (map['tp2'] as num).toDouble(),
      riskReward: (map['rr'] as num).toDouble(),
      stepGuideThai: (map['steps'] as List<dynamic>).cast<String>(),
    );
  }
}

/// Complete Thai AI Market Insight + Visual Graphics Data for every asset in Kairo.
class AiMarketInsight {
  const AiMarketInsight({
    required this.assetId,
    required this.symbol,
    required this.name,
    required this.thaiSubtitle,
    required this.exchange,
    required this.category,
    required this.engineType,
    required this.currency,
    this.quoteCurrency,
    required this.unit,
    required this.logoid,
    required this.baseLogoid,
    required this.quoteLogoid,
    required this.price,
    required this.changePct,
    required this.high52w,
    required this.low52w,
    required this.peRatio,
    required this.divYield,
    required this.marketCap,
    required this.roe,
    required this.targetPrice1Y,
    required this.revGrowthYoY,
    required this.rsi14,
    required this.ema20,
    required this.ema50,
    required this.sma200,
    required this.zone,
    required this.aiScore,
    required this.gaugeValue,
    required this.bullPowerPct,
    required this.radarValuation,
    required this.radarTrend,
    required this.radarSafety,
    required this.radarYield,
    required this.radarTiming,
    required this.headlineThai,
    required this.twoSentenceSummary,
    required this.everydayAnalogy,
    required this.beginnerSteps,
    required this.strengthsThai,
    required this.cautionThai,
    required this.weatherMood,
    required this.chartPatternThai,
    required this.marketRegimeThai,
    required this.supportLevel,
    required this.resistanceLevel,
    this.signalDirection = 'LONG',
    this.pipSize = 0.01,
    this.slPips = 0.0,
    this.tp1Pips = 0.0,
    this.tp2Pips = 0.0,
    this.confluencePassed = 4,
    this.confluenceTotal = 6,
    this.confluenceChecks = const <(String, bool)>[],
    required this.plans,
    required this.sparkline,
    required this.inferenceLatencyMs,
    required this.isLiveRestData,
  });

  final String assetId;
  final String symbol;
  final String name;
  final String thaiSubtitle;
  final String exchange;
  final KairoAssetCategory category;
  final AiEngineType engineType;
  final String currency; // 'USD' | 'THB'
  final String? quoteCurrency;
  final int unit;
  final String? logoid;
  final String? baseLogoid;
  final String? quoteLogoid;

  final double price;
  final double changePct;
  final double high52w;
  final double low52w;
  final double? peRatio;
  final double? divYield;
  final double? marketCap;
  final double? roe;
  final double? targetPrice1Y;
  final double? revGrowthYoY;
  final double rsi14;
  final double ema20;
  final double ema50;
  final double sma200;

  final MarketActionZone zone;
  final int aiScore; // 0..100
  final double gaugeValue; // 0.0..1.0
  final int bullPowerPct; // 0..100 (แรงซื้อ vs แรงขาย)

  // 5-Axis Radar Scores (0..100)
  final int radarValuation; // ความคุ้มค่าราคา
  final int radarTrend; // แนวโน้มขาขึ้น
  final int radarSafety; // ความนิ่งปลอดภัย
  final int radarYield; // ปันผล/ผลตอบแทนคาดหวัง
  final int radarTiming; // จังหวะเข้าสะสม

  final String headlineThai;
  final String twoSentenceSummary;
  final String everydayAnalogy;
  final List<String> beginnerSteps;
  final List<String> strengthsThai;
  final String cautionThai;
  final String weatherMood;
  final String chartPatternThai;
  final String marketRegimeThai;
  final double supportLevel;
  final double resistanceLevel;

  // Precision Forex 2-Way Signal Fields (BUY / SELL / WAIT with Pips & Confluence)
  final String signalDirection; // 'LONG' | 'SHORT' | 'WAIT'
  final double pipSize;
  final double slPips;
  final double tp1Pips;
  final double tp2Pips;
  final int confluencePassed;
  final int confluenceTotal;
  final List<(String label, bool passed)> confluenceChecks;

  final List<AiHorizonPlan> plans; // [SHORT, MEDIUM, LONG]
  final List<double> sparkline;
  final int inferenceLatencyMs;
  final bool isLiveRestData;

  AiHorizonPlan get defaultPlan => plans.length > 1 ? plans[1] : plans.first;

  double get position52w {
    final span = high52w - low52w;
    if (span <= 0) return 0.5;
    return ((price - low52w) / span).clamp(0.0, 1.0);
  }
}
