import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/kairo_colors.dart';
import '../../../../core/utils/kairo_formatters.dart';
import '../../../../core/widgets/editorial_grain_overlay.dart';
import '../../../ai_advisor/domain/entities/ai_market_insight.dart';
import '../../../ai_advisor/domain/entities/chart_ai_analysis.dart';
import '../../../ai_advisor/domain/entities/ohlcv_candle.dart';
import '../../../ai_advisor/presentation/providers/ai_insight_providers.dart';
import '../../../ai_advisor/presentation/widgets/ai_chart_analysis_panel.dart';
import '../../../ai_advisor/presentation/widgets/ai_plan_snapshot_dialog.dart';
import '../../../ai_advisor/presentation/widgets/asset_logo_avatar.dart';
import '../../../ai_advisor/presentation/widgets/editorial_trading_interface.dart';
import '../../../ai_advisor/presentation/widgets/kinetic_trading_widgets.dart';
import '../../../ai_advisor/presentation/widgets/tv_chart_widget.dart';
import '../../../ai_advisor/presentation/widgets/visual_fundamentals_and_news.dart';
import '../../../portfolio/presentation/widgets/editorial_trade_journal.dart';
import '../widgets/macro_news_session_radar.dart';

/// Dedicated Leveraged Forex Signal & TP/SL Setup Window.
///
/// Features:
/// - Real-Time Live Candlestick Chart across ALL 5 Forex Timeframes (`M15`, `H1`, `H4`, `D1`, `W1`)
/// - Pro AI Visual Trade Plan Overlay drawn directly on the chart with simple Thai labels
/// - Custom Lot Size Simulator + Leverage up to `1:2,000` showing exact TP1/TP2 profit & SL risk in USD & THB with commas
class ForexSignalModal extends ConsumerStatefulWidget {
  const ForexSignalModal({
    super.key,
    required this.insight,
  });

  final AiMarketInsight insight;

  static Future<void> open(BuildContext context, AiMarketInsight insight) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => ForexSignalModal(insight: insight),
      ),
    );
  }

  @override
  ConsumerState<ForexSignalModal> createState() => _ForexSignalModalState();
}

class _ForexSignalModalState extends ConsumerState<ForexSignalModal> {
  String _selectedTf = '1h';
  int _detailTab = 0; // 0 = แผนเข้า & R:R, 1 = เทคนิค & MTF, 2 = เตือนราคา & ข่าวแรง
  int _selectedPlanIdx = 0; // 15m/1h intraday by default
  double _equityUsd = 1000;
  double _riskPct = 1.0;
  int _leverage = 500;
  double? _customLot; // null = use AI recommended Lot automatically
  bool _copied = false;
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
  Timer? _liveQuoteTimer;
  double? _liveTickPrice;

  static const List<(String key, String label)> _fxTimeframes =
      <(String, String)>[
    ('1m', '1m'),
    ('5m', '5m'),
    ('15m', '15m'),
    ('30m', '30m'),
    ('1h', '1h'),
    ('4h', '4h'),
    ('1d', '1d'),
    ('1w', '1w'),
    ('1mn', '1mn'),
  ];

  @override
  void initState() {
    super.initState();
    _liveQuoteTimer = Timer.periodic(
      const Duration(seconds: 3),
      (_) => _pollLiveTick(),
    );
  }

  @override
  void dispose() {
    _liveQuoteTimer?.cancel();
    super.dispose();
  }

