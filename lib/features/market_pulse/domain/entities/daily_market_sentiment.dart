import '../../../ai_advisor/domain/entities/ai_engine_type.dart';
import '../../../ai_advisor/domain/entities/ai_market_insight.dart';

enum DailyWeatherTone {
  calmWindow(
    badgeLabel: 'ฟ้าโปร่ง · มีของดีน่าสะสม',
    emoji: '🌤️',
  ),
  steadyPatience(
    badgeLabel: 'สมดุล · ทยอยเลือกตัวเด่น',
    emoji: '🌿',
  ),
  cautiousWait(
    badgeLabel: 'ตลาดร้อนแรง · เน้นระมัดระวัง',
    emoji: '⚡',
  );

  const DailyWeatherTone({
    required this.badgeLabel,
    required this.emoji,
  });

  final String badgeLabel;
  final String emoji;
}

class DailyMarketSentiment {
  const DailyMarketSentiment({
    required this.tone,
    required this.editorialHeadline,
    required this.plainSummary,
    required this.buyZoneCount,
    required this.holdZoneCount,
    required this.sellZoneCount,
    required this.avgAiScore,
    required this.inferenceMs,
    required this.isLiveRest,
    required this.totalCount,
    required this.categoryCounts,
    required this.topPicks,
  });

  final DailyWeatherTone tone;
  final String editorialHeadline;
  final String plainSummary;
  final int buyZoneCount;
  final int holdZoneCount;
  final int sellZoneCount;
  final int avgAiScore;
  final int inferenceMs;
  final bool isLiveRest;
  final int totalCount;
  final Map<KairoAssetCategory, int> categoryCounts;
  final List<AiMarketInsight> topPicks;
}
