import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/kairo_colors.dart';
import '../../../../core/utils/kairo_formatters.dart';
import '../../../ai_advisor/domain/entities/ai_engine_type.dart';
import '../../../ai_advisor/domain/entities/ai_market_insight.dart';
import '../../../ai_advisor/domain/entities/chart_ai_analysis.dart';
import '../../../ai_advisor/domain/entities/ohlcv_candle.dart';
import '../../../ai_advisor/presentation/providers/ai_insight_providers.dart';
import '../../../ai_advisor/presentation/screens/insight_story_dialog.dart';
import '../../../ai_advisor/presentation/widgets/ai_chart_analysis_panel.dart';
import '../../../ai_advisor/presentation/widgets/asset_logo_avatar.dart';
import '../../../ai_advisor/presentation/widgets/tv_chart_widget.dart';
import '../../../forex/presentation/screens/forex_signal_modal.dart';

/// Multi-Chart Split View Workspace:
/// Monitor 2 or 4 live TradingView charts simultaneously on one screen,
/// with independent asset pickers, timeframes, real-time ticks, and AI overlays.
class MultiChartSplitScreen extends ConsumerStatefulWidget {
  const MultiChartSplitScreen({super.key});

  @override
  ConsumerState<MultiChartSplitScreen> createState() =>
      _MultiChartSplitScreenState();
}

class _MultiChartSplitScreenState extends ConsumerState<MultiChartSplitScreen> {
  int _paneCount = 2; // 2 (side-by-side) or 4 (2x2 grid)
  bool _showEma = true;
  bool _showSupportResistance = true;
  bool _showTrendline = true;
  bool _showTradePlan = true;
  bool _showVolume = true;

  final List<String> _slotAssetIds = <String>[
    'EUR/USD',
    'NVDA',
    'BTC',
    'GOLD96.5',
  ];

