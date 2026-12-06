import '../../features/ai_advisor/domain/entities/ai_engine_type.dart';
import '../../features/ai_advisor/domain/entities/ai_market_insight.dart';
import 'ai_isolate_runner_io.dart'
    if (dart.library.js_interop) 'ai_isolate_runner_web.dart';

/// Clean Architecture boundary managing Kairo's off-main-thread Dual AI Worker.
///
/// Dispatches the entire multi-market universe batch (300+ assets across 7 markets)
/// to a dedicated background `Isolate` (`Isolate.spawn`) so Flutter stays locked
/// at 60/120fps with zero jank.
class AiIsolateHost {
  AiIsolateHost() : _runner = PlatformAiIsolateRunner();

  final PlatformAiIsolateRunner _runner;

  bool get runsOnDedicatedNativeIsolate => _runner.isDedicatedIsolate;

  Future<List<AiMarketInsight>> analyzeUniverseBatchOffThread({
    required List<Map<String, dynamic>> rawItems,
    required bool isLiveRestData,
  }) async {
    if (rawItems.isEmpty) return const <AiMarketInsight>[];

    final response = await _runner.executeInference(<String, dynamic>{
      'items': rawItems,
      'isLiveRestData': isLiveRestData,
    });

    final totalLatencyMs = (response['totalLatencyMs'] as num?)?.toInt() ?? 8;
    final list = (response['results'] as List<dynamic>)
        .cast<Map<dynamic, dynamic>>();

    return list.map((Map<dynamic, dynamic> rawMap) {
      final m = rawMap.cast<String, dynamic>();
      final plansRaw = (m['plans'] as List<dynamic>)
          .map((dynamic p) =>
              AiHorizonPlan.fromMap((p as Map<dynamic, dynamic>).cast<String, dynamic>()))
          .toList(growable: false);
      final sparkRaw = (m['sparkline'] as List<dynamic>)
          .map((dynamic v) => (v as num).toDouble())
          .toList(growable: false);

      final checksRaw = (m['confluenceChecks'] as List<dynamic>? ?? const <dynamic>[])
          .map((dynamic row) {
            final r = row as Map<dynamic, dynamic>;
            return (r['l'] as String, r['p'] as bool);
          })
          .toList(growable: false);

      return AiMarketInsight(
        assetId: m['assetId'] as String,
        symbol: m['symbol'] as String,
        name: m['name'] as String,
        thaiSubtitle: m['thaiSubtitle'] as String,
        exchange: m['exchange'] as String,
        category: KairoAssetCategory.fromWire(m['categoryWire'] as String),
        engineType: AiEngineType.values[(m['engineIndex'] as num).toInt()],
        currency: m['currency'] as String,
        quoteCurrency: m['quoteCurrency'] as String?,
        unit: (m['unit'] as num).toInt(),
        logoid: m['logoid'] as String?,
        baseLogoid: m['baseLogoid'] as String?,
        quoteLogoid: m['quoteLogoid'] as String?,
        price: (m['price'] as num).toDouble(),
        changePct: (m['changePct'] as num).toDouble(),
        high52w: (m['high52w'] as num).toDouble(),
        low52w: (m['low52w'] as num).toDouble(),
        peRatio: (m['peRatio'] as num?)?.toDouble(),
        divYield: (m['divYield'] as num?)?.toDouble(),
        marketCap: (m['marketCap'] as num?)?.toDouble(),
        roe: (m['roe'] as num?)?.toDouble(),
        targetPrice1Y: (m['targetPrice1Y'] as num?)?.toDouble(),
        revGrowthYoY: (m['revGrowthYoY'] as num?)?.toDouble(),
        rsi14: (m['rsi14'] as num).toDouble(),
        ema20: (m['ema20'] as num).toDouble(),
        ema50: (m['ema50'] as num).toDouble(),
        sma200: (m['sma200'] as num).toDouble(),
        zone: MarketActionZone.values[(m['zoneIndex'] as num).toInt()],
        aiScore: (m['aiScore'] as num).toInt(),
        gaugeValue: (m['gaugeValue'] as num).toDouble(),
        bullPowerPct: (m['bullPowerPct'] as num).toInt(),
        radarValuation: (m['radarValuation'] as num).toInt(),
        radarTrend: (m['radarTrend'] as num).toInt(),
        radarSafety: (m['radarSafety'] as num).toInt(),
        radarYield: (m['radarYield'] as num).toInt(),
        radarTiming: (m['radarTiming'] as num).toInt(),
        headlineThai: m['headlineThai'] as String,
        twoSentenceSummary: m['twoSentenceSummary'] as String,
        everydayAnalogy: m['everydayAnalogy'] as String,
        beginnerSteps:
            (m['beginnerSteps'] as List<dynamic>).cast<String>(),
        strengthsThai:
            (m['strengthsThai'] as List<dynamic>).cast<String>(),
        cautionThai: m['cautionThai'] as String,
        weatherMood: m['weatherMood'] as String,
        chartPatternThai: m['chartPatternThai'] as String,
        marketRegimeThai: m['marketRegimeThai'] as String,
        supportLevel: (m['supportLevel'] as num).toDouble(),
        resistanceLevel: (m['resistanceLevel'] as num).toDouble(),
        signalDirection: (m['signalDirection'] as String?) ?? 'LONG',
        pipSize: ((m['pipSize'] as num?) ?? 0.01).toDouble(),
        slPips: ((m['slPips'] as num?) ?? 0.0).toDouble(),
        tp1Pips: ((m['tp1Pips'] as num?) ?? 0.0).toDouble(),
        tp2Pips: ((m['tp2Pips'] as num?) ?? 0.0).toDouble(),
        confluencePassed: (m['confluencePassed'] as num?)?.toInt() ?? 4,
        confluenceTotal: (m['confluenceTotal'] as num?)?.toInt() ?? 6,
        confluenceChecks: checksRaw,
        plans: plansRaw,
        sparkline: sparkRaw,
        inferenceLatencyMs: totalLatencyMs,
        isLiveRestData: m['isLiveRestData'] as bool,
      );
    }).toList(growable: false);
  }

  void dispose() => _runner.dispose();
}
