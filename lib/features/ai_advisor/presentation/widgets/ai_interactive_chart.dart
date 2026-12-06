import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/kairo_colors.dart';
import '../../../../core/utils/kairo_formatters.dart';
import '../../domain/entities/ai_market_insight.dart';
import '../../domain/entities/chart_ai_analysis.dart';
import '../../domain/entities/ohlcv_candle.dart';
import '../providers/ai_insight_providers.dart';
import 'ai_chart_analysis_panel.dart';
import 'ai_plan_snapshot_dialog.dart';
import 'editorial_trading_interface.dart';
import 'kinetic_trading_widgets.dart';
import 'tv_chart_widget.dart';

/// Interactive Real-Time AI Price & Trade Plan Chart for Stocks, ETFs, Gold & Crypto.
class AiInteractiveChart extends ConsumerStatefulWidget {
  const AiInteractiveChart({
    super.key,
    required this.insight,
    required this.activePlan,
  });

  final AiMarketInsight insight;
  final AiHorizonPlan activePlan;

  @override
  ConsumerState<AiInteractiveChart> createState() => _AiInteractiveChartState();
}

class _AiInteractiveChartState extends ConsumerState<AiInteractiveChart> {
  static const List<(String key, String label)> _timeframes =
      <(String, String)>[
    ('1W', '1 สัปดาห์'),
    ('1M', '1 เดือน'),
    ('3M', '3 เดือน'),
    ('6M', '6 เดือน'),
    ('1Y', '1 ปี'),
  ];

  String _selectedTf = '3M';
  int _detailTab = 0; // 0 = แผนเข้า & R:R, 1 = เทคนิค & MTF, 2 = เตือนราคา
  bool _showCandles = true;
  bool _useEditorialChart = false;
  bool _showEma = true;
  bool _showSupportResistance = true;
  bool _showTrendline = true;
  bool _showTradePlan = true;
  bool _showVolume = true;
  bool _showDemandSupply = false;
  bool _showFvg = false;
  bool _showOrderBlock = false;
  bool _showFibo = true;
  bool _showBollinger = false;
  bool _showVwap = false;
  bool _showSupertrend = false;
  bool _showPivots = false;
  Timer? _liveTimer;
  double? _liveTickPrice;

  @override
  void initState() {
    super.initState();
    _liveTimer = Timer.periodic(
      const Duration(seconds: 2),
      (_) => _pollLiveQuote(),
    );
  }

  @override
  void dispose() {
    _liveTimer?.cancel();
    super.dispose();
  }

  Future<void> _pollLiveQuote() async {
    final px = await ref
        .read(aiAdvisorRepositoryProvider)
        .getLiveQuote(asset: widget.insight);
    if (mounted && px != null && px > 0) {
      setState(() => _liveTickPrice = px);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    final displayInThb = ref.watch(displayInThbProvider);
    final usdThb = ref.watch(liveUsdThbRateProvider);
    final candlesAsync = ref.watch(
      assetCandlesProvider(
        AssetChartQuery(
          assetId: widget.insight.assetId,
          timeframe: _selectedTf,
        ),
      ),
    );

    String fmt(double p) => KairoFormatters.formatPrice(
          p,
          nativeCurrency: widget.insight.currency,
          displayInThb: displayInThb,
          usdThbRate: usdThb,
          quoteCurrency: widget.insight.quoteCurrency,
        );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(24),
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
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: KairoColors.buyEmerald,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'กราฟราคาเรียลไทม์ & แผน AI มืออาชีพ',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontSize: 14.5,
                        ),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  InkWell(
                    onTap: () => setState(
                      () => _useEditorialChart = !_useEditorialChart,
                    ),
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: _useEditorialChart
                            ? KairoColors.dimeMint.withValues(alpha: 0.14)
                            : palette.surfaceSoft,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: _useEditorialChart
                              ? KairoColors.dimeMint
                              : palette.border,
                        ),
                      ),
                      child: Text(
                        _useEditorialChart
                            ? 'สลับเป็น TradingView'
                            : 'TradingView · สด',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: !_useEditorialChart
                              ? KairoColors.dimeMint
                              : palette.inkPrimary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  InkWell(
                    onTap: () => setState(() => _showCandles = !_showCandles),
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                  decoration: BoxDecoration(
                    color: palette.surfaceSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    _showCandles ? 'กราฟ: แท่งเทียน' : 'กราฟ: เส้นสมูท',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: palette.inkPrimary,
                    ),
                  ),
                ),
              ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          AiChartLayerToggles(
            showEma: _showEma,
            showSupportResistance: _showSupportResistance,
            showTrendline: _showTrendline,
            showTradePlan: _showTradePlan,
            showVolume: _showVolume,
            showDemandSupply: _showDemandSupply,
            showFvg: _showFvg,
            showOrderBlock: _showOrderBlock,
            showFibo: _showFibo,
            showBollinger: _showBollinger,
            showVwap: _showVwap,
            showSupertrend: _showSupertrend,
            showPivots: _showPivots,
            onToggleEma: () => setState(() => _showEma = !_showEma),
            onToggleSupportResistance: () => setState(
              () => _showSupportResistance = !_showSupportResistance,
            ),
            onToggleTrendline: () =>
                setState(() => _showTrendline = !_showTrendline),
            onToggleTradePlan: () =>
                setState(() => _showTradePlan = !_showTradePlan),
            onToggleVolume: () => setState(() => _showVolume = !_showVolume),
            onToggleDemandSupply: () =>
                setState(() => _showDemandSupply = !_showDemandSupply),
            onToggleFvg: () => setState(() => _showFvg = !_showFvg),
            onToggleOrderBlock: () =>
                setState(() => _showOrderBlock = !_showOrderBlock),
            onToggleFibo: () => setState(() => _showFibo = !_showFibo),
            onToggleBollinger: () =>
                setState(() => _showBollinger = !_showBollinger),
            onToggleVwap: () => setState(() => _showVwap = !_showVwap),
            onToggleSupertrend: () =>
                setState(() => _showSupertrend = !_showSupertrend),
            onTogglePivots: () => setState(() => _showPivots = !_showPivots),
          ),
          const SizedBox(height: 12),

