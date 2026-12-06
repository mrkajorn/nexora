import '../../domain/entities/chart_ai_analysis.dart';
import '../../domain/entities/ohlcv_candle.dart';

class KairoTvChartConfig {
  const KairoTvChartConfig({
    required this.assetId,
    required this.category,
    required this.tf,
    required this.symbol,
    required this.candles,
    required this.analysis,
    required this.entryMid,
    required this.stopLoss,
    required this.tp1,
    required this.tp2,
    required this.decimals,
    required this.isDark,
    required this.showCandles,
    required this.showEma,
    required this.showSupportResistance,
    required this.showTrendline,
    required this.showTradePlan,
    required this.showVolume,
    this.showDemandSupply = false,
    this.showFvg = false,
    this.showOrderBlock = false,
    this.showFibo = true,
    this.showBollinger = false,
    this.showVwap = false,
    this.showSupertrend = false,
    this.showPivots = false,
  });

  final String assetId;
  final String category;
  final String tf;
  final String symbol;
  final List<OhlcvCandle> candles;
  final ChartAiAnalysis analysis;
  final double entryMid;
  final double stopLoss;
  final double tp1;
  final double tp2;
  final int decimals;
  final bool isDark;
  final bool showCandles;
  final bool showEma;
  final bool showSupportResistance;
  final bool showTrendline;
  final bool showTradePlan;
  final bool showVolume;
  final bool showDemandSupply;
  final bool showFvg;
  final bool showOrderBlock;
  final bool showFibo;
  final bool showBollinger;
  final bool showVwap;
  final bool showSupertrend;
  final bool showPivots;

  Map<String, dynamic> toJson() {
    final candleMaps = <Map<String, dynamic>>[];
    for (int i = 0; i < candles.length; i++) {
      final c = candles[i];
      candleMaps.add(<String, dynamic>{
        't': (c.timestampMs / 1000).round(),
        'o': c.open,
        'h': c.high,
        'l': c.low,
        'c': c.close,
        'v': c.volume,
        if (i < analysis.ema20.length && analysis.ema20[i] != null)
          'e20': analysis.ema20[i],
        if (i < analysis.ema50.length && analysis.ema50[i] != null)
          'e50': analysis.ema50[i],
        if (i < analysis.ema200.length && analysis.ema200[i] != null)
          'e200': analysis.ema200[i],
      });
    }

    return <String, dynamic>{
      'assetId': assetId,
      'category': category,
      'tf': tf,
      'symbol': symbol,
      'isDark': isDark,
      'decimals': decimals,
      'showCandles': showCandles,
      'showEma': showEma,
      'showSupportResistance': showSupportResistance,
      'showTrendline': showTrendline,
      'showTradePlan': showTradePlan,
      'showVolume': showVolume,
      'showDemandSupply': showDemandSupply,
      'showFvg': showFvg,
      'showOrderBlock': showOrderBlock,
      'showFibo': showFibo,
      'showBollinger': showBollinger,
      'showVwap': showVwap,
      'showSupertrend': showSupertrend,
      'showPivots': showPivots,
      'fib382': analysis.fib382,
      'fib500': analysis.fib500,
      'fib618': analysis.fib618,
      'fib786': analysis.fib786,
      if (analysis.demandZone != null) 'demandZone': analysis.demandZone!.toJson(),
      if (analysis.supplyZone != null) 'supplyZone': analysis.supplyZone!.toJson(),
      if (analysis.fvgZone != null) 'fvgZone': analysis.fvgZone!.toJson(),
      if (analysis.orderBlockZone != null)
        'orderBlockZone': analysis.orderBlockZone!.toJson(),
      'support1': analysis.support1,
      'resistance1': analysis.resistance1,
      'entryMid': entryMid,
      'stopLoss': stopLoss,
      'tp1': tp1,
      'tp2': tp2,
      'trendline': analysis.trendline
          .map((TrendlineAnchor a) => <String, dynamic>{
                't': a.timeSec,
                'p': a.price,
              })
          .toList(growable: false),
      'candles': candleMaps,
    };
  }
}