  void _applyPreset(List<String> ids) {
    setState(() {
      for (int i = 0; i < math.min(ids.length, _slotAssetIds.length); i++) {
        _slotAssetIds[i] = ids[i];
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final allAsync = ref.watch(allAiInsightsProvider);
    final allItems = allAsync.valueOrNull ?? const <AiMarketInsight>[];

    AiMarketInsight? resolveItem(int idx) {
      if (allItems.isEmpty) return null;
      final target = _slotAssetIds[idx].toUpperCase();
      for (final item in allItems) {
        if (item.assetId.toUpperCase() == target ||
            item.symbol.toUpperCase() == target) {
          return item;
        }
      }
      return allItems[idx % allItems.length];
    }

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: KairoResponsive.maxContentWidth(context),
        ),
        child: SingleChildScrollView(
          padding: KairoResponsive.pagePadding(context, top: 24, bottom: 88),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              // Header + 2/4 Split Switcher + Presets
              Wrap(
                spacing: 14,
                runSpacing: 12,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.end,
                children: <Widget>[
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'MULTI-CHART SPLIT VIEW · TRADINGVIEW PRO WORKSPACE',
                        style: textTheme.labelMedium?.copyWith(
                          color: palette.mintAccent,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.7,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'ดูหลายกราฟ TradingView พร้อมกัน',
                        style: textTheme.displaySmall,
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: palette.surface,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: palette.border),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            _LayoutModePill(
                              label: '2 กราฟ',
                              icon: Icons.view_column_rounded,
                              active: _paneCount == 2,
                              onTap: () => setState(() => _paneCount = 2),
                            ),
                            _LayoutModePill(
                              label: '4 กราฟ (2×2)',
                              icon: Icons.grid_view_rounded,
                              active: _paneCount == 4,
                              onTap: () => setState(() => _paneCount = 4),
                            ),
                          ],
                        ),
                      ),
                      _PresetChip(
                        label: 'ชุดยอดฮิต',
                        onTap: () => _applyPreset(const <String>[
                          'EUR/USD',
                          'NVDA',
                          'BTC',
                          'GOLD96.5',
                        ]),
                      ),
                      _PresetChip(
                        label: '4 คู่เงิน Forex',
                        onTap: () => _applyPreset(const <String>[
                          'EUR/USD',
                          'GBP/USD',
                          'USD/JPY',
                          'USD/THB',
                        ]),
                      ),
                      _PresetChip(
                        label: '4 หุ้นสหรัฐฯ',
                        onTap: () => _applyPreset(const <String>[
                          'NVDA',
                          'AAPL',
                          'MSFT',
                          'TSLA',
                        ]),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Global AI Layer Toggles synced across all visible charts
              AiChartLayerToggles(
                showEma: _showEma,
                showSupportResistance: _showSupportResistance,
                showTrendline: _showTrendline,
                showTradePlan: _showTradePlan,
                showVolume: _showVolume,
                onToggleEma: () => setState(() => _showEma = !_showEma),
                onToggleSupportResistance: () => setState(
                  () => _showSupportResistance = !_showSupportResistance,
                ),
                onToggleTrendline: () =>
                    setState(() => _showTrendline = !_showTrendline),
                onToggleTradePlan: () =>
                    setState(() => _showTradePlan = !_showTradePlan),
                onToggleVolume: () =>
                    setState(() => _showVolume = !_showVolume),
              ),
              const SizedBox(height: 16),

              if (allItems.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 64),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: KairoColors.dimeMint,
                    ),
                  ),
                )
              else
                LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints box) {
                    final twoCols = box.maxWidth >= 860;
                    const gap = 16.0;
                    final paneW =
                        twoCols ? (box.maxWidth - gap) / 2 : box.maxWidth;
                    final paneChartH = _paneCount == 2 ? 430.0 : 340.0;

                    return Wrap(
                      spacing: gap,
                      runSpacing: gap,
                      children: List<Widget>.generate(_paneCount, (int idx) {
                        final item = resolveItem(idx);
                        if (item == null) return const SizedBox.shrink();
                        return SizedBox(
                          width: paneW,
                          child: _SplitChartPane(
                            key: ValueKey<String>('pane-$idx-${item.assetId}'),
                            insight: item,
                            allItems: allItems,
                            chartHeight: paneChartH,
                            showEma: _showEma,
                            showSupportResistance: _showSupportResistance,
                            showTrendline: _showTrendline,
                            showTradePlan: _showTradePlan,
                            showVolume: _showVolume,
                            onChangeAsset: (String nextId) =>
                                setState(() => _slotAssetIds[idx] = nextId),
                          ),
                        );
                      }),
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

class _SplitChartPane extends ConsumerStatefulWidget {
  const _SplitChartPane({
    super.key,
    required this.insight,
    required this.allItems,
    required this.chartHeight,
    required this.showEma,
    required this.showSupportResistance,
    required this.showTrendline,
    required this.showTradePlan,
    required this.showVolume,
    required this.onChangeAsset,
  });

  final AiMarketInsight insight;
  final List<AiMarketInsight> allItems;
  final double chartHeight;
  final bool showEma;
  final bool showSupportResistance;
  final bool showTrendline;
  final bool showTradePlan;
  final bool showVolume;
  final ValueChanged<String> onChangeAsset;

  @override
  ConsumerState<_SplitChartPane> createState() => _SplitChartPaneState();
}

class _SplitChartPaneState extends ConsumerState<_SplitChartPane> {
  late String _selectedTf;
  Timer? _tickTimer;
  double? _liveTickPrice;

  bool get _isIntradayAsset =>
      widget.insight.category == KairoAssetCategory.forex ||
      widget.insight.category == KairoAssetCategory.crypto;

  List<String> get _tfChoices => _isIntradayAsset
      ? const <String>['15m', '1h', '4h', '1d']
      : const <String>['1W', '1M', '3M', '1Y'];

  @override
  void initState() {
    super.initState();
    _selectedTf = _isIntradayAsset ? '1h' : '3M';
    _tickTimer = Timer.periodic(
      const Duration(seconds: 3),
      (_) => _pollTick(),
    );
  }

  @override
  void dispose() {
    _tickTimer?.cancel();
    super.dispose();
  }

  Future<void> _pollTick() async {
    final px = await ref
        .read(aiAdvisorRepositoryProvider)
        .getLiveQuote(asset: widget.insight);
    if (mounted && px != null && px > 0) {
      setState(() => _liveTickPrice = px);
    }
  }

  Future<void> _openAssetPicker() async {
    final searchCtrl = TextEditingController();
    var query = '';
    await showDialog<void>(
      context: context,
      builder: (BuildContext ctx) {
        final palette = KairoPalette.of(ctx);
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setLocal) {
            final q = query.trim().toLowerCase();
            final list = (q.isEmpty
                    ? widget.allItems
                    : widget.allItems.where(
                        (AiMarketInsight i) =>
                            i.symbol.toLowerCase().contains(q) ||
                            i.name.toLowerCase().contains(q) ||
                            i.category.shortThai.toLowerCase().contains(q),
                      ))
                .take(30)
                .toList(growable: false);

            return Dialog(
              backgroundColor: palette.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              child: ConstrainedBox(
                constraints:
                    const BoxConstraints(maxWidth: 460, maxHeight: 500),
                child: Column(
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: TextField(
                        controller: searchCtrl,
                        autofocus: true,
                        onChanged: (String v) => setLocal(() => query = v),
                        decoration: InputDecoration(
                          hintText: 'เลือกสินทรัพย์สำหรับช่องกราฟนี้…',
                          prefixIcon: const Icon(Icons.search_rounded),
                          isDense: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        itemCount: list.length,
                        itemBuilder: (_, int i) {
                          final item = list[i];
                          return ListTile(
                            dense: true,
                            leading: AssetLogoAvatar(insight: item, size: 30),
                            title: Text(
                              '${item.symbol} · ${item.name}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              item.category.shortThai,
                              style: const TextStyle(fontSize: 11),
                            ),
                            onTap: () {
                              Navigator.of(ctx).pop();
                              widget.onChangeAsset(item.assetId);
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    searchCtrl.dispose();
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

    final livePx = _liveTickPrice ?? widget.insight.price;
    final up = widget.insight.changePct >= 0;
    final chgCol = up ? KairoColors.buyEmerald : KairoColors.sellCoral;
    final plan = widget.insight.plans.first;
    final pxStr = KairoFormatters.formatPrice(
      livePx,
      nativeCurrency: widget.insight.currency,
      displayInThb: displayInThb,
      usdThbRate: usdThb,
      quoteCurrency: widget.insight.quoteCurrency,
    );

    final decimals = widget.insight.symbol.contains('JPY') ||
            widget.insight.symbol.contains('THB') ||
            livePx >= 20
        ? 2
        : 4;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // Top Pane Toolbar: Asset Picker + Live Price + Timeframes + Expand
          Row(
            children: <Widget>[
              InkWell(
                onTap: _openAssetPicker,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  decoration: BoxDecoration(
                    color: palette.surfaceSoft,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: palette.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      AssetLogoAvatar(insight: widget.insight, size: 24),
                      const SizedBox(width: 7),
                      Text(
                        widget.insight.symbol,
                        style: TextStyle(
                          fontFamily: 'JetBrains Mono',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: palette.inkPrimary,
                        ),
                      ),
                      const SizedBox(width: 3),
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 16,
                        color: palette.inkMuted,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Text(
                      pxStr,
                      style: TextStyle(
                        fontFamily: 'Newsreader',
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: palette.inkPrimary,
                      ),
                    ),
                    Text(
                      KairoFormatters.formatSignedPct(widget.insight.changePct),
                      style: TextStyle(
                        fontFamily: 'JetBrains Mono',
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: chgCol,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'เปิดหน้าเต็ม & เครื่องคำนวณ',
                onPressed: () {
                  if (widget.insight.category == KairoAssetCategory.forex) {
                    ForexSignalModal.open(context, widget.insight);
                  } else {
                    InsightStoryPage.open(context, widget.insight);
                  }
                },
                icon: Icon(
                  Icons.open_in_full_rounded,
                  size: 17,
                  color: palette.inkMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 5,
            runSpacing: 5,
            children: _tfChoices.map((String tf) {
              final active = tf == _selectedTf;
              return InkWell(
                onTap: () => setState(() => _selectedTf = tf),
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: active ? KairoColors.dimeMint : palette.surfaceSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    tf,
                    style: TextStyle(
                      fontFamily: 'JetBrains Mono',
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: active ? Colors.white : palette.inkMuted,
                    ),
                  ),
                ),
              );
            }).toList(growable: false),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: widget.chartHeight,
            width: double.infinity,
            child: candlesAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: KairoColors.dimeMint),
              ),
              error: (_, __) => Center(
                child: Text(
                  'กำลังเชื่อมต่อกราฟ ${widget.insight.symbol}…',
                  style: TextStyle(color: palette.inkMuted),
                ),
              ),
              data: (List<OhlcvCandle> baseCandles) {
                if (baseCandles.isEmpty) return const SizedBox.shrink();
                final candles = List<OhlcvCandle>.from(baseCandles);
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
                return KairoTradingViewChart(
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
                    showCandles: true,
                    showEma: widget.showEma,
                    showSupportResistance: widget.showSupportResistance,
                    showTrendline: widget.showTrendline,
                    showTradePlan: widget.showTradePlan,
                    showVolume: widget.showVolume,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _LayoutModePill extends StatelessWidget {
  const _LayoutModePill({
    required this.label,
    required this.icon,
    required this.active,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: active ? KairoColors.dimeMint : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              icon,
              size: 15,
              color: active ? Colors.white : palette.inkMuted,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: active ? Colors.white : palette.inkMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PresetChip extends StatelessWidget {
  const _PresetChip({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: palette.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: palette.inkPrimary,
          ),
        ),
      ),
    );
  }
}