          candlesAsync.when(
            loading: () => const SizedBox(
              height: 360,
              child: Center(
                child: CircularProgressIndicator(color: KairoColors.dimeMint),
              ),
            ),
            error: (_, __) => SizedBox(
              height: 360,
              child: Center(
                child: Text(
                  'กำลังเตรียมกราฟ TradingView & AI…',
                  style: TextStyle(color: palette.inkMuted),
                ),
              ),
            ),
            data: (List<OhlcvCandle> baseCandles) {
              if (baseCandles.isEmpty) return const SizedBox.shrink();

              final candles = List<OhlcvCandle>.from(baseCandles);
              final livePx = _liveTickPrice ?? widget.insight.price;
              if (livePx > 0) {
                final last = candles.last;
                candles[candles.length - 1] = OhlcvCandle(
                  timestampMs: last.timestampMs,
                  open: last.open,
                  high: math.max(last.high, livePx),
                  low: math.min(last.low, livePx),
                  close: livePx,
                  volume: last.volume,
                );
              }

              final analysis = ChartAiAnalysis.compute(
                candles,
                fallbackPrice: livePx,
              );
              final plan = widget.activePlan;
              final tol = (plan.entryHigh - plan.entryLow).abs() * 0.15 +
                  (livePx * 0.0025);
              final inEntry = livePx >= (plan.entryLow - tol) &&
                  livePx <= (plan.entryHigh + tol);
              final aboveTp1 = livePx >= plan.takeProfit1;
              final belowSl = livePx <= plan.stopLoss;

              final (String entryStatusText, Color entryStatusColor) = belowSl
                  ? ('🔴 หลุดจุดระวัง SL แล้ว รอดูฐานใหม่', KairoColors.sellCoral)
                  : aboveTp1
                      ? ('🎯 ทะลุเป้า TP1 แล้ว ระวังไล่ราคา', KairoColors.dimeTeal)
                      : inEntry
                          ? ('🟢 ถึงจุดเข้า (Entry) แล้ว!', KairoColors.buyEmerald)
                          : (
                              '⏳ ยังไม่ถึงจุดเข้า (รอย่อเข้ากรอบ Entry)',
                              KairoColors.holdAmber,
                            );

              final decimals = livePx >= 100
                  ? 2
                  : livePx >= 1
                      ? 2
                      : 4;
              final chartHeight =
                  MediaQuery.sizeOf(context).width >= 900 ? 440.0 : 340.0;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: entryStatusColor.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: entryStatusColor.withValues(alpha: 0.28),
                      ),
                    ),
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        Text(
                          entryStatusText,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: entryStatusColor,
                          ),
                        ),
                        Text(
                          'Entry ${fmt(plan.entryLow)}–${fmt(plan.entryHigh)} · SL ${fmt(plan.stopLoss)} · TP1 ${fmt(plan.takeProfit1)}',
                          style: TextStyle(
                            fontFamily: 'JetBrains Mono',
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: palette.inkPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  AiPlanTimingAndSnapshotBar(
                    insight: widget.insight,
                    candles: candles,
                    analysis: analysis,
                    plan: plan,
                    timeframe: _selectedTf,
                    formatPrice: fmt,
                    isShort: false,
                    showDemandSupply: _showDemandSupply,
                    showFvg: _showFvg,
                    showOrderBlock: _showOrderBlock,
                    showFibo: _showFibo,
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: chartHeight,
                    width: double.infinity,
                    child: _useEditorialChart
                        ? EditorialFibonacciWickChart(
                            candles: candles,
                            analysis: analysis,
                            plan: plan,
                            formatPrice: fmt,
                            showEma: _showEma,
                            showFibonacci: _showSupportResistance,
                            showWickRejections: _showTrendline,
                            showTradePlan: _showTradePlan,
                          )
                        : KairoTradingViewChart(
                            config: KairoTvChartConfig(
                              assetId: widget.insight.assetId,
                              category: widget.insight.category.name,
                              tf: _selectedTf,
                              symbol: widget.insight.symbol,
                              candles: candles,
                              analysis: analysis,
                              entryMid: (plan.entryLow + plan.entryHigh) / 2,
                              stopLoss: plan.stopLoss,
                              tp1: plan.takeProfit1,
                              tp2: plan.takeProfit2,
                              decimals: decimals,
                              isDark: palette.isDark,
                              showCandles: _showCandles,
                              showEma: _showEma,
                              showSupportResistance: _showSupportResistance,
                              showTrendline: _showTrendline,
                              showTradePlan: _showTradePlan,
                              showVolume: _showVolume,
                              showDemandSupply: _showDemandSupply,
                              showFvg: _showFvg,
                              showOrderBlock: _showOrderBlock,
                              showFibo: _showFibo,
                              showBollinger: _showBollinger,
                              showVwap: _showVwap,
                              showSupertrend: _showSupertrend,
                              showPivots: _showPivots,
                            ),
                          ),
                  ),
                  const SizedBox(height: 14),
                  // Clean 3-Tab Switcher so screen stays calm & uncluttered
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: const <(int, String)>[
                      (0, 'แผนเข้า & คุ้มเสี่ยง'),
                      (1, 'เทคนิค & MTF'),
                      (2, 'ระยะเข้า & แจ้งเตือน'),
                    ].map(((int, String) t) {
                      final active = _detailTab == t.$1;
                      return ChoiceChip(
                        label: Text(
                          t.$2,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: active ? Colors.white : palette.inkPrimary,
                          ),
                        ),
                        selected: active,
                        selectedColor: KairoColors.dimeMint,
                        onSelected: (_) => setState(() => _detailTab = t.$1),
                      );
                    }).toList(growable: false),
                  ),
                  const SizedBox(height: 12),
                  if (_detailTab == 0) ...<Widget>[
                    EditorialActionableTradePanel(
                      insight: widget.insight,
                      livePrice: livePx,
                      activePlan: plan,
                      formatPrice: fmt,
                      isForex: false,
                    ),
                    const SizedBox(height: 12),
                    InteractiveRiskRewardBar(
                      plan: plan,
                      usdThbRate: usdThb,
                      displayInThb: displayInThb,
                      isForex: false,
                    ),
                  ] else if (_detailTab == 1) ...<Widget>[
                    MultiTimeframeConfluenceStrip(
                      insight: widget.insight,
                      analysis: analysis,
                      selectedTf: _selectedTf,
                      isForex: false,
                      onSelectTimeframe: (String tf) =>
                          setState(() => _selectedTf = tf),
                    ),
                    const SizedBox(height: 12),
                    AiChartAnalysisSummaryCard(
                      analysis: analysis,
                      formatPrice: fmt,
                    ),
                  ] else ...<Widget>[
                    EntryProximityAlertRail(
                      insight: widget.insight,
                      livePrice: livePx,
                      plan: plan,
                      formatPrice: fmt,
                    ),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: _timeframes.map(((String, String) tf) {
              final selected = tf.$1 == _selectedTf;
              return InkWell(
                onTap: () => setState(() => _selectedTf = tf.$1),
                borderRadius: BorderRadius.circular(999),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: selected
                        ? KairoColors.dimeMint
                        : palette.surfaceSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    tf.$2,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : palette.inkMuted,
                    ),
                  ),
                ),
              );
            }).toList(growable: false),
          ),
        ],
      ),
    );
  }
}
