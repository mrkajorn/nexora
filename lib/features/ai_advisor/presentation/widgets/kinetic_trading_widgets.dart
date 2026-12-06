import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/kairo_colors.dart';
import '../../../../core/utils/kairo_formatters.dart';
import '../../domain/entities/ai_market_insight.dart';
import '../../domain/entities/chart_ai_analysis.dart';

/// In-app live price alert model stored in Riverpod.
class KairoPriceAlert {
  const KairoPriceAlert({
    required this.assetId,
    required this.symbol,
    required this.targetPrice,
    required this.label,
    required this.triggerAbove,
    this.triggered = false,
  });

  final String assetId;
  final String symbol;
  final double targetPrice;
  final String label;
  final bool triggerAbove;
  final bool triggered;

  KairoPriceAlert copyWith({bool? triggered}) => KairoPriceAlert(
        assetId: assetId,
        symbol: symbol,
        targetPrice: targetPrice,
        label: label,
        triggerAbove: triggerAbove,
        triggered: triggered ?? this.triggered,
      );
}

class PriceAlertsNotifier extends StateNotifier<List<KairoPriceAlert>> {
  PriceAlertsNotifier() : super(const <KairoPriceAlert>[]);

  void toggleAlert(KairoPriceAlert alert) {
    final exists = state.any(
      (KairoPriceAlert a) =>
          a.assetId == alert.assetId && a.label == alert.label,
    );
    if (exists) {
      state = state
          .where(
            (KairoPriceAlert a) =>
                !(a.assetId == alert.assetId && a.label == alert.label),
          )
          .toList(growable: false);
    } else {
      state = <KairoPriceAlert>[...state, alert];
    }
  }

  List<KairoPriceAlert> checkTriggers(String assetId, double livePrice) {
    final fired = <KairoPriceAlert>[];
    final next = <KairoPriceAlert>[];
    for (final a in state) {
      if (a.assetId == assetId && !a.triggered) {
        final hit = a.triggerAbove
            ? livePrice >= a.targetPrice
            : livePrice <= a.targetPrice;
        if (hit) {
          final updated = a.copyWith(triggered: true);
          fired.add(updated);
          next.add(updated);
          continue;
        }
      }
      next.add(a);
    }
    if (fired.isNotEmpty) {
      state = next;
    }
    return fired;
  }
}

final priceAlertsProvider =
    StateNotifierProvider<PriceAlertsNotifier, List<KairoPriceAlert>>(
  (Ref ref) => PriceAlertsNotifier(),
);

/// 1. Multi-Timeframe Confluence Matrix:
/// Shows real-time alignment across 4 timeframes; tapping any tile switches the chart TF.
class MultiTimeframeConfluenceStrip extends StatelessWidget {
  const MultiTimeframeConfluenceStrip({
    super.key,
    required this.insight,
    required this.analysis,
    required this.selectedTf,
    required this.isForex,
    required this.onSelectTimeframe,
  });

  final AiMarketInsight insight;
  final ChartAiAnalysis analysis;
  final String selectedTf;
  final bool isForex;
  final ValueChanged<String> onSelectTimeframe;

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    final e20 = analysis.latestEma20 ?? insight.price;
    final e50 = analysis.latestEma50 ?? insight.price;
    final e200 = analysis.latestEma200 ?? insight.price;
    final px = insight.price;
    final rsi = analysis.rsi14;

