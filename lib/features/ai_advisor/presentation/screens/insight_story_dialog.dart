import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/kairo_colors.dart';
import '../../../../core/utils/kairo_formatters.dart';
import '../../../../core/widgets/editorial_grain_overlay.dart';
import '../../../../core/widgets/kairo_symmetric_grid.dart';
import '../../domain/entities/ai_market_insight.dart';
import '../providers/ai_insight_providers.dart';
import '../../../portfolio/presentation/widgets/editorial_trade_journal.dart';
import '../widgets/ai_insight_card.dart';
import '../widgets/ai_interactive_chart.dart';
import '../widgets/ai_visual_graphics.dart';
import '../widgets/asset_logo_avatar.dart';
import '../widgets/company_profile_card.dart';
import '../widgets/visual_fundamentals_and_news.dart';

/// Full-featured Thai AI Analysis & Interactive Chart Studio Modal.
class InsightStoryPage extends ConsumerStatefulWidget {
  const InsightStoryPage({
    super.key,
    required this.insight,
  });

  final AiMarketInsight insight;

  static Future<void> open(BuildContext context, AiMarketInsight insight) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => InsightStoryPage(insight: insight),
      ),
    );
  }

  @override
  ConsumerState<InsightStoryPage> createState() => _InsightStoryPageState();
}

class _InsightStoryPageState extends ConsumerState<InsightStoryPage> {
  int _selectedPlanIndex = 1; // Default MEDIUM (ถือตามเทรนด์)
  double _budgetThb = 10000;
  bool _showTrancheSplitter = false;
  late final TextEditingController _budgetCtrl;
  Timer? _headerQuoteTimer;
  double? _polledHeaderPrice;

  @override
  void initState() {
    super.initState();
    _budgetCtrl = TextEditingController(text: '10000');
    _headerQuoteTimer = Timer.periodic(
      const Duration(seconds: 2),
      (_) => _pollHeaderQuote(),
    );
  }

  Future<void> _pollHeaderQuote() async {
    final px = await ref
        .read(aiAdvisorRepositoryProvider)
        .getLiveQuote(asset: widget.insight);
    if (mounted && px != null && px > 0 && px != _polledHeaderPrice) {
      setState(() => _polledHeaderPrice = px);
    }
  }

