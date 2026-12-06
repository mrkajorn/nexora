import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/kairo_colors.dart';
import '../../../../core/utils/kairo_formatters.dart';
import '../../../ai_advisor/domain/entities/ai_engine_type.dart';
import '../../../ai_advisor/domain/entities/ai_market_insight.dart';
import '../../../ai_advisor/presentation/providers/ai_insight_providers.dart';
import '../../../ai_advisor/presentation/screens/insight_story_dialog.dart';
import '../../../ai_advisor/presentation/widgets/ai_insight_card.dart';
import '../../../ai_advisor/presentation/widgets/asset_logo_avatar.dart';
import '../widgets/currency_strength_meter.dart';
import '../widgets/macro_news_session_radar.dart';
import 'forex_signal_modal.dart';

/// Dedicated Thai Travel/Wealth FX Timing & Gold Hub (inspired by Dime! Gold & FCD).
class FxGoldTimingScreen extends ConsumerStatefulWidget {
  const FxGoldTimingScreen({super.key});

  @override
  ConsumerState<FxGoldTimingScreen> createState() => _FxGoldTimingScreenState();
}

class _FxGoldTimingScreenState extends ConsumerState<FxGoldTimingScreen> {
  double _exchangeBahtAmount = 30000;
  String _selectedFxId = 'FX_IDC:JPYTHB';
  String _signalFilter = 'ALL'; // ALL | LONG | SHORT | WAIT

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final insights =
        ref.watch(allAiInsightsProvider).valueOrNull ?? const <AiMarketInsight>[];
    final usdThb = ref.watch(liveUsdThbRateProvider);

    final goldItems = insights
        .where(
            (AiMarketInsight i) => i.category == KairoAssetCategory.goldCommodity)
        .toList(growable: false);
    final thbFxItems = insights
        .where((AiMarketInsight i) =>
            i.category == KairoAssetCategory.forex && i.currency == 'THB')
        .toList(growable: false);
    final globalFxItems = insights
        .where((AiMarketInsight i) =>
            i.category == KairoAssetCategory.forex && i.currency != 'THB')
        .toList(growable: false);