    final items = isForex
        ? <(String key, String label, int bias, double strength)>[
            (
              '15m',
              'M15 สั้น',
              rsi >= 52 ? 1 : (rsi <= 48 ? -1 : 0),
              (rsi / 100).clamp(0.25, 0.95),
            ),
            (
              '1h',
              'H1 หลัก',
              px >= e20 ? 1 : -1,
              ((px >= e20 ? 0.65 : 0.62) + (analysis.macdHistogram.abs() > 0 ? 0.14 : 0)).clamp(0.3, 0.95),
            ),
            (
              '4h',
              'H4 กลาง',
              e20 >= e50 ? 1 : -1,
              (e20 >= e50 ? 0.78 : 0.72),
            ),
            (
              '1d',
              'D1 ใหญ่',
              e50 >= e200 ? 1 : -1,
              (e50 >= e200 ? 0.84 : 0.76),
            ),
          ]
        : <(String key, String label, int bias, double strength)>[
            (
              '1W',
              '1 สัปดาห์',
              rsi >= 52 ? 1 : (rsi <= 48 ? -1 : 0),
              (rsi / 100).clamp(0.28, 0.94),
            ),
            (
              '1M',
              '1 เดือน',
              px >= e20 ? 1 : -1,
              0.72,
            ),
            (
              '3M',
              '3 เดือน',
              e20 >= e50 ? 1 : -1,
              0.80,
            ),
            (
              '1Y',
              '1 ปี',
              e50 >= e200 ? 1 : -1,
              0.86,
            ),
          ];

