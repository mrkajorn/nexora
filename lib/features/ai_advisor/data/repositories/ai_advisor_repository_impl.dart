import '../../../../core/isolate/ai_isolate_host.dart';
import '../../domain/entities/ai_market_insight.dart';
import '../../domain/entities/ohlcv_candle.dart';
import '../../domain/repositories/ai_advisor_repository.dart';
import '../datasources/ohlcv_rest_datasource.dart';

class AiAdvisorRepositoryImpl implements AiAdvisorRepository {
  AiAdvisorRepositoryImpl({
    required OhlcvRestDatasource restDatasource,
    required AiIsolateHost isolateHost,
  })  : _restDatasource = restDatasource,
        _isolateHost = isolateHost;

  final OhlcvRestDatasource _restDatasource;
  final AiIsolateHost _isolateHost;

  @override
  Future<UniverseBundle> getFullUniverseInsights() async {
    final snapshot = await _restDatasource.fetchUniverseSnapshot();
    final insights = await _isolateHost.analyzeUniverseBatchOffThread(
      rawItems: snapshot.items,
      isLiveRestData: snapshot.isLiveRestData,
    );
    return UniverseBundle(
      insights: insights,
      usdThbRate: snapshot.usdThbRate,
      xauUsdSpot: snapshot.xauUsdSpot,
      isLiveRestData: snapshot.isLiveRestData,
    );
  }

  @override
  Future<List<OhlcvCandle>> getAssetCandles({
    required AiMarketInsight asset,
    required String timeframe,
  }) {
    return _restDatasource.fetchAssetCandles(
      assetId: asset.assetId,
      symbol: asset.symbol,
      categoryWire: asset.category.wireCode,
      timeframe: timeframe,
      fallbackPrice: asset.price,
    );
  }

  @override
  Future<double?> getLiveQuote({
    required AiMarketInsight asset,
  }) {
    return _restDatasource.fetchLiveQuote(
      assetId: asset.assetId,
      symbol: asset.symbol,
      categoryWire: asset.category.wireCode,
    );
  }

  @override
  Future<AssetLiveDetail> getAssetLiveDetail({
    required AiMarketInsight asset,
  }) {
    return _restDatasource.fetchAssetLiveDetail(
      assetId: asset.assetId,
      symbol: asset.symbol,
      categoryWire: asset.category.wireCode,
      fallbackPrice: asset.price,
      fallbackChangePct: asset.changePct,
      fallbackHigh52w: asset.high52w,
      fallbackLow52w: asset.low52w,
    );
  }
}