  Future<void> _pollLiveTick() async {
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
    final textTheme = Theme.of(context).textTheme;
    final insight = widget.insight;
    final plan =
        insight.plans[_selectedPlanIdx.clamp(0, insight.plans.length - 1)];
    final usdThb = ref.watch(liveUsdThbRateProvider);

    final isLong = insight.signalDirection == 'LONG';
    final isShort = insight.signalDirection == 'SHORT';
    final signalColor = isLong
        ? KairoColors.buyEmerald
        : isShort
            ? KairoColors.sellCoral
            : KairoColors.holdAmber;
    final signalLabel = isLong
        ? 'BUY / LONG (ฝั่งซื้อ)'
        : isShort
            ? 'SELL / SHORT (ฝั่งขาย)'
            : 'WAIT (รอสัญญาณยืนยัน)';

    String fmt(double v) => KairoFormatters.formatPrice(
          v,
          nativeCurrency: insight.currency,
          displayInThb: false,
          usdThbRate: usdThb,
          quoteCurrency: insight.quoteCurrency,
        );

    final liveDetailAsync = ref.watch(assetLiveDetailProvider(insight.assetId));
    final liveDetail = liveDetailAsync.valueOrNull;
    final currentLivePrice = _liveTickPrice ??
        ((liveDetail != null && liveDetail.livePrice > 0)
            ? liveDetail.livePrice
            : insight.price);

    final candlesAsync = ref.watch(
      assetCandlesProvider(
        AssetChartQuery(assetId: insight.assetId, timeframe: _selectedTf),
      ),
    );

    // Safe Lot Size, TP1/TP2 Profit, SL Risk & Leverage (up to 1:2,000!)
    final riskBudgetUsd = _equityUsd * (_riskPct / 100.0);
    final pipValPerStdLot = insight.symbol.contains('JPY') ? 9.1 : 10.0;
    final effectiveSlPips = math.max(insight.slPips, 8.0);
    final aiRecommendedLot =
        (riskBudgetUsd / (effectiveSlPips * pipValPerStdLot))
            .clamp(0.01, 20.0);
    final activeLot = _customLot ?? aiRecommendedLot;

    final estTp1ProfitUsd = activeLot * insight.tp1Pips * pipValPerStdLot;
    final estTp2ProfitUsd = activeLot * insight.tp2Pips * pipValPerStdLot;
    final estSlLossUsd = activeLot * effectiveSlPips * pipValPerStdLot;

    final notionalUsd = activeLot * 100000.0;
    final marginRequiredUsd = notionalUsd / _leverage;
    final marginPctOfEquity = (marginRequiredUsd / _equityUsd) * 100.0;

    return EditorialGrainOverlay(
      child: Scaffold(
        backgroundColor: palette.canvas,
        appBar: AppBar(
          backgroundColor: palette.surface,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            tooltip: 'กลับหน้าสัญญาณฟอเร็กซ์',
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: Text(
            '${insight.symbol} · ห้องสัญญาณฟอเร็กซ์',
            style: textTheme.titleMedium,
          ),
          actions: <Widget>[
            IconButton(
              tooltip: 'จดแผนลงสมุดเทรด',
              onPressed: () => openQuickTradeJournalDialog(
                context,
                ref,
                symbol: insight.symbol,
                direction: isShort ? 'SHORT' : 'LONG',
                entryPrice: (plan.entryLow + plan.entryHigh) / 2,
                stopLoss: plan.stopLoss,
                takeProfit: plan.takeProfit1,
              ),
              icon: const Icon(Icons.menu_book_rounded, size: 20),
            ),
            IconButton(
              tooltip: 'ติดดาวรายการโปรด',
              onPressed: () => ref
                  .read(watchlistIdsProvider.notifier)
                  .toggle(insight.assetId),
              icon: Icon(
                ref.watch(watchlistIdsProvider).contains(insight.assetId)
                    ? Icons.star_rounded
                    : Icons.star_outline_rounded,
                color: ref.watch(watchlistIdsProvider).contains(insight.assetId)
                    ? KairoColors.holdAmber
                    : palette.inkSubtle,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 14),
              child: FilledButton.tonalIcon(
                onPressed: () {
                  final text = '${insight.symbol} [$signalLabel]\n'
                      'Entry: ${fmt(plan.entryLow)} - ${fmt(plan.entryHigh)}\n'
                      'SL: ${fmt(plan.stopLoss)} (-${KairoFormatters.commaInt(insight.slPips.round())} Pips)\n'
                      'TP1: ${fmt(plan.takeProfit1)} (+${KairoFormatters.commaInt(insight.tp1Pips.round())} Pips)\n'
                      'TP2: ${fmt(plan.takeProfit2)} (+${KairoFormatters.commaInt(insight.tp2Pips.round())} Pips)\n'
                      'Lot: ${activeLot.toStringAsFixed(2)} Lots (Leverage 1:${KairoFormatters.commaInt(_leverage)})\n'
                      'คาดกำไร TP1: +\$${KairoFormatters.commaDouble(estTp1ProfitUsd)}';
                  Clipboard.setData(ClipboardData(text: text));
                  setState(() => _copied = true);
                  Future<void>.delayed(
                    const Duration(seconds: 2),
                    () {
                      if (mounted) setState(() => _copied = false);
                    },
                  );
                },
                icon: Icon(
                  _copied ? Icons.check_rounded : Icons.copy_rounded,
                  size: 16,
                ),
                label: Text(_copied ? 'คัดลอกแล้ว' : 'คัดลอก TP/SL'),
              ),
            ),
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
                  // 1. Signal Header
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Hero(
                        tag: 'kairo-logo-${insight.assetId}',
                        child: AssetLogoAvatar(insight: insight, size: 56),
                      ),
                      const SizedBox(width: 14),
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
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 11,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: signalColor,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    signalLabel,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${insight.name} · ราคาวิ่งสด ${fmt(currentLivePrice)}',
                              style: textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (liveDetail != null) ...<Widget>[
                              const SizedBox(height: 6),
                              Text(
                                'เปิดวัน ${fmt(liveDetail.openPrice)}  ·  สูงสุด ${fmt(liveDetail.dayHigh)}  ·  ต่ำสุด ${fmt(liveDetail.dayLow)}',
                                style: TextStyle(
                                  fontFamily: 'JetBrains Mono',
                                  fontSize: 11.5,
                                  color: palette.inkSubtle,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // 2. Real-Time Multi-Timeframe Forex Candlestick + Pro AI Plan Chart
                  Container(
                    padding: const EdgeInsets.all(18),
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
                                  'กราฟเทรดเรียลไทม์ & แผน AI (${insight.chartPatternThai.split(' (').first})',
                                  style: textTheme.titleMedium,
                                ),
                              ],
                            ),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: <Widget>[
                                InkWell(
                                  onTap: () => setState(
                                    () => _useEditorialChart =
                                        !_useEditorialChart,
                                  ),
                                  borderRadius: BorderRadius.circular(999),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _useEditorialChart
                                          ? KairoColors.dimeMint
                                              .withValues(alpha: 0.14)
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
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: !_useEditorialChart
                                            ? KairoColors.dimeMint
                                            : palette.inkPrimary,
                                      ),
                                    ),
                                  ),
                                ),
                                ..._fxTimeframes.map(((String, String) tf) {
                                  final active = tf.$1 == _selectedTf;
                                  return InkWell(
                                    onTap: () => setState(() {
                                      _selectedTf = tf.$1;
                                    }),
                                    borderRadius: BorderRadius.circular(999),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: active
                                            ? KairoColors.dimeMint
                                            : palette.surfaceSoft,
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        tf.$1,
                                        style: TextStyle(
                                          fontFamily: 'Plus Jakarta Sans',
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800,
                                          color: active
                                              ? Colors.white
                                              : palette.inkMuted,
                                        ),
                                      ),
                                    ),
                                  );
                                }),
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
                          onToggleEma: () =>
                              setState(() => _showEma = !_showEma),
                          onToggleSupportResistance: () => setState(
                            () =>
                                _showSupportResistance = !_showSupportResistance,
                          ),
                          onToggleTrendline: () => setState(
                              () => _showTrendline = !_showTrendline),
                          onToggleTradePlan: () => setState(
                              () => _showTradePlan = !_showTradePlan),
                          onToggleVolume: () =>
                              setState(() => _showVolume = !_showVolume),
                          onToggleDemandSupply: () => setState(
                            () => _showDemandSupply = !_showDemandSupply,
                          ),
                          onToggleFvg: () =>
                              setState(() => _showFvg = !_showFvg),
                          onToggleOrderBlock: () => setState(
                            () => _showOrderBlock = !_showOrderBlock,
                          ),
                          onToggleFibo: () =>
                              setState(() => _showFibo = !_showFibo),
                          onToggleBollinger: () => setState(
                            () => _showBollinger = !_showBollinger,
                          ),
                          onToggleVwap: () =>
                              setState(() => _showVwap = !_showVwap),
                          onToggleSupertrend: () => setState(
                            () => _showSupertrend = !_showSupertrend,
                          ),
                          onTogglePivots: () =>
                              setState(() => _showPivots = !_showPivots),
                        ),
                        const SizedBox(height: 12),
                        candlesAsync.when(
                          loading: () => const SizedBox(
                            height: 360,
                            child: Center(
                              child: CircularProgressIndicator(
                                color: KairoColors.dimeMint,
                              ),
                            ),
                          ),
                          error: (_, __) => const SizedBox(
                            height: 360,
                            child: Center(
                              child: Text('กำลังเตรียมกราฟ TradingView Forex…'),
                            ),
                          ),
                          data: (List<OhlcvCandle> baseCandles) {
                            if (baseCandles.isEmpty) {
                              return const SizedBox(
                                height: 360,
                                child: Center(
                                  child: Text('กำลังโหลดแท่งเทียน…'),
                                ),
                              );
                            }

                            final candles = List<OhlcvCandle>.from(baseCandles);
                            if (currentLivePrice > 0) {
                              final last = candles.last;
                              candles[candles.length - 1] = OhlcvCandle(
                                timestampMs: last.timestampMs,
                                open: last.open,
                                high: math.max(last.high, currentLivePrice),
                                low: math.min(last.low, currentLivePrice),
                                close: currentLivePrice,
                                volume: last.volume,
                              );
                            }

                            final analysis = ChartAiAnalysis.compute(
                              candles,
                              fallbackPrice: currentLivePrice,
                            );

                            final tol =
                                (plan.entryHigh - plan.entryLow).abs() * 0.2 +
                                    (currentLivePrice * 0.0015);
                            final inEntry =
                                currentLivePrice >= (plan.entryLow - tol) &&
                                    currentLivePrice <= (plan.entryHigh + tol);
                            final (String fxEntryStatus, Color fxEntryCol) =
                                inEntry
                                    ? (
                                        '🟢 ถึงจุดเข้า (Entry) แล้ว! พร้อมวางแผนตั้ง SL / TP',
                                        KairoColors.buyEmerald
                                      )
                                    : isShort
                                        ? (
                                            currentLivePrice < plan.entryLow
                                                ? '⏳ ราคาลงนำไปแล้ว รอเด้งขึ้นเข้ากรอบ Entry'
                                                : '⏳ ใกล้กรอบ Entry แล้ว รอแท่งเทียนกลับตัวลง',
                                            KairoColors.holdAmber
                                          )
                                        : (
                                            currentLivePrice > plan.entryHigh
                                                ? '⏳ ราคาวิ่งนำไปแล้ว รอย่อลงเข้ากรอบ Entry'
                                                : '⏳ ใกล้กรอบ Entry แล้ว รอแท่งเทียนกลับตัวขึ้น',
                                            KairoColors.holdAmber
                                          );

                            final decimals =
                                widget.insight.symbol.contains('JPY') ||
                                        widget.insight.symbol.contains('THB') ||
                                        currentLivePrice >= 20
                                    ? 2
                                    : 4;
                            final chartHeight =
                                MediaQuery.sizeOf(context).width >= 900
                                    ? 440.0
                                    : 340.0;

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
                                    color: fxEntryCol.withValues(alpha: 0.10),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: fxEntryCol.withValues(alpha: 0.28),
                                    ),
                                  ),
                                  child: Wrap(
                                    spacing: 10,
                                    runSpacing: 4,
                                    alignment: WrapAlignment.spaceBetween,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: <Widget>[
                                      Text(
                                        fxEntryStatus,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: fxEntryCol,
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
                                  isShort: isShort,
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
                                          showFibonacci:
                                              _showSupportResistance,
                                          showWickRejections: _showTrendline,
                                          showTradePlan: _showTradePlan,
                                        )
                                      : KairoTradingViewChart(
                                          config: KairoTvChartConfig(
                                            assetId: widget.insight.assetId,
                                            category:
                                                widget.insight.category.name,
                                            tf: _selectedTf,
                                            symbol: widget.insight.symbol,
                                            candles: candles,
                                            analysis: analysis,
                                            entryMid: (plan.entryLow +
                                                    plan.entryHigh) /
                                                2,
                                            stopLoss: plan.stopLoss,
                                            tp1: plan.takeProfit1,
                                            tp2: plan.takeProfit2,
                                            decimals: decimals,
                                            isDark: palette.isDark,
                                            showCandles: true,
                                            showEma: _showEma,
                                            showSupportResistance:
                                                _showSupportResistance,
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
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: const <(int, String)>[
                                    (0, 'แผนเข้า & คุ้มเสี่ยง'),
                                    (1, 'เทคนิค & MTF'),
                                    (2, 'เตือนราคา & ข่าวแรง'),
                                  ].map(((int, String) t) {
                                    final active = _detailTab == t.$1;
                                    return ChoiceChip(
                                      label: Text(
                                        t.$2,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: active
                                              ? Colors.white
                                              : palette.inkPrimary,
                                        ),
                                      ),
                                      selected: active,
                                      selectedColor: KairoColors.dimeMint,
                                      onSelected: (_) =>
                                          setState(() => _detailTab = t.$1),
                                    );
                                  }).toList(growable: false),
                                ),
                                const SizedBox(height: 12),
                                if (_detailTab == 0) ...<Widget>[
                                  EditorialActionableTradePanel(
                                    insight: widget.insight,
                                    livePrice: currentLivePrice,
                                    activePlan: plan,
                                    formatPrice: fmt,
                                    isForex: true,
                                  ),
                                  const SizedBox(height: 12),
                                  InteractiveRiskRewardBar(
                                    plan: plan,
                                    usdThbRate: usdThb,
                                    displayInThb:
                                        ref.watch(displayInThbProvider),
                                    isForex: true,
                                    symbol: widget.insight.symbol,
                                  ),
                                ] else if (_detailTab == 1) ...<Widget>[
                                  MultiTimeframeConfluenceStrip(
                                    insight: widget.insight,
                                    analysis: analysis,
                                    selectedTf: _selectedTf,
                                    isForex: true,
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
                                    livePrice: currentLivePrice,
                                    plan: plan,
                                    formatPrice: fmt,
                                  ),
                                  const SizedBox(height: 12),
                                  const MacroNewsSessionRadar(),
                                ],
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(11),
                          decoration: BoxDecoration(
                            color: palette.canvas,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            isShort
                                ? 'คำอธิบายกราฟสำหรับมือใหม่: เส้นประส้ม-ฟ้าคือแผน AI คาดว่าถ้าราคาเด้งขึ้นแถบเข้า (Entry) แล้วไม่ผ่านแนวต้าน จะไหลลงไปทำกำไรที่ TP1 / TP2 (ถ้าทะลุเส้นแดง SL ให้ยอมหยุด)'
                                : 'คำอธิบายกราฟสำหรับมือใหม่: เส้นประฟ้า-เขียวคือแผน AI คาดว่าถ้าราคาย่อมาแถบเข้า (Entry) แล้วรับอยู่ จะดีดขึ้นไปทำกำไรที่ TP1 / TP2 (ถ้าหลุดเส้นแดง SL ให้ยอมหยุด)',
                            style: textTheme.bodyMedium?.copyWith(
                              fontSize: 12,
                              color: palette.inkPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // 3. Timeframe Horizon Switcher + TP/SL Ticket
                  Container(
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
                          'ระดับราคาตั้ง TP / SL ที่แนะนำ (${plan.labelThai})',
                          style: textTheme.titleMedium,
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: List<Widget>.generate(insight.plans.length,
                              (int i) {
                            final p = insight.plans[i];
                            final active = i == _selectedPlanIdx;
                            return InkWell(
                              onTap: () =>
                                  setState(() => _selectedPlanIdx = i),
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: active
                                      ? signalColor
                                      : palette.surfaceSoft,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '${p.labelThai} (${p.timeframeHint})',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: active
                                        ? Colors.white
                                        : palette.inkPrimary,
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: <Widget>[
                            _FxLevelBox(
                              title: 'จุดเข้า (Entry Zone)',
                              val:
                                  '${fmt(plan.entryLow)} – ${fmt(plan.entryHigh)}',
                              sub: 'รอแท่งเทียนยืนยัน',
                              color: palette.inkPrimary,
                            ),
                            _FxLevelBox(
                              title: 'ตัดขาดทุน (SL)',
                              val: fmt(plan.stopLoss),
                              sub:
                                  '-${KairoFormatters.commaInt(insight.slPips.round())} Pips',
                              color: KairoColors.sellCoral,
                            ),
                            _FxLevelBox(
                              title: 'เป้าทำกำไร 1 (TP1)',
                              val: fmt(plan.takeProfit1),
                              sub:
                                  '+${KairoFormatters.commaInt(insight.tp1Pips.round())} Pips (R:R 1:${plan.riskReward})',
                              color: KairoColors.buyEmerald,
                            ),
                            _FxLevelBox(
                              title: 'เป้าทำกำไร 2 (TP2)',
                              val: fmt(plan.takeProfit2),
                              sub:
                                  '+${KairoFormatters.commaInt(insight.tp2Pips.round())} Pips',
                              color: KairoColors.dimeTeal,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // 4. Custom Lot Size + TP1/TP2 Profit Estimator + Leverage up to 1:2,000
                  LayoutBuilder(
                    builder: (BuildContext context, BoxConstraints box) {
                      final wide = box.maxWidth >= 660;
                      final lotBox = Container(
                        padding: const EdgeInsets.all(18),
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
                              runSpacing: 6,
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: <Widget>[
                                Text(
                                  'จำลองใส่ Lot & Leverage (สูงสุด 1:2,000)',
                                  style: textTheme.titleMedium,
                                ),
                                if (_customLot != null)
                                  TextButton(
                                    onPressed: () =>
                                        setState(() => _customLot = null),
                                    child: const Text('ใช้ Lot แนะนำ AI'),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),

                            // Custom Lot Slider
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: <Widget>[
                                Text(
                                  _customLot == null
                                      ? 'ขนาด Lot (AI แนะนำอัตโนมัติ)'
                                      : 'ขนาด Lot ที่คุณเลือกเอง',
                                ),
                                Text(
                                  '${activeLot.toStringAsFixed(2)} Lots',
                                  style: const TextStyle(
                                    fontFamily: 'Plus Jakarta Sans',
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: KairoColors.dimeMint,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            TextFormField(
                              key: ValueKey<String>(
                                'fx-lot-${activeLot.toStringAsFixed(2)}',
                              ),
                              initialValue: activeLot.toStringAsFixed(2),
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              onFieldSubmitted: (String txt) {
                                final v =
                                    double.tryParse(txt.replaceAll(',', ''));
                                if (v != null && v > 0) {
                                  setState(
                                    () => _customLot = v.clamp(0.01, 50.0),
                                  );
                                }
                              },
                              style: const TextStyle(
                                fontFamily: 'JetBrains Mono',
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                              decoration: InputDecoration(
                                suffixText: 'Lots (กด Enter)',
                                isDense: true,
                                filled: true,
                                fillColor: palette.surfaceSoft,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),

                            // Equity & Risk % (Quick chips instead of confusing sliders)
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: <Widget>[
                                const Text('ทุนในพอร์ต (Equity)'),
                                Text(
                                  '\$${KairoFormatters.commaInt(_equityUsd.round())} (฿${KairoFormatters.commaInt((_equityUsd * usdThb).round())})',
                                  style: const TextStyle(
                                    fontFamily: 'JetBrains Mono',
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: const <double>[
                                500,
                                1000,
                                3000,
                                5000,
                                10000,
                              ].map((double eq) {
                                final active = (_equityUsd - eq).abs() < 1;
                                return ChoiceChip(
                                  label: Text('\$${KairoFormatters.commaInt(eq.round())}'),
                                  selected: active,
                                  onSelected: (_) =>
                                      setState(() => _equityUsd = eq),
                                );
                              }).toList(growable: false),
                            ),
                            const SizedBox(height: 10),

                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: <Widget>[
                                const Text('งบเสี่ยงสูงสุดต่อไม้ (% Risk)'),
                                Text(
                                  '${_riskPct.toStringAsFixed(1)}% (\$${KairoFormatters.commaDouble(riskBudgetUsd)})',
                                  style: const TextStyle(
                                    fontFamily: 'JetBrains Mono',
                                    fontWeight: FontWeight.w800,
                                    color: KairoColors.holdAmber,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: const <double>[0.5, 1.0, 2.0, 3.0]
                                  .map((double rk) {
                                final active = (_riskPct - rk).abs() < 0.05;
                                return ChoiceChip(
                                  label: Text('${rk.toStringAsFixed(1)}%'),
                                  selected: active,
                                  onSelected: (_) =>
                                      setState(() => _riskPct = rk),
                                );
                              }).toList(growable: false),
                            ),

                            const SizedBox(height: 4),
                            Text(
                              'เลือก Leverage (สูงสุด 1:2,000)',
                              style: textTheme.labelMedium,
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: <int>[100, 200, 500, 1000, 2000]
                                  .map((int lev) {
                                final active = lev == _leverage;
                                return ChoiceChip(
                                  label: Text(
                                    '1:${KairoFormatters.commaInt(lev)}',
                                  ),
                                  selected: active,
                                  onSelected: (_) =>
                                      setState(() => _leverage = lev),
                                );
                              }).toList(growable: false),
                            ),

                            const SizedBox(height: 14),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: palette.mintSoft,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    'ผลลัพธ์ถ้าออก ${activeLot.toStringAsFixed(2)} Lots:',
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                      color: KairoColors.dimeMintDeep,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '• ถึง TP1 ได้กำไร ~ +\$${KairoFormatters.commaDouble(estTp1ProfitUsd)} (+฿${KairoFormatters.commaInt((estTp1ProfitUsd * usdThb).round())})\n'
                                    '• ถึง TP2 ได้กำไร ~ +\$${KairoFormatters.commaDouble(estTp2ProfitUsd)} (+฿${KairoFormatters.commaInt((estTp2ProfitUsd * usdThb).round())})\n'
                                    '• โดน SL ขาดทุน ~ -\$${KairoFormatters.commaDouble(estSlLossUsd)} (-฿${KairoFormatters.commaInt((estSlLossUsd * usdThb).round())})\n'
                                    '• Margin ที่ใช้ (1:${KairoFormatters.commaInt(_leverage)}): \$${KairoFormatters.commaDouble(marginRequiredUsd)} (${marginPctOfEquity.toStringAsFixed(1)}% ของทุน)',
                                    style: textTheme.bodyMedium?.copyWith(
                                      fontSize: 12.5,
                                      height: 1.55,
                                      color: palette.inkPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );

                      final confluenceBox = Container(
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
                              'เช็กลิสต์ AI 6 ปัจจัย (${insight.confluencePassed}/${insight.confluenceTotal} ผ่านเกณฑ์)',
                              style: textTheme.titleMedium,
                            ),
                            const SizedBox(height: 10),
                            ...insight.confluenceChecks.map(
                              ((String label, bool passed) c) => Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Row(
                                  children: <Widget>[
                                    Icon(
                                      c.$2
                                          ? Icons.check_circle_rounded
                                          : Icons.radio_button_unchecked_rounded,
                                      size: 18,
                                      color: c.$2
                                          ? KairoColors.buyEmerald
                                          : palette.inkSubtle,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        c.$1,
                                        style: textTheme.bodyMedium?.copyWith(
                                          color: c.$2
                                              ? palette.inkPrimary
                                              : palette.inkMuted,
                                          fontWeight: c.$2
                                              ? FontWeight.w600
                                              : FontWeight.w400,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const Divider(height: 18),
                            Text(
                              'ขั้นตอนทำตามสัญญาณแบบเข้าใจง่าย:',
                              style: textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            ...plan.stepGuideThai.map(
                              (String s) => Padding(
                                padding: const EdgeInsets.only(bottom: 5),
                                child: Text(
                                  '• $s',
                                  style: textTheme.bodyMedium?.copyWith(
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );

                      if (wide) {
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Expanded(child: lotBox),
                            const SizedBox(width: 16),
                            Expanded(child: confluenceBox),
                          ],
                        );
                      }
                      return Column(
                        children: <Widget>[
                          lotBox,
                          const SizedBox(height: 16),
                          confluenceBox,
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 18),
                  VisualFundamentals52wCard(
                    insight: insight,
                    formatPrice: fmt,
                  ),
                  const SizedBox(height: 18),
                  ref.watch(assetLiveDetailProvider(insight.assetId)).maybeWhen(
                        data: (liveDetail) => liveDetail.news.isNotEmpty
                            ? TranslatableAssetNewsCard(
                                symbol: insight.symbol,
                                news: liveDetail.news,
                              )
                            : const SizedBox.shrink(),
                        orElse: () => const SizedBox.shrink(),
                      ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FxLevelBox extends StatelessWidget {
  const _FxLevelBox({
    required this.title,
    required this.val,
    required this.sub,
    required this.color,
  });

  final String title;
  final String val;
  final String sub;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
      decoration: BoxDecoration(
        color: palette.canvas,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(title, style: TextStyle(fontSize: 11, color: palette.inkMuted)),
          const SizedBox(height: 2),
          Text(
            val,
            style: TextStyle(
              fontFamily: 'Plus Jakarta Sans',
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          Text(
            sub,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color.withValues(alpha: 0.85),
            ),
          ),
        ],
      ),
    );
  }
}