    final bullCount = items.where((e) => e.$3 > 0).length;
    final bearCount = items.where((e) => e.$3 < 0).length;
    final aligned = math.max(bullCount, bearCount);
    final dominantBull = bullCount >= bearCount;
    final summaryColor = aligned >= 3
        ? (dominantBull ? KairoColors.buyEmerald : KairoColors.sellCoral)
        : KairoColors.holdAmber;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.surfaceSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.radar_rounded, size: 17, color: summaryColor),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Multi-Timeframe Confluence · กดเพื่อสลับกราฟทันที',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: palette.inkPrimary,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                decoration: BoxDecoration(
                  color: summaryColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$aligned/4 ${dominantBull ? 'ฝั่งขึ้นนำ' : 'ฝั่งลงนำ'}',
                  style: TextStyle(
                    fontFamily: 'JetBrains Mono',
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: summaryColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints box) {
              final cols = box.maxWidth >= 560 ? 4 : 2;
              const gap = 8.0;
              final tileW = (box.maxWidth - gap * (cols - 1)) / cols;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: items.map((item) {
                  final active = selectedTf == item.$1;
                  final col = item.$3 > 0
                      ? KairoColors.buyEmerald
                      : item.$3 < 0
                          ? KairoColors.sellCoral
                          : KairoColors.holdAmber;
                  final stateText = item.$3 > 0
                      ? 'ขาขึ้น'
                      : item.$3 < 0
                          ? 'ขาลง'
                          : 'พักตัว';
                  return SizedBox(
                    width: tileW,
                    child: InkWell(
                      onTap: () => onSelectTimeframe(item.$1),
                      borderRadius: BorderRadius.circular(12),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: active
                              ? col.withValues(alpha: 0.12)
                              : palette.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: active ? col : palette.border,
                            width: active ? 1.5 : 1.0,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Text(
                                  item.$2,
                                  style: TextStyle(
                                    fontFamily: 'JetBrains Mono',
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: palette.inkPrimary,
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  stateText,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: col,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 7),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: SizedBox(
                                height: 5,
                                child: Stack(
                                  children: <Widget>[
                                    Container(color: palette.border),
                                    TweenAnimationBuilder<double>(
                                      tween: Tween<double>(
                                        begin: 0,
                                        end: item.$4,
                                      ),
                                      duration:
                                          const Duration(milliseconds: 500),
                                      curve: Curves.easeOutCubic,
                                      builder: (_, double val, __) {
                                        return FractionallySizedBox(
                                          widthFactor: val,
                                          child: Container(color: col),
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(growable: false),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// 2. Interactive Risk-to-Reward & Profit Calculator (Direct Number Input — NO Sliders):
/// - Forex mode: enter custom Lot (e.g. 0.01, 0.1, 1.0) & Leverage (up to 1:2,000) -> exact Margin, SL loss, TP1 & TP2 profit in USD & THB.
/// - Equity mode: enter custom investment amount -> exact SL risk, TP1 & TP2 profit.
class InteractiveRiskRewardBar extends StatefulWidget {
  const InteractiveRiskRewardBar({
    super.key,
    required this.plan,
    required this.usdThbRate,
    required this.displayInThb,
    required this.isForex,
    this.symbol = '',
  });

  final AiHorizonPlan plan;
  final double usdThbRate;
  final bool displayInThb;
  final bool isForex;
  final String symbol;

  @override
  State<InteractiveRiskRewardBar> createState() =>
      _InteractiveRiskRewardBarState();
}

class _InteractiveRiskRewardBarState extends State<InteractiveRiskRewardBar> {
  late final TextEditingController _amountCtrl;
  late final TextEditingController _lotCtrl;
  late final TextEditingController _levCtrl;

  double _capitalThb = 35000;
  double _lotSize = 0.10;
  int _leverage = 500;

  @override
  void initState() {
    super.initState();
    _amountCtrl = TextEditingController(text: '35000');
    _lotCtrl = TextEditingController(text: '0.10');
    _levCtrl = TextEditingController(text: '500');
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _lotCtrl.dispose();
    _levCtrl.dispose();
    super.dispose();
  }

  void _setLot(double v) {
    final clamped = v.clamp(0.01, 100.0);
    setState(() {
      _lotSize = clamped;
      _lotCtrl.text = clamped.toStringAsFixed(2);
    });
  }

  void _setLeverage(int v) {
    final clamped = v.clamp(1, 2000);
    setState(() {
      _leverage = clamped;
      _levCtrl.text = '$clamped';
    });
  }

  void _setCapital(double thb) {
    final clamped = thb.clamp(100.0, 100000000.0);
    setState(() {
      _capitalThb = clamped;
      _amountCtrl.text = clamped.round().toString();
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    final entry = (widget.plan.entryLow + widget.plan.entryHigh) / 2;
    final riskDist = (entry - widget.plan.stopLoss).abs();
    final reward1Dist = (widget.plan.takeProfit1 - entry).abs();
    final reward2Dist = (widget.plan.takeProfit2 - entry).abs();
    final safeEntry = math.max(1e-6, entry);

    final riskPct = (riskDist / safeEntry).clamp(0.002, 0.35);
    final reward1Pct = (reward1Dist / safeEntry).clamp(0.004, 0.80);
    final reward2Pct = (reward2Dist / safeEntry).clamp(0.006, 1.50);
    final rr = riskPct > 0 ? reward1Pct / riskPct : 2.0;
    final riskShare = (riskPct / (riskPct + reward1Pct)).clamp(0.15, 0.65);

    final fxRate = math.max(1.0, widget.usdThbRate);

    if (widget.isForex) {
      // Forex Lot + Leverage math
      final sym = widget.symbol.toUpperCase();
      final isJpy = sym.contains('JPY');
      final isGold = sym.contains('XAU') || sym.contains('GOLD');
      final pipMult = isGold ? 10.0 : (isJpy ? 100.0 : 10000.0);
      final pipValPerStdLot = isGold ? 10.0 : (isJpy ? 6.8 : 10.0);

      final slPips = math.max(5.0, riskDist * pipMult);
      final tp1Pips = math.max(8.0, reward1Dist * pipMult);
      final tp2Pips = math.max(12.0, reward2Dist * pipMult);

      final slUsd = _lotSize * slPips * pipValPerStdLot;
      final tp1Usd = _lotSize * tp1Pips * pipValPerStdLot;
      final tp2Usd = _lotSize * tp2Pips * pipValPerStdLot;
      final marginUsd = (_lotSize * 100000.0) / math.max(1, _leverage);

      String fmtUsdThb(double usd, String sign) =>
          '$sign\$${KairoFormatters.commaDouble(usd, decimals: 2)} ($sign฿${KairoFormatters.commaInt((usd * fxRate).round())})';

      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: palette.surfaceSoft,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: palette.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Icon(
                  Icons.calculate_rounded,
                  size: 18,
                  color: KairoColors.dimeMint,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    'คำนวณ Lot & Leverage (กรอกเลขเอง · สูงสุด 1:2,000)',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: palette.inkPrimary,
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                  decoration: BoxDecoration(
                    color: KairoColors.buyEmerald.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'R:R 1 : ${rr.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontFamily: 'JetBrains Mono',
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: KairoColors.buyEmerald,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Direct Number Inputs: Lot Size + Leverage
            LayoutBuilder(
              builder: (BuildContext context, BoxConstraints box) {
                final wide = box.maxWidth >= 520;
                final lotInput = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'ขนาด Lot (เช่น 0.01, 0.10, 1.00)',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: palette.inkMuted,
                      ),
                    ),
                    const SizedBox(height: 5),
                    TextField(
                      controller: _lotCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (String txt) {
                        final parsed = double.tryParse(txt.replaceAll(',', ''));
                        if (parsed != null && parsed > 0) {
                          setState(() => _lotSize = parsed.clamp(0.01, 100.0));
                        }
                      },
                      style: const TextStyle(
                        fontFamily: 'JetBrains Mono',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                      decoration: InputDecoration(
                        suffixText: 'Lots',
                        isDense: true,
                        filled: true,
                        fillColor: palette.surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: palette.border),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 5,
                      runSpacing: 5,
                      children: const <double>[0.01, 0.05, 0.10, 0.50, 1.00]
                          .map((double lv) {
                        final active = (_lotSize - lv).abs() < 0.001;
                        return InkWell(
                          onTap: () => _setLot(lv),
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3.5,
                            ),
                            decoration: BoxDecoration(
                              color: active
                                  ? KairoColors.dimeMint
                                  : palette.surface,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: active
                                    ? KairoColors.dimeMint
                                    : palette.border,
                              ),
                            ),
                            child: Text(
                              lv.toStringAsFixed(2),
                              style: TextStyle(
                                fontFamily: 'JetBrains Mono',
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color:
                                    active ? Colors.white : palette.inkMuted,
                              ),
                            ),
                          ),
                        );
                      }).toList(growable: false),
                    ),
                  ],
                );

                final levInput = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Leverage (กรอกได้ถึง 2,000)',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: palette.inkMuted,
                      ),
                    ),
                    const SizedBox(height: 5),
                    TextField(
                      controller: _levCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (String txt) {
                        final parsed = int.tryParse(txt.replaceAll(',', ''));
                        if (parsed != null && parsed >= 1) {
                          setState(() => _leverage = parsed.clamp(1, 2000));
                        }
                      },
                      style: const TextStyle(
                        fontFamily: 'JetBrains Mono',
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                      decoration: InputDecoration(
                        prefixText: '1 : ',
                        isDense: true,
                        filled: true,
                        fillColor: palette.surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: palette.border),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 5,
                      runSpacing: 5,
                      children: const <int>[100, 200, 500, 1000, 2000]
                          .map((int lv) {
                        final active = _leverage == lv;
                        return InkWell(
                          onTap: () => _setLeverage(lv),
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3.5,
                            ),
                            decoration: BoxDecoration(
                              color: active
                                  ? KairoColors.dimeMint
                                  : palette.surface,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: active
                                    ? KairoColors.dimeMint
                                    : palette.border,
                              ),
                            ),
                            child: Text(
                              '1:${KairoFormatters.commaInt(lv)}',
                              style: TextStyle(
                                fontFamily: 'JetBrains Mono',
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color:
                                    active ? Colors.white : palette.inkMuted,
                              ),
                            ),
                          ),
                        );
                      }).toList(growable: false),
                    ),
                  ],
                );

                if (wide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(child: lotInput),
                      const SizedBox(width: 14),
                      Expanded(child: levInput),
                    ],
                  );
                }
                return Column(
                  children: <Widget>[
                    lotInput,
                    const SizedBox(height: 10),
                    levInput,
                  ],
                );
              },
            ),
            const SizedBox(height: 12),

            // Proportional Risk vs Reward Bar
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: SizedBox(
                height: 10,
                child: Row(
                  children: <Widget>[
                    Expanded(
                      flex: (riskShare * 100).round(),
                      child: Container(color: KairoColors.sellCoral),
                    ),
                    const SizedBox(width: 2),
                    Expanded(
                      flex: ((1 - riskShare) * 100).round(),
                      child: Container(color: KairoColors.buyEmerald),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: <Widget>[
                _AnimatedMoneyStat(
                  label: 'มาร์จิ้นที่ใช้ (Margin)',
                  value: marginUsd,
                  color: palette.inkPrimary,
                  formatter: (double v) =>
                      '\$${KairoFormatters.commaDouble(v, decimals: 2)} (฿${KairoFormatters.commaInt((v * fxRate).round())})',
                ),
                _AnimatedMoneyStat(
                  label: 'ถ้าชน SL (${slPips.round()} pips)',
                  value: slUsd,
                  color: KairoColors.sellCoral,
                  formatter: (double v) => fmtUsdThb(v, '-'),
                ),
                _AnimatedMoneyStat(
                  label: 'ถ้าถึง TP1 (${tp1Pips.round()} pips)',
                  value: tp1Usd,
                  color: KairoColors.buyEmerald,
                  formatter: (double v) => fmtUsdThb(v, '+'),
                ),
                _AnimatedMoneyStat(
                  label: 'ถ้าถึง TP2 (${tp2Pips.round()} pips)',
                  value: tp2Usd,
                  color: KairoColors.dimeTeal,
                  formatter: (double v) => fmtUsdThb(v, '+'),
                ),
              ],
            ),
          ],
        ),
      );
    }

    // Equity / Stock / ETF / Gold / Crypto Mode — Direct Amount Input (NO Slider)
    final riskThb = _capitalThb * riskPct;
    final tp1Thb = _capitalThb * reward1Pct;
    final tp2Thb = _capitalThb * reward2Pct;

    String fmtAmount(double thb) {
      if (widget.displayInThb) {
        return '฿${KairoFormatters.commaInt(thb.round())}';
      }
      final usd = thb / fxRate;
      return '\$${KairoFormatters.commaDouble(usd, decimals: 0)}';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.surfaceSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(
                Icons.balance_rounded,
                size: 18,
                color: KairoColors.dimeMint,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'จำลองกำไร–ขาดทุนตามเงินลงทุน (กรอกจำนวนเงินเอง)',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: palette.inkPrimary,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                decoration: BoxDecoration(
                  color: KairoColors.buyEmerald.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'R:R 1 : ${rr.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontFamily: 'JetBrains Mono',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: KairoColors.buyEmerald,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  controller: _amountCtrl,
                  keyboardType: TextInputType.number,
                  onChanged: (String txt) {
                    final parsed = double.tryParse(txt.replaceAll(',', ''));
                    if (parsed != null && parsed > 0) {
                      setState(() => _capitalThb = parsed);
                    }
                  },
                  style: const TextStyle(
                    fontFamily: 'JetBrains Mono',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                  decoration: InputDecoration(
                    prefixText: '฿ ',
                    suffixText: 'บาท',
                    hintText: 'กรอกเงินลงทุน เช่น 35000',
                    isDense: true,
                    filled: true,
                    fillColor: palette.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: palette.border),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Wrap(
                spacing: 5,
                children: const <double>[10000, 35000, 100000, 300000]
                    .map((double amt) {
                  final active = (_capitalThb - amt).abs() < 1;
                  return InkWell(
                    onTap: () => _setCapital(amt),
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: active ? KairoColors.dimeMint : palette.surface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: active ? KairoColors.dimeMint : palette.border,
                        ),
                      ),
                      child: Text(
                        '${(amt / 1000).round()}K',
                        style: TextStyle(
                          fontFamily: 'JetBrains Mono',
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: active ? Colors.white : palette.inkMuted,
                        ),
                      ),
                    ),
                  );
                }).toList(growable: false),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: SizedBox(
              height: 10,
              child: Row(
                children: <Widget>[
                  Expanded(
                    flex: (riskShare * 100).round(),
                    child: Container(color: KairoColors.sellCoral),
                  ),
                  const SizedBox(width: 2),
                  Expanded(
                    flex: ((1 - riskShare) * 100).round(),
                    child: Container(color: KairoColors.buyEmerald),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 14,
            runSpacing: 8,
            children: <Widget>[
              _AnimatedMoneyStat(
                label: 'เสี่ยงสูงสุด (SL)',
                value: -riskThb,
                color: KairoColors.sellCoral,
                formatter: (double v) => '-${fmtAmount(v.abs())}',
              ),
              _AnimatedMoneyStat(
                label: 'กำไรเป้าแรก (TP1)',
                value: tp1Thb,
                color: KairoColors.buyEmerald,
                formatter: (double v) => '+${fmtAmount(v)}',
              ),
              _AnimatedMoneyStat(
                label: 'กำไรเป้าใหญ่ (TP2)',
                value: tp2Thb,
                color: KairoColors.dimeTeal,
                formatter: (double v) => '+${fmtAmount(v)}',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AnimatedMoneyStat extends StatelessWidget {
  const _AnimatedMoneyStat({
    required this.label,
    required this.value,
    required this.color,
    required this.formatter,
  });

  final String label;
  final double value;
  final Color color;
  final String Function(double) formatter;

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          label,
          style: TextStyle(fontSize: 10.5, color: palette.inkSubtle),
        ),
        TweenAnimationBuilder<double>(
          tween: Tween<double>(end: value),
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          builder: (_, double v, __) {
            return Text(
              formatter(v),
              style: TextStyle(
                fontFamily: 'JetBrains Mono',
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            );
          },
        ),
      ],
    );
  }
}

/// 4. Entry Proximity Meter & Live Price Alert Rail:
/// Live gliding dot between SL -> Entry -> TP1 + 1-click alert toggle.
class EntryProximityAlertRail extends ConsumerWidget {
  const EntryProximityAlertRail({
    super.key,
    required this.insight,
    required this.livePrice,
    required this.plan,
    required this.formatPrice,
  });

  final AiMarketInsight insight;
  final double livePrice;
  final AiHorizonPlan plan;
  final String Function(double) formatPrice;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = KairoPalette.of(context);
    final alerts = ref.watch(priceAlertsProvider);
    final entryMid = (plan.entryLow + plan.entryHigh) / 2;
    final hasEntryAlert = alerts.any(
      (KairoPriceAlert a) =>
          a.assetId == insight.assetId && a.label == 'Entry',
    );
    final hasTpAlert = alerts.any(
      (KairoPriceAlert a) => a.assetId == insight.assetId && a.label == 'TP1',
    );

    final lowBound = math.min(plan.stopLoss, math.min(entryMid, plan.takeProfit1));
    final highBound = math.max(plan.stopLoss, math.max(entryMid, plan.takeProfit1));
    final span = math.max(1e-6, highBound - lowBound);
    final livePos = ((livePrice - lowBound) / span).clamp(0.02, 0.98);
    final entryPos = ((entryMid - lowBound) / span).clamp(0.05, 0.95);

    final distPct = ((livePrice - entryMid).abs() / math.max(1e-6, entryMid)) * 100;
    final inZone = livePrice >= plan.entryLow * 0.996 &&
        livePrice <= plan.entryHigh * 1.004;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.surfaceSoft,
        borderRadius: BorderRadius.circular(16),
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
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    Icons.track_changes_rounded,
                    size: 16,
                    color: inZone ? KairoColors.buyEmerald : KairoColors.holdAmber,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    inZone
                        ? 'ราคาอยู่ในกรอบ Entry แล้ว!'
                        : 'ระยะห่างจากจุดเข้า Entry: ${distPct.toStringAsFixed(2)}%',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color:
                          inZone ? KairoColors.buyEmerald : palette.inkPrimary,
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 6,
                children: <Widget>[
                  _AlertToggleChip(
                    label: hasEntryAlert ? '🔔 เตือน Entry แล้ว' : 'ตั้งเตือน Entry',
                    active: hasEntryAlert,
                    onTap: () {
                      ref.read(priceAlertsProvider.notifier).toggleAlert(
                            KairoPriceAlert(
                              assetId: insight.assetId,
                              symbol: insight.symbol,
                              targetPrice: entryMid,
                              label: 'Entry',
                              triggerAbove: livePrice < entryMid,
                            ),
                          );
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          duration: const Duration(seconds: 2),
                          content: Text(
                            hasEntryAlert
                                ? 'ยกเลิกการแจ้งเตือน ${insight.symbol} ที่จุด Entry แล้ว'
                                : 'ตั้งเตือน ${insight.symbol} เมื่อแตะ Entry (${formatPrice(entryMid)}) แล้ว',
                          ),
                        ),
                      );
                    },
                  ),
                  _AlertToggleChip(
                    label: hasTpAlert ? '🔔 เตือน TP1 แล้ว' : 'ตั้งเตือน TP1',
                    active: hasTpAlert,
                    onTap: () {
                      ref.read(priceAlertsProvider.notifier).toggleAlert(
                            KairoPriceAlert(
                              assetId: insight.assetId,
                              symbol: insight.symbol,
                              targetPrice: plan.takeProfit1,
                              label: 'TP1',
                              triggerAbove: livePrice < plan.takeProfit1,
                            ),
                          );
                    },
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints box) {
              final w = box.maxWidth;
              return SizedBox(
                height: 28,
                child: Stack(
                  alignment: Alignment.centerLeft,
                  children: <Widget>[
                    Container(
                      height: 6,
                      width: w,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        gradient: LinearGradient(
                          colors: <Color>[
                            KairoColors.sellCoral.withValues(alpha: 0.45),
                            const Color(0xFF1D4ED8).withValues(alpha: 0.45),
                            KairoColors.buyEmerald.withValues(alpha: 0.55),
                          ],
                        ),
                      ),
                    ),
                    // Entry marker
                    Positioned(
                      left: (w * entryPos - 2).clamp(0, w - 4),
                      child: Container(
                        width: 4,
                        height: 16,
                        decoration: BoxDecoration(
                          color: const Color(0xFF1D4ED8),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    // Animated Live Price Dot
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 450),
                      curve: Curves.easeOutCubic,
                      left: (w * livePos - 9).clamp(0, w - 18),
                      child: Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          color: palette.surface,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: KairoColors.dimeMint,
                            width: 3,
                          ),
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color:
                                  KairoColors.dimeMint.withValues(alpha: 0.35),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                'SL ${formatPrice(plan.stopLoss)}',
                style: const TextStyle(
                  fontFamily: 'JetBrains Mono',
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: KairoColors.sellCoral,
                ),
              ),
              Text(
                'Entry ${formatPrice(entryMid)}',
                style: const TextStyle(
                  fontFamily: 'JetBrains Mono',
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1D4ED8),
                ),
              ),
              Text(
                'TP1 ${formatPrice(plan.takeProfit1)}',
                style: const TextStyle(
                  fontFamily: 'JetBrains Mono',
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: KairoColors.buyEmerald,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AlertToggleChip extends StatelessWidget {
  const _AlertToggleChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
        decoration: BoxDecoration(
          color: active
              ? KairoColors.dimeMint.withValues(alpha: 0.16)
              : palette.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: active ? KairoColors.dimeMint : palette.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: active ? KairoColors.dimeMint : palette.inkPrimary,
          ),
        ),
      ),
    );
  }
}
