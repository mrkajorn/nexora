import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/kairo_colors.dart';
import '../../../../core/utils/kairo_formatters.dart';
import '../../../../core/widgets/kairo_symmetric_grid.dart';
import '../../../ai_advisor/domain/entities/ai_engine_type.dart';
import '../../../ai_advisor/domain/entities/ai_market_insight.dart';
import '../../../ai_advisor/presentation/providers/ai_insight_providers.dart';
import '../../../ai_advisor/presentation/screens/insight_story_dialog.dart';
import '../../../ai_advisor/presentation/widgets/ai_insight_card.dart';
import '../../../ai_advisor/presentation/widgets/asset_logo_avatar.dart';
import '../../../forex/presentation/screens/forex_signal_modal.dart';
import '../../../shell/presentation/widgets/quick_jump_palette.dart';
import '../../domain/entities/daily_market_sentiment.dart';
import '../providers/home_dashboard_provider.dart';
import '../widgets/editorial_market_heatmap.dart';
import '../widgets/editorial_market_selectors.dart';
import '../widgets/watchlist_entry_scanner.dart';

/// Tactile Indie Editorial Market Explorer.
///
/// Uses deliberate asymmetric spacing (60/40 Hero split), clean underline tabs,
/// and unified zero-clutter 2-column asset cards so beginners never get lost
/// in walls of numbers.
class KairoHomeDashboard extends ConsumerStatefulWidget {
  const KairoHomeDashboard({super.key});

  @override
  ConsumerState<KairoHomeDashboard> createState() => _KairoHomeDashboardState();
}

