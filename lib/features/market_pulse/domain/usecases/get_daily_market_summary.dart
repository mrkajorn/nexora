import '../../../ai_advisor/domain/entities/ai_engine_type.dart';
import '../../../ai_advisor/domain/entities/ai_market_insight.dart';
import '../entities/daily_market_sentiment.dart';

class GetDailyMarketSummaryUseCase {
  const GetDailyMarketSummaryUseCase();

  DailyMarketSentiment call(List<AiMarketInsight> insights) {
    if (insights.isEmpty) {
      return const DailyMarketSentiment(
        tone: DailyWeatherTone.steadyPatience,
        editorialHeadline: 'กำลังสแกนสินทรัพย์ทั่วโลกด้วย Local AI บนเครื่องคุณ…',
        plainSummary:
            'Kairo กำลังแปลข้อมูลตลาดหุ้น ทองคำ ค่าเงิน และคริปโตให้เป็นภาษาไทยที่เข้าใจง่ายที่สุด',
        buyZoneCount: 0,
        holdZoneCount: 0,
        sellZoneCount: 0,
        avgAiScore: 0,
        inferenceMs: 0,
        isLiveRest: false,
        totalCount: 0,
        categoryCounts: <KairoAssetCategory, int>{},
        topPicks: <AiMarketInsight>[],
      );
    }

    var buyCount = 0;
    var holdCount = 0;
    var sellCount = 0;
    var scoreSum = 0;
    final catCounts = <KairoAssetCategory, int>{
      for (final c in KairoAssetCategory.values) c: 0,
    };

    for (final item in insights) {
      switch (item.zone) {
        case MarketActionZone.buyZone:
          buyCount++;
        case MarketActionZone.holdZone:
          holdCount++;
        case MarketActionZone.sellZone:
          sellCount++;
      }
      scoreSum += item.aiScore;
      catCounts[item.category] = (catCounts[item.category] ?? 0) + 1;
    }

    final sortedByScore = List<AiMarketInsight>.from(insights)
      ..sort((AiMarketInsight a, AiMarketInsight b) => b.aiScore.compareTo(a.aiScore));
    final topPicks = sortedByScore
        .where((AiMarketInsight i) => i.zone == MarketActionZone.buyZone)
        .take(5)
        .toList(growable: false);

    final avgScore = (scoreSum / insights.length).round();
    final latency = insights.first.inferenceLatencyMs;
    final isLive = insights.first.isLiveRestData;

    final buyRatio = buyCount / insights.length;
    final sellRatio = sellCount / insights.length;

    if (buyRatio >= 0.30) {
      return DailyMarketSentiment(
        tone: DailyWeatherTone.calmWindow,
        editorialHeadline:
            'วันนี้มีสินทรัพย์เข้า “โซนน่าสะสม” ถึง $buyCount รายการ จากทั้งหมด ${insights.length} รายการ',
        plainSummary:
            'Local AI สแกนครบทั้ง 7 หมวดตลาด พบจังหวะย่อตัวสวย ๆ ทั้งในหุ้นคุณภาพ ETF ทองคำ และเรทแลกเงิน เหมาะค่อย ๆ ทยอยแบ่งไม้สะสมแบบไม่ต้องรีบทุ่มก้อนเดียว',
        buyZoneCount: buyCount,
        holdZoneCount: holdCount,
        sellZoneCount: sellCount,
        avgAiScore: avgScore,
        inferenceMs: latency,
        isLiveRest: isLive,
        totalCount: insights.length,
        categoryCounts: catCounts,
        topPicks: topPicks,
      );
    }

    if (sellRatio >= 0.35) {
      return DailyMarketSentiment(
        tone: DailyWeatherTone.cautiousWait,
        editorialHeadline:
            'หลายตลาดวิ่งขึ้นมาค่อนข้างแรง ($sellCount รายการราคาตึง) เน้นรอดูจังหวะปลอดภัยกว่า',
        plainSummary:
            'วันนี้สินทรัพย์ยอดนิยมหลายตัวปรับขึ้นใกล้แนวต้านสำคัญ AI แนะนำไม่วิ่งไล่ราคา เลือกสะสมเฉพาะตัวที่ยังอยู่ในโซนสีเขียว ($buyCount รายการ) หรือถือเงินสดรอดูการพักฐาน',
        buyZoneCount: buyCount,
        holdZoneCount: holdCount,
        sellZoneCount: sellCount,
        avgAiScore: avgScore,
        inferenceMs: latency,
        isLiveRest: isLive,
        totalCount: insights.length,
        categoryCounts: catCounts,
        topPicks: topPicks,
      );
    }

    return DailyMarketSentiment(
      tone: DailyWeatherTone.steadyPatience,
      editorialHeadline:
          'ตลาดโดยรวมแกว่งตัวสมดุล มีจังหวะน่าสะสม $buyCount รายการ และรอดูจังหวะ $holdCount รายการ',
      plainSummary:
          'บรรยากาศการลงทุนวันนี้ไม่ผันผวนรุนแรง สามารถออมรายเดือน (DCA) ตามแผนปกติ และกดเลือกหมวดหมู่ด้านล่างเพื่อดูกราฟ AI และโซนเข้าซื้อของสินทรัพย์ที่คุณสนใจได้เลย',
      buyZoneCount: buyCount,
      holdZoneCount: holdCount,
      sellZoneCount: sellCount,
      avgAiScore: avgScore,
      inferenceMs: latency,
      isLiveRest: isLive,
      totalCount: insights.length,
      categoryCounts: catCounts,
      topPicks: topPicks,
    );
  }
}