  @override
  void dispose() {
    _headerQuoteTimer?.cancel();
    _budgetCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final insight = widget.insight;
    final zp = ZoneVisualPalette.fromZone(insight.zone, palette);

    final displayInThb = ref.watch(displayInThbProvider);
    final usdThb = ref.watch(liveUsdThbRateProvider);
    final isStarred =
        ref.watch(watchlistIdsProvider).contains(insight.assetId);

    final activePlan = insight.plans[
        _selectedPlanIndex.clamp(0, insight.plans.length - 1)];

    String fmt(double v) => KairoFormatters.formatPrice(
          v,
          nativeCurrency: insight.currency,
          displayInThb: displayInThb,
          usdThbRate: usdThb,
        );

    final liveDetailAsync = ref.watch(assetLiveDetailProvider(insight.assetId));
    final liveDetail = liveDetailAsync.valueOrNull;
    final liveTick = ref.watch(
      livePriceTicksProvider.select((Map<String, LivePriceTick> m) => m[insight.assetId]),
    );
    final livePx = (_polledHeaderPrice != null && _polledHeaderPrice! > 0)
        ? _polledHeaderPrice!
        : (liveTick != null && liveTick.price > 0)
            ? liveTick.price
            : (liveDetail != null && liveDetail.livePrice > 0)
                ? liveDetail.livePrice
                : insight.price;
    final liveChg = liveTick != null
        ? liveTick.changePct
        : (liveDetail?.changePct ?? insight.changePct);
    final isUp = liveChg >= 0;
    final changeColor = isUp ? KairoColors.buyEmerald : KairoColors.sellCoral;

    return EditorialGrainOverlay(
      child: Scaffold(
        backgroundColor: palette.canvas,
        appBar: AppBar(
          backgroundColor: palette.surface,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            tooltip: 'กลับหน้ารวม',
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: Row(
            children: <Widget>[
              Text(
                '${insight.symbol} · ${insight.category.labelThai}',
                style: textTheme.titleMedium,
              ),
              const SizedBox(width: 8),
              if (liveDetail?.isLive == true)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: palette.buyBg(),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'ข้อมูลสดจริง',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: KairoColors.buyEmerald,
                    ),
                  ),
                ),
            ],
          ),
          actions: <Widget>[
            TextButton.icon(
              onPressed: () => openQuickTradeJournalDialog(
                context,
                ref,
                symbol: insight.symbol,
                direction: 'LONG',
                entryPrice: (activePlan.entryLow + activePlan.entryHigh) / 2,
                stopLoss: activePlan.stopLoss,
                takeProfit: activePlan.takeProfit1,
              ),
              icon: const Icon(Icons.menu_book_rounded, size: 17),
              label: const Text('จดแผนเทรด'),
            ),
            IconButton(
              tooltip: 'ติดดาวรายการโปรด',
              onPressed: () => ref
                  .read(watchlistIdsProvider.notifier)
                  .toggle(insight.assetId),
              icon: Icon(
                isStarred ? Icons.star_rounded : Icons.star_outline_rounded,
                color: isStarred ? KairoColors.holdAmber : palette.inkSubtle,
              ),
            ),
            const SizedBox(width: 8),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(height: 1, color: palette.border),
          ),
        ),
        body: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: KairoResponsive.maxContentWidth(context, isDetail: true),
            ),
            child: SingleChildScrollView(
              padding: KairoResponsive.pagePadding(context, top: 24, bottom: 56),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  // 1. Editorial Asset Header + Live Day Stats
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Hero(
                        tag: 'kairo-logo-${insight.assetId}',
                        child: AssetLogoAvatar(insight: insight, size: 58),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: <Widget>[
                                Text(
                                  insight.symbol,
                                  style: const TextStyle(
                                    fontFamily: 'JetBrains Mono',
                                    fontSize: 24,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                ZoneStatusPill(zone: insight.zone),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${insight.name} · ${insight.thaiSubtitle}',
                              style: textTheme.bodyMedium,
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 10,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: <Widget>[
                                Text(
                                  fmt(livePx),
                                  style: const TextStyle(
                                    fontFamily: 'JetBrains Mono',
                                    fontSize: 26,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: changeColor.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    KairoFormatters.formatSignedPct(liveChg),
                                    style: TextStyle(
                                      fontFamily: 'JetBrains Mono',
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: changeColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Live Market Day OHLC Strip (Symmetric full-width equal KPI grid)
                  if (liveDetail != null)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: palette.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: palette.border),
                      ),
                      child: KairoSymmetricGrid(
                        desktopColumns: liveDetail.volume > 0 ? 5 : 4,
                        tabletColumns: 3,
                        mobileColumns: 2,
                        desktopBreakpoint: 820,
                        tabletBreakpoint: 520,
                        horizontalGap: 10,
                        verticalGap: 10,
                        children: <Widget>[
                          _MetricChip(
                            label: 'ราคาเปิดวันนี้',
                            val: fmt(liveDetail.openPrice),
                          ),
                          _MetricChip(
                            label: 'สูงสุดวันนี้',
                            val: fmt(liveDetail.dayHigh),
                          ),
                          _MetricChip(
                            label: 'ต่ำสุดวันนี้',
                            val: fmt(liveDetail.dayLow),
                          ),
                          _MetricChip(
                            label: 'ปิดวันก่อนหน้า',
                            val: fmt(liveDetail.prevClose),
                          ),
                          if (liveDetail.volume > 0)
                            _MetricChip(
                              label: 'ปริมาณซื้อขาย',
                              val: KairoFormatters.commaInt(
                                liveDetail.volume.round(),
                              ),
                            ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 20),

                  // 2. Interactive AI Price + Zone + Projection Chart
                  AiInteractiveChart(
                    insight: insight,
                    activePlan: activePlan,
                  ),
                  const SizedBox(height: 18),

                  // 2.5 Professional Thai Company Profile & Business Outlook
                  CompanyProfileEditorialCard(
                    insight: insight,
                    liveDetail: liveDetail,
                  ),
                  const SizedBox(height: 18),

                  // 3. Plain-Thai AI Verdict Summary + Everyday Analogy
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: palette.surface,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: zp.foreground.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            AiScoreRing(score: insight.aiScore, size: 46),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    'สรุปฟันธงจาก ${insight.engineType.shortBadge} (เข้าใจใน 3 วินาที)',
                                    style: textTheme.labelMedium?.copyWith(
                                      color: zp.foreground,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    insight.headlineThai,
                                    style: textTheme.titleMedium,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          insight.twoSentenceSummary,
                          style: textTheme.bodyLarge,
                        ),
                        const SizedBox(height: 12),
                        KairoSymmetricGrid(
                          desktopColumns: 4,
                          tabletColumns: 2,
                          mobileColumns: 2,
                          desktopBreakpoint: 780,
                          tabletBreakpoint: 460,
                          horizontalGap: 10,
                          verticalGap: 10,
                          children: <Widget>[
                            _MetricChip(
                              label: 'แพทเทิร์นกราฟที่ AI อ่านได้',
                              val: insight.chartPatternThai,
                            ),
                            _MetricChip(
                              label: 'สภาวะตลาดตอนนี้',
                              val: insight.marketRegimeThai,
                            ),
                            _MetricChip(
                              label: 'แนวรับสำคัญ',
                              val: fmt(insight.supportLevel),
                            ),
                            _MetricChip(
                              label: 'แนวต้านสำคัญ',
                              val: fmt(insight.resistanceLevel),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: palette.surfaceSoft,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              const Icon(
                                Icons.tips_and_updates_rounded,
                                size: 19,
                                color: KairoColors.dimeMint,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'เปรียบเทียบง่าย ๆ: ${insight.everydayAnalogy}',
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: palette.inkPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // 4. 3-Horizon AI Trade Plan Selector + Visual Track + Tranche Calculator
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: palette.surface,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: palette.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            Text(
                              'แผนโซนราคา AI แยกตามสไตล์การลงทุน',
                              style: textTheme.headlineSmall,
                            ),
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
                                'ความคุ้มค่า R:R ${activePlan.riskReward} เท่า',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: KairoColors.dimeMint,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: List<Widget>.generate(insight.plans.length,
                              (int idx) {
                            final p = insight.plans[idx];
                            final selected = idx == _selectedPlanIndex;
                            return InkWell(
                              onTap: () =>
                                  setState(() => _selectedPlanIndex = idx),
                              borderRadius: BorderRadius.circular(14),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 9,
                                ),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? KairoColors.dimeMint
                                      : palette.surfaceSoft,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Text(
                                  '${p.labelThai} (${p.timeframeHint})',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: selected
                                        ? Colors.white
                                        : palette.inkPrimary,
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                        const SizedBox(height: 18),
                        TradeRangeTrackBar(
                          insight: insight,
                          plan: activePlan,
                          displayInThb: displayInThb,
                          usdThbRate: usdThb,
                        ),
                        const SizedBox(height: 16),
                        KairoSymmetricGrid(
                          desktopColumns: 3,
                          tabletColumns: 3,
                          mobileColumns: 1,
                          desktopBreakpoint: 740,
                          tabletBreakpoint: 560,
                          horizontalGap: 12,
                          verticalGap: 10,
                          children: <Widget>[
                            _PlanPriceBox(
                              title: 'โซนเข้าสะสมคุ้มค่า',
                              value:
                                  '${fmt(activePlan.entryLow)} – ${fmt(activePlan.entryHigh)}',
                              accent: KairoColors.buyEmerald,
                            ),
                            _PlanPriceBox(
                              title: 'เป้าหมายทำกำไร TP1 / TP2',
                              value:
                                  '${fmt(activePlan.takeProfit1)} / ${fmt(activePlan.takeProfit2)}',
                              accent: KairoColors.dimeTeal,
                            ),
                            _PlanPriceBox(
                              title: 'จุดระวังความเสี่ยง (SL)',
                              value: fmt(activePlan.stopLoss),
                              accent: KairoColors.sellCoral,
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // Collapsible Direct-Input Tranche Splitter (Clean by default)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: palette.canvas,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: palette.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  const Icon(
                                    Icons.pie_chart_outline_rounded,
                                    size: 18,
                                    color: KairoColors.dimeMint,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'ตัวช่วยแบ่งไม้ลงทุนอัตโนมัติ (งบ ฿${KairoFormatters.commaInt(_budgetThb.round())})',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.titleMedium?.copyWith(
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  ),
                                  TextButton.icon(
                                    onPressed: () => setState(
                                      () => _showTrancheSplitter =
                                          !_showTrancheSplitter,
                                    ),
                                    icon: Icon(
                                      _showTrancheSplitter
                                          ? Icons.keyboard_arrow_up_rounded
                                          : Icons.keyboard_arrow_down_rounded,
                                      size: 18,
                                    ),
                                    label: Text(
                                      _showTrancheSplitter ? 'ซ่อน' : 'คำนวณ',
                                    ),
                                  ),
                                ],
                              ),
                              AnimatedSize(
                                duration: const Duration(milliseconds: 220),
                                curve: Curves.easeOutCubic,
                                alignment: Alignment.topCenter,
                                child: !_showTrancheSplitter
                                    ? const SizedBox(
                                        width: double.infinity,
                                        height: 0,
                                      )
                                    : Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: <Widget>[
                                          const SizedBox(height: 10),
                                          Wrap(
                                            spacing: 8,
                                            runSpacing: 8,
                                            crossAxisAlignment:
                                                WrapCrossAlignment.center,
                                            children: <Widget>[
                                              SizedBox(
                                                width: 170,
                                                child: TextField(
                                                  controller: _budgetCtrl,
                                                  keyboardType:
                                                      TextInputType.number,
                                                  onChanged: (String v) {
                                                    final parsed =
                                                        double.tryParse(
                                                      v.replaceAll(',', ''),
                                                    );
                                                    if (parsed != null &&
                                                        parsed >= 100) {
                                                      setState(
                                                        () =>
                                                            _budgetThb = parsed,
                                                      );
                                                    }
                                                  },
                                                  decoration: InputDecoration(
                                                    labelText: 'งบลงทุน (บาท)',
                                                    prefixText: '฿ ',
                                                    isDense: true,
                                                    filled: true,
                                                    fillColor: palette.surface,
                                                    border: OutlineInputBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                        12,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              for (final preset in const <int>[
                                                10000,
                                                50000,
                                                100000,
                                              ])
                                                ActionChip(
                                                  label: Text(
                                                    '฿${KairoFormatters.commaInt(preset)}',
                                                    style: const TextStyle(
                                                      fontSize: 11.5,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                  onPressed: () {
                                                    setState(() {
                                                      _budgetThb =
                                                          preset.toDouble();
                                                      _budgetCtrl.text =
                                                          '$preset';
                                                    });
                                                  },
                                                ),
                                            ],
                                          ),
                                          const SizedBox(height: 10),
                                          Text(
                                            '• ไม้ที่ 1 (40% = ฿${KairoFormatters.commaInt((_budgetThb * 0.4).round())}) สะสมบริเวณ ${fmt(activePlan.entryHigh)}\n'
                                            '• ไม้ที่ 2 (40% = ฿${KairoFormatters.commaInt((_budgetThb * 0.4).round())}) ตั้งรอรับเผื่อย่อที่ ${fmt(activePlan.entryLow)}\n'
                                            '• สำรองเงินสด (20% = ฿${KairoFormatters.commaInt((_budgetThb * 0.2).round())}) เก็บไว้เสริมความอุ่นใจ',
                                            style:
                                                textTheme.bodyMedium?.copyWith(
                                              color: palette.inkPrimary,
                                              height: 1.55,
                                            ),
                                          ),
                                        ],
                                      ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // 5. 5-Axis AI Radar + Bull/Bear Tug-of-War + Strengths
                  LayoutBuilder(
                    builder: (BuildContext context, BoxConstraints box) {
                      final wide = box.maxWidth >= 620;
                      final radarCard = Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: palette.surface,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: palette.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'เรดาร์วิเคราะห์สุขภาพ 5 มิติจาก AI',
                              style: textTheme.titleMedium,
                            ),
                            const SizedBox(height: 6),
                            AiRadarChart5Axis(insight: insight),
                            const SizedBox(height: 8),
                            BullBearPowerBar(bullPct: insight.bullPowerPct),
                          ],
                        ),
                      );

                      final checklistCard = Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: palette.surface,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: palette.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'จุดเด่น & ข้อควรระวังแบบตรงไปตรงมา',
                              style: textTheme.titleMedium,
                            ),
                            const SizedBox(height: 10),
                            ...insight.strengthsThai.map(
                              (String s) => Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    const Icon(
                                      Icons.check_circle_rounded,
                                      size: 17,
                                      color: KairoColors.buyEmerald,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        s,
                                        style: textTheme.bodyMedium?.copyWith(
                                          color: palette.inkPrimary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const Divider(height: 20),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                const Icon(
                                  Icons.shield_outlined,
                                  size: 18,
                                  color: KairoColors.holdAmber,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'ข้อควรระวัง: ${insight.cautionThai}',
                                    style: textTheme.bodyMedium,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );

                      if (wide) {
                        return IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              Expanded(child: radarCard),
                              const SizedBox(width: 18),
                              Expanded(child: checklistCard),
                            ],
                          ),
                        );
                      }
                      return Column(
                        children: <Widget>[
                          radarCard,
                          const SizedBox(height: 16),
                          checklistCard,
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 18),

                  // 5.5 Full-Width Symmetric Fundamentals & 52-Week Price Range
                  VisualFundamentals52wCard(
                    insight: insight,
                    formatPrice: fmt,
                  ),

                  // 6. Real-Time Market News with 1-click Thai Translation
                  if (liveDetail != null && liveDetail.news.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 18),
                    TranslatableAssetNewsCard(
                      symbol: insight.symbol,
                      news: liveDetail.news,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PlanPriceBox extends StatelessWidget {
  const _PlanPriceBox({
    required this.title,
    required this.value,
    required this.accent,
  });

  final String title;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: palette.canvas,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            title,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: palette.inkMuted,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: TextStyle(
              fontFamily: 'Plus Jakarta Sans',
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  const _MetricChip({required this.label, required this.val});

  final String label;
  final String val;

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: palette.canvas,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            label,
            style: TextStyle(fontSize: 10.5, color: palette.inkSubtle),
          ),
          Text(
            val,
            style: TextStyle(
              fontFamily: 'Plus Jakarta Sans',
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: palette.inkPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