class _KairoHomeDashboardState extends ConsumerState<KairoHomeDashboard> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    final textTheme = Theme.of(context).textTheme;

    final sentimentAsync = ref.watch(dailyMarketSentimentProvider);
    final filteredAsync = ref.watch(filteredInsightsProvider);
    final selectedCat = ref.watch(selectedCategoryProvider);
    final selectedScope = ref.watch(marketScopeModeProvider);
    final selectedSmart = ref.watch(selectedSmartFilterProvider);
    final displayInThb = ref.watch(displayInThbProvider);
    final usdThb = ref.watch(liveUsdThbRateProvider);
    final lastSync = ref.watch(lastSyncedAtProvider);

    final visibleCategories =
        KairoAssetCategory.values.where((KairoAssetCategory c) {
      return switch (selectedScope) {
        MarketScopeMode.all => true,
        MarketScopeMode.stockMarket =>
          c.defaultEngine == AiEngineType.stockLongTerm,
        MarketScopeMode.forexMarket =>
          c.defaultEngine == AiEngineType.forexShortTerm,
      };
    }).toList(growable: false);

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: KairoResponsive.maxContentWidth(context),
        ),
        child: SingleChildScrollView(
          padding: KairoResponsive.pagePadding(context, top: 32, bottom: 64),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              // 1. Editorial Issue Header + Live Clock
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'NEXORA · แพลตฟอร์มวิเคราะห์ตลาดด้วย LOCAL AI (คลัง 10,400+ สินทรัพย์ทั่วโลก)',
                          style: textTheme.labelMedium?.copyWith(
                            letterSpacing: 0.7,
                            color: palette.mintAccent,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'สำรวจตลาด & สัญญาณ AI วันนี้',
                          style: textTheme.displaySmall,
                        ),
                      ],
                    ),
                  ),
                  _LivePulseChip(lastSync: lastSync),
                ],
              ),
              const SizedBox(height: 24),

              // 2. Asymmetric 60 / 40 Editorial Hero: Morning Brief (Left) + Top 3 Picks Folio (Right)
              sentimentAsync.when(
                loading: () => const _LoadingBanner(),
                error: (_, __) => _ErrorRetryBanner(
                  onRetry: () => ref
                      .read(universeBundleProvider.notifier)
                      .refreshUniverse(),
                ),
                data: (DailyMarketSentiment sentiment) {
                  return LayoutBuilder(
                    builder: (BuildContext context, BoxConstraints box) {
                      final wide = box.maxWidth >= 820;
                      final heroBrief = _EditorialMorningBrief(
                        sentiment: sentiment,
                        onRefresh: () => ref
                            .read(universeBundleProvider.notifier)
                            .refreshUniverse(),
                      );
                      final topPicksPanel = _TopPicksEditorialColumn(
                        picks: sentiment.topPicks.take(3).toList(),
                        displayInThb: displayInThb,
                        usdThbRate: usdThb,
                        onTapPick: (AiMarketInsight item) =>
                            item.category == KairoAssetCategory.forex
                                ? ForexSignalModal.open(context, item)
                                : InsightStoryPage.open(context, item),
                      );

                      if (wide) {
                        return IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              Expanded(flex: 1, child: heroBrief),
                              const SizedBox(width: 20),
                              Expanded(flex: 1, child: topPicksPanel),
                            ],
                          ),
                        );
                      }
                      return Column(
                        children: <Widget>[
                          heroBrief,
                          const SizedBox(height: 18),
                          topPicksPanel,
                        ],
                      );
                    },
                  );
                },
              ),

              const SizedBox(height: 36),

              // 3. Visual Editorial Market Scope Cards (All / Stock Market / Forex Market)
              Builder(
                builder: (BuildContext context) {
                  final counts =
                      sentimentAsync.valueOrNull?.categoryCounts ??
                          const <KairoAssetCategory, int>{};
                  final total = sentimentAsync.valueOrNull?.totalCount ?? 0;
                  final stockCount = (counts[KairoAssetCategory.usStock] ?? 0) +
                      (counts[KairoAssetCategory.usEtf] ?? 0) +
                      (counts[KairoAssetCategory.thStock] ?? 0) +
                      (counts[KairoAssetCategory.thDr] ?? 0);
                  final forexCount = (counts[KairoAssetCategory.forex] ?? 0) +
                      (counts[KairoAssetCategory.goldCommodity] ?? 0) +
                      (counts[KairoAssetCategory.crypto] ?? 0);

                  return EditorialMarketScopeSelector(
                    selectedScope: selectedScope,
                    totalCount: total,
                    stockCount: stockCount,
                    forexCount: forexCount,
                    onSelect: (MarketScopeMode mode) {
                      ref.read(marketScopeModeProvider.notifier).state = mode;
                      ref.read(selectedCategoryProvider.notifier).state = null;
                    },
                  );
                },
              ),

              const SizedBox(height: 16),

              // 4. Visual Editorial Category Medal Deck + Search Bar
              EditorialCategoryDeck(
                visibleCategories: visibleCategories,
                selectedCategory: selectedCat,
                totalCount: sentimentAsync.valueOrNull?.totalCount ?? 0,
                categoryCounts:
                    sentimentAsync.valueOrNull?.categoryCounts ??
                        const <KairoAssetCategory, int>{},
                onSelect: (KairoAssetCategory? cat) =>
                    ref.read(selectedCategoryProvider.notifier).state = cat,
              ),

              const SizedBox(height: 14),

              // Smart Filter + Search inside unified balanced toolbar
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: palette.border),
                ),
                child: LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints box) {
                    final wide = box.maxWidth >= 740;
                    final smartChips = Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: SmartFilterTag.values.map((SmartFilterTag tag) {
                        final active = tag == selectedSmart;
                        return InkWell(
                          onTap: () => ref
                              .read(selectedSmartFilterProvider.notifier)
                              .state = tag,
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: active
                                  ? palette.inkPrimary
                                  : palette.surfaceSoft,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: active
                                    ? palette.inkPrimary
                                    : palette.border,
                              ),
                            ),
                            child: Text(
                              tag.labelThai,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: active
                                    ? palette.canvas
                                    : palette.inkMuted,
                              ),
                            ),
                          ),
                        );
                      }).toList(growable: false),
                    );

                    final searchBox = SizedBox(
                      width: wide ? 280 : double.infinity,
                      child: TextField(
                        controller: _searchController,
                        onChanged: (String v) => ref
                            .read(dashboardSearchQueryProvider.notifier)
                            .state = v,
                        decoration: InputDecoration(
                          hintText: 'ค้นหาชื่อหุ้น ทอง คู่เงิน…',
                          hintStyle: TextStyle(
                            fontSize: 12.5,
                            color: palette.inkSubtle,
                          ),
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            size: 18,
                            color: palette.inkSubtle,
                          ),
                          isDense: true,
                          filled: true,
                          fillColor: palette.canvas,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(999),
                            borderSide: BorderSide(color: palette.border),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(999),
                            borderSide: BorderSide(
                              color: palette.mintAccent,
                              width: 1.4,
                            ),
                          ),
                        ),
                      ),
                    );

                    if (wide) {
                      return Row(
                        children: <Widget>[
                          Expanded(child: smartChips),
                          const SizedBox(width: 10),
                          OutlinedButton.icon(
                            onPressed: () =>
                                QuickJumpCommandPalette.open(context),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: palette.mintAccent,
                              side: BorderSide(
                                color: palette.mintAccent.withValues(alpha: 0.45),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(999),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 13,
                                vertical: 10,
                              ),
                            ),
                            icon: const Icon(
                              Icons.travel_explore_rounded,
                              size: 16,
                            ),
                            label: const Text(
                              'คลัง 10,400+ หุ้นโลก',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          searchBox,
                        ],
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        searchBox,
                        const SizedBox(height: 10),
                        smartChips,
                      ],
                    );
                  },
                ),
              ),

              const SizedBox(height: 16),

              // 4.5 Symmetric 50/50 Collapsible Pro Tools (Entry Scanner + Live Heatmap)
              if (filteredAsync.valueOrNull != null &&
                  filteredAsync.valueOrNull!.isNotEmpty) ...<Widget>[
                LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints box) {
                    final scanner = WatchlistAndEntryScanner(
                      allItems: filteredAsync.valueOrNull!,
                      onSelectAsset: (AiMarketInsight item) =>
                          item.category == KairoAssetCategory.forex
                              ? ForexSignalModal.open(context, item)
                              : InsightStoryPage.open(context, item),
                    );
                    final heatmap = EditorialMarketHeatmap(
                      allItems: filteredAsync.valueOrNull!,
                      onSelectAsset: (AiMarketInsight item) =>
                          item.category == KairoAssetCategory.forex
                              ? ForexSignalModal.open(context, item)
                              : InsightStoryPage.open(context, item),
                    );
                    if (box.maxWidth >= 900) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(child: scanner),
                          const SizedBox(width: 16),
                          Expanded(child: heatmap),
                        ],
                      );
                    }
                    return Column(
                      children: <Widget>[
                        scanner,
                        const SizedBox(height: 12),
                        heatmap,
                      ],
                    );
                  },
                ),
                const SizedBox(height: 22),
              ],

              // 5. Strict Symmetric Equal-Width & Equal-Height Asset Card Grid
              filteredAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: KairoColors.dimeMint,
                    ),
                  ),
                ),
                error: (_, __) => const SizedBox.shrink(),
                data: (List<AiMarketInsight> items) {
                  if (items.isEmpty) {
                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(36),
                      decoration: BoxDecoration(
                        color: palette.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: palette.border),
                      ),
                      child: Column(
                        children: <Widget>[
                          Text(
                            'ไม่พบสินทรัพย์ที่ตรงกับตัวกรองนี้',
                            style: textTheme.titleMedium,
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton(
                            onPressed: () {
                              _searchController.clear();
                              ref
                                  .read(dashboardSearchQueryProvider.notifier)
                                  .state = '';
                              ref
                                  .read(selectedCategoryProvider.notifier)
                                  .state = null;
                              ref
                                  .read(selectedSmartFilterProvider.notifier)
                                  .state = SmartFilterTag.all;
                            },
                            child: const Text('แสดงทั้งหมด'),
                          ),
                        ],
                      ),
                    );
                  }

                  return KairoSymmetricGrid(
                    desktopColumns: 3,
                    tabletColumns: 2,
                    mobileColumns: 1,
                    desktopBreakpoint: 1040,
                    tabletBreakpoint: 660,
                    horizontalGap: 18,
                    verticalGap: 18,
                    children: items
                        .map(
                          (AiMarketInsight item) => AiInsightCard(
                            insight: item,
                            onTap: () =>
                                item.category == KairoAssetCategory.forex
                                    ? ForexSignalModal.open(context, item)
                                    : InsightStoryPage.open(context, item),
                          ),
                        )
                        .toList(growable: false),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditorialMorningBrief extends StatelessWidget {
  const _EditorialMorningBrief({
    required this.sentiment,
    required this.onRefresh,
  });

  final DailyMarketSentiment sentiment;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Wrap(
                spacing: 10,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: palette.mintSoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      sentiment.tone.badgeLabel,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: palette.mintAccent,
                      ),
                    ),
                  ),
                  Text(
                    sentiment.isLiveRest
                        ? 'สแกนสด ${sentiment.totalCount} สินทรัพย์'
                        : 'โหมดออฟไลน์ · ${sentiment.totalCount} สินทรัพย์',
                    style: textTheme.labelMedium,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(sentiment.editorialHeadline, style: textTheme.headlineMedium),
              const SizedBox(height: 8),
              Text(sentiment.plainSummary, style: textTheme.bodyLarge),
            ],
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              _StatChip(
                label: 'น่าสะสม ${sentiment.buyZoneCount}',
                fg: KairoColors.buyEmerald,
                bg: palette.buyBg(),
              ),
              _StatChip(
                label: 'รอดูจังหวะ ${sentiment.holdZoneCount}',
                fg: KairoColors.holdAmber,
                bg: palette.holdBg(),
              ),
              _StatChip(
                label: 'ราคาตึง ${sentiment.sellZoneCount}',
                fg: KairoColors.sellCoral,
                bg: palette.sellBg(),
              ),
              TextButton.icon(
                onPressed: onRefresh,
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('อัปเดตล่าสุด'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TopPicksEditorialColumn extends StatelessWidget {
  const _TopPicksEditorialColumn({
    required this.picks,
    required this.displayInThb,
    required this.usdThbRate,
    required this.onTapPick,
  });

  final List<AiMarketInsight> picks;
  final bool displayInThb;
  final double usdThbRate;
  final ValueChanged<AiMarketInsight> onTapPick;

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            '3 อันดับน่าจับตาจาก AI',
            style: textTheme.headlineSmall,
          ),
          const SizedBox(height: 4),
          Text(
            'คัดเลือกจากแนวโน้มและความคุ้มค่าวันนี้',
            style: textTheme.bodyMedium?.copyWith(fontSize: 12.5),
          ),
          const SizedBox(height: 12),
          ...picks.map((AiMarketInsight item) {
            final isFx = item.category == KairoAssetCategory.forex;
            final px = KairoFormatters.formatPrice(
              item.price,
              nativeCurrency: item.currency,
              displayInThb: displayInThb && (!isFx || item.currency == 'THB'),
              usdThbRate: usdThbRate,
              quoteCurrency: item.quoteCurrency,
            );
            return InkWell(
              onTap: () => onTapPick(item),
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                child: Row(
                  children: <Widget>[
                    AssetLogoAvatar(insight: item, size: 38),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            item.symbol,
                            style: const TextStyle(
                              fontFamily: 'JetBrains Mono',
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            item.category.shortThai,
                            style: TextStyle(
                              fontSize: 11,
                              color: item.category.accentColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      px,
                      style: TextStyle(
                        fontFamily: 'JetBrains Mono',
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: palette.inkPrimary,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: palette.inkSubtle,
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({
    required this.label,
    required this.fg,
    required this.bg,
  });

  final String label;
  final Color fg;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}

class _LoadingBanner extends StatelessWidget {
  const _LoadingBanner();

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: palette.border),
      ),
      child: const Row(
        children: <Widget>[
          SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.4,
              color: KairoColors.dimeMint,
            ),
          ),
          SizedBox(width: 14),
          Expanded(
            child: Text(
              'กำลังดึงราคาสดครบทุกตลาด และวิเคราะห์ด้วย Local AI บนเครื่องคุณ…',
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorRetryBanner extends StatelessWidget {
  const _ErrorRetryBanner({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: <Widget>[
          const Expanded(
            child: Text('ไม่สามารถซิงก์ข้อมูลตลาดได้ชั่วคราว กรุณาลองอีกครั้ง'),
          ),
          FilledButton(onPressed: onRetry, child: const Text('ลองใหม่')),
        ],
      ),
    );
  }
}

class _LivePulseChip extends StatefulWidget {
  const _LivePulseChip({required this.lastSync});

  final DateTime? lastSync;

  @override
  State<_LivePulseChip> createState() => _LivePulseChipState();
}

class _LivePulseChipState extends State<_LivePulseChip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    final dt = widget.lastSync;
    final timeStr = dt == null
        ? 'กำลังซิงก์…'
        : '${dt.hour.toString().padLeft(2, '0')}:'
            '${dt.minute.toString().padLeft(2, '0')}:'
            '${dt.second.toString().padLeft(2, '0')}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: palette.buyBg(),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: KairoColors.buyEmerald.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          FadeTransition(
            opacity: Tween<double>(begin: 0.35, end: 1.0).animate(_pulseCtrl),
            child: Container(
              width: 7,
              height: 7,
              decoration: const BoxDecoration(
                color: KairoColors.buyEmerald,
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            'เรียลไทม์ · $timeStr',
            style: const TextStyle(
              fontFamily: 'JetBrains Mono',
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: KairoColors.buyEmerald,
            ),
          ),
        ],
      ),
    );
  }
}
