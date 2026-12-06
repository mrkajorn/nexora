import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../ai_advisor/domain/entities/ai_engine_type.dart';
import '../../../ai_advisor/domain/entities/ai_market_insight.dart';
import '../../../ai_advisor/presentation/providers/ai_insight_providers.dart';
import '../../domain/entities/daily_market_sentiment.dart';
import '../../domain/usecases/get_daily_market_summary.dart';

final getDailyMarketSummaryUseCaseProvider =
    Provider<GetDailyMarketSummaryUseCase>((Ref ref) {
  return const GetDailyMarketSummaryUseCase();
});

/// Reactive daily plain-English briefing scoped to the active Market Mode
/// (`ครบทุกตลาด`, `ตลาดหุ้น & กองทุน`, or `ตลาดฟอเร็กซ์ & ทองคำ`).
final dailyMarketSentimentProvider =
    Provider<AsyncValue<DailyMarketSentiment>>((Ref ref) {
  final insightsAsync = ref.watch(allAiInsightsProvider);
  final scope = ref.watch(marketScopeModeProvider);
  final useCase = ref.watch(getDailyMarketSummaryUseCaseProvider);

  return insightsAsync.whenData((List<AiMarketInsight> items) {
    final scoped = items.where((AiMarketInsight i) {
      return switch (scope) {
        MarketScopeMode.all => true,
        MarketScopeMode.stockMarket =>
          i.engineType == AiEngineType.stockLongTerm,
        MarketScopeMode.forexMarket =>
          i.engineType == AiEngineType.forexShortTerm,
      };
    }).toList(growable: false);
    return useCase.call(scoped);
  });
});

/// Reactive multi-filter pipeline (Dual Market Scope + Category + SmartTag + Search).
final filteredInsightsProvider =
    Provider<AsyncValue<List<AiMarketInsight>>>((Ref ref) {
  final insightsAsync = ref.watch(allAiInsightsProvider);
  final scope = ref.watch(marketScopeModeProvider);
  final selectedCategory = ref.watch(selectedCategoryProvider);
  final smartFilter = ref.watch(selectedSmartFilterProvider);
  final watchlist = ref.watch(watchlistIdsProvider);
  final query = ref.watch(dashboardSearchQueryProvider).trim().toLowerCase();

  return insightsAsync.whenData((List<AiMarketInsight> items) {
    final filtered = items.where((AiMarketInsight item) {
      if (scope == MarketScopeMode.stockMarket &&
          item.engineType != AiEngineType.stockLongTerm) {
        return false;
      }
      if (scope == MarketScopeMode.forexMarket &&
          item.engineType != AiEngineType.forexShortTerm) {
        return false;
      }

      if (selectedCategory != null && item.category != selectedCategory) {
        return false;
      }

      switch (smartFilter) {
        case SmartFilterTag.all:
          break;
        case SmartFilterTag.buyZone:
          if (item.zone != MarketActionZone.buyZone) return false;
        case SmartFilterTag.holdZone:
          if (item.zone != MarketActionZone.holdZone) return false;
        case SmartFilterTag.sellZone:
          if (item.zone != MarketActionZone.sellZone) return false;
        case SmartFilterTag.topAi:
          if (item.aiScore < 70) return false;
        case SmartFilterTag.highDividend:
          if ((item.divYield ?? 0) < 2.5) return false;
        case SmartFilterTag.watchlist:
          if (!watchlist.contains(item.assetId)) return false;
      }

      if (query.isEmpty) return true;
      return item.symbol.toLowerCase().contains(query) ||
          item.name.toLowerCase().contains(query) ||
          item.thaiSubtitle.toLowerCase().contains(query) ||
          item.category.labelThai.toLowerCase().contains(query) ||
          item.chartPatternThai.toLowerCase().contains(query) ||
          item.zone.label.toLowerCase().contains(query);
    }).toList();

    if (smartFilter == SmartFilterTag.topAi) {
      filtered.sort(
        (AiMarketInsight a, AiMarketInsight b) => b.aiScore.compareTo(a.aiScore),
      );
    } else if (smartFilter == SmartFilterTag.highDividend) {
      filtered.sort(
        (AiMarketInsight a, AiMarketInsight b) =>
            (b.divYield ?? 0).compareTo(a.divYield ?? 0),
      );
    }

    return filtered;
  });
});