    final selectedFx = thbFxItems.isEmpty
        ? null
        : thbFxItems.firstWhere(
            (AiMarketInsight i) => i.assetId == _selectedFxId,
            orElse: () => thbFxItems.first,
          );

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: KairoResponsive.maxContentWidth(context),
        ),
        child: SingleChildScrollView(
          padding: KairoResponsive.pagePadding(context, top: 24, bottom: 52),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'ENGINE B · GOLD & FX TIMING AI',
                style: textTheme.labelMedium?.copyWith(
                  color: KairoColors.dimeMint,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'จังหวะแลกเงินต่างประเทศ & ออมทองคำ',
                style: textTheme.displaySmall,
              ),
              const SizedBox(height: 6),
              Text(
                'เช็กเรทเงินบาทเทียบสกุลยอดฮิต คู่เงินตลาดโลก (Forex Majors & Crosses) และราคาทองคำแท่งไทย 96.5% แบบเรียลไทม์',
                style: textTheme.bodyLarge?.copyWith(color: palette.inkMuted),
              ),
              const SizedBox(height: 16),
              const MacroNewsSessionRadar(),
              const SizedBox(height: 14),
              CurrencyStrengthMeter(
                allItems: insights,
                onSelectPair: (AiMarketInsight pair) =>
                    ForexSignalModal.open(context, pair),
              ),
              const SizedBox(height: 14),
              const _WorldForexSessionStrip(),
              const SizedBox(height: 20),

              // 1. Interactive Currency Converter & Tranche Planner
              if (selectedFx != null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: palette.surface,
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(color: palette.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              AssetLogoAvatar(insight: selectedFx, size: 44),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    'เครื่องคิดเลขจำลองแลกเงิน AI',
                                    style: textTheme.headlineSmall,
                                  ),
                                  Text(
                                    selectedFx.name,
                                    style: textTheme.bodyMedium,
                                  ),
                                ],
                              ),
                            ],
                          ),
                          ZoneStatusPill(zone: selectedFx.zone),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Currency Selector Pills
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: thbFxItems.map((AiMarketInsight fx) {
                          final active = fx.assetId == selectedFx.assetId;
                          final baseCode = fx.symbol.split('/').first;
                          return InkWell(
                            onTap: () =>
                                setState(() => _selectedFxId = fx.assetId),
                            borderRadius: BorderRadius.circular(999),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: active
                                    ? KairoColors.dimeMint
                                    : palette.surfaceSoft,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '$baseCode (฿${fx.price.toStringAsFixed(2)})',
                                style: TextStyle(
                                  fontFamily: 'Plus Jakarta Sans',
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: active
                                      ? Colors.white
                                      : palette.inkPrimary,
                                ),
                              ),
                            ),
                          );
                        }).toList(growable: false),
                      ),

                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          Text(
                            'งบเงินบาทที่ตั้งใจแลก',
                            style: textTheme.titleMedium,
                          ),
                          Text(
                            '฿${KairoFormatters.formatMoney(_exchangeBahtAmount).substring(1)}',
                            style: const TextStyle(
                              fontFamily: 'Plus Jakarta Sans',
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: KairoColors.dimeMint,
                            ),
                          ),
                        ],
                      ),
                      Slider(
                        min: 2000,
                        max: 200000,
                        divisions: 99,
                        value: _exchangeBahtAmount,
                        activeColor: KairoColors.dimeMint,
                        onChanged: (double v) =>
                            setState(() => _exchangeBahtAmount = v),
                      ),

                      // Accurate unit conversion (Fixes Bug 2.3 where 100 JPY / 1000 KRW was off by 100x!)
                      Builder(
                        builder: (BuildContext context) {
                          final baseCode = selectedFx.symbol.split('/').first;
                          final ratePerOneUnit =
                              selectedFx.price / selectedFx.unit;
                          final foreignReceived = ratePerOneUnit > 0
                              ? _exchangeBahtAmount / ratePerOneUnit
                              : 0.0;
                          final nowPct = switch (selectedFx.zone) {
                            MarketActionZone.buyZone => 60,
                            MarketActionZone.holdZone => 35,
                            MarketActionZone.sellZone => 15,
                          };

                          return Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: palette.canvas,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Wrap(
                                  spacing: 12,
                                  runSpacing: 6,
                                  alignment: WrapAlignment.spaceBetween,
                                  children: <Widget>[
                                    Text(
                                      'แลกวันนี้ได้รับประมาณ ${KairoFormatters.commaDouble(foreignReceived, decimals: foreignReceived >= 100 ? 0 : 2)} $baseCode',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                        color: KairoColors.dimeMint,
                                      ),
                                    ),
                                    Text(
                                      'เรทจริง ฿${KairoFormatters.commaDouble(selectedFx.price)} ต่อ ${KairoFormatters.commaInt(selectedFx.unit)} $baseCode',
                                      style: textTheme.labelMedium,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'คำแนะนำ AI: แบ่งแลกไม้แรกวันนี้ $nowPct% (฿${KairoFormatters.commaInt((_exchangeBahtAmount * nowPct / 100).round())}) '
                                  'และตั้งรอรับส่วนที่เหลือ ${100 - nowPct}% หากเรทย่อลงแตะ ฿${KairoFormatters.commaDouble(selectedFx.defaultPlan.entryLow)}',
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: palette.inkPrimary,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 26),

              // 2. Gold & Precious Commodities Spotlight
              Text(
                'ทองคำแท่งไทย ทองโลก & สินค้าโภคภัณฑ์ (${goldItems.length} รายการ)',
                style: textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              _QuickInsightGrid(
                items: goldItems,
                usdThbRate: usdThb,
              ),

              const SizedBox(height: 26),

              // 3. Global Forex Majors & Crosses (Using Dedicated ForexSignalCard & ForexSignalModal!)
              Wrap(
                spacing: 10,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Text(
                    'สัญญาณเทรดฟอเร็กซ์ 2 ทาง (BUY / SELL · TP & SL)',
                    style: textTheme.headlineSmall,
                  ),
                  Wrap(
                    spacing: 6,
                    children: <(String key, String label)>[
                      ('ALL', 'ทั้งหมด'),
                      ('LONG', '📈 BUY'),
                      ('SHORT', '📉 SELL'),
                      ('WAIT', '⏳ WAIT'),
                    ].map(((String, String) f) {
                      final active = _signalFilter == f.$1;
                      return ChoiceChip(
                        label: Text(f.$2),
                        selected: active,
                        onSelected: (_) =>
                            setState(() => _signalFilter = f.$1),
                      );
                    }).toList(growable: false),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _ForexSignalGrid(
                items: globalFxItems.where((AiMarketInsight i) {
                  if (_signalFilter == 'ALL') return true;
                  return i.signalDirection == _signalFilter;
                }).toList(growable: false),
              ),

              const SizedBox(height: 26),

              // 4. All THB Exchange Rates Grid
              Text(
                'กระดานเรทแลกเงินบาทเทียบสกุลหลัก (${thbFxItems.length} สกุล)',
                style: textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              _QuickInsightGrid(
                items: thbFxItems,
                usdThbRate: usdThb,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ForexSignalGrid extends StatelessWidget {
  const _ForexSignalGrid({required this.items});

  final List<AiMarketInsight> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: KairoPalette.of(context).surface,
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Text('ยังไม่มีคู่เงินที่ตรงกับสัญญาณนี้ในรอบสแกนล่าสุด'),
      );
    }

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) {
        const gap = 18.0;
        final width = KairoResponsive.cardWidth(
          box.maxWidth,
          gap: gap,
          maxColumns: 3,
        );

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: items
              .map(
                (AiMarketInsight item) => SizedBox(
                  width: width,
                  child: AiInsightCard(
                    insight: item,
                    onTap: () => ForexSignalModal.open(context, item),
                  ),
                ),
              )
              .toList(growable: false),
        );
      },
    );
  }
}

class _WorldForexSessionStrip extends StatelessWidget {
  const _WorldForexSessionStrip();

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    final utcHour = DateTime.now().toUtc().hour;
    final sessions = <(String city, String thaiTime, bool open)>[
      ('ซิดนีย์ (Sydney)', '04:00–13:00', utcHour >= 21 || utcHour < 6),
      ('โตเกียว (Tokyo)', '06:00–15:00', utcHour >= 0 && utcHour < 9),
      ('ลอนดอน (London)', '14:00–23:00', utcHour >= 7 && utcHour < 16),
      ('นิวยอร์ก (New York)', '19:00–04:00', utcHour >= 12 && utcHour < 21),
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.border),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          const Text(
            'สถานะตลาดฟอเร็กซ์โลก (เวลาไทย):',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
          ),
          ...sessions.map(((String, String, bool) s) {
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: s.$3 ? palette.buyBg() : palette.surfaceSoft,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: s.$3 ? KairoColors.buyEmerald : palette.inkSubtle,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${s.$1} ${s.$2}',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: s.$3 ? KairoColors.buyEmerald : palette.inkMuted,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _QuickInsightGrid extends StatelessWidget {
  const _QuickInsightGrid({
    required this.items,
    required this.usdThbRate,
  });

  final List<AiMarketInsight> items;
  final double usdThbRate;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) {
        const gap = 18.0;
        final width = KairoResponsive.cardWidth(
          box.maxWidth,
          gap: gap,
          maxColumns: 3,
        );

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: items.map((AiMarketInsight item) {
            return SizedBox(
              width: width,
              child: AiInsightCard(
                insight: item,
                onTap: () => item.category == KairoAssetCategory.forex
                    ? ForexSignalModal.open(context, item)
                    : InsightStoryPage.open(context, item),
              ),
            );
          }).toList(growable: false),
        );
      },
    );
  }
}
