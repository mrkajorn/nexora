import '../entities/ai_market_insight.dart';
import '../entities/ohlcv_candle.dart';

class UniverseBundle {
  const UniverseBundle({
    required this.insights,
    required this.usdThbRate,
    required this.xauUsdSpot,
    required this.isLiveRestData,
  });

  final List<AiMarketInsight> insights;
  final double usdThbRate;
  final double xauUsdSpot;
  final bool isLiveRestData;
}

class AssetNewsItem {
  const AssetNewsItem({
    required this.title,
    required this.publisher,
    required this.publishedTs,
  });

  final String title;
  final String publisher;
  final int publishedTs;
}

class AssetLiveDetail {
  const AssetLiveDetail({
    required this.isLive,
    required this.livePrice,
    required this.openPrice,
    required this.dayHigh,
    required this.dayLow,
    required this.prevClose,
    required this.volume,
    required this.changePct,
    required this.high52w,
    required this.low52w,
    required this.news,
  });

  final bool isLive;
  final double livePrice;
  final double openPrice;
  final double dayHigh;
  final double dayLow;
  final double prevClose;
  final double volume;
  final double changePct;
  final double high52w;
  final double low52w;
  final List<AssetNewsItem> news;
}

abstract interface class AiAdvisorRepository {
  Future<UniverseBundle> getFullUniverseInsights();

  Future<List<OhlcvCandle>> getAssetCandles({
    required AiMarketInsight asset,
    required String timeframe,
  });

  Future<double?> getLiveQuote({
    required AiMarketInsight asset,
  });

  Future<AssetLiveDetail> getAssetLiveDetail({
    required AiMarketInsight asset,
  });
}
