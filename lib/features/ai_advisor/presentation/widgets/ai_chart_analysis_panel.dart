import 'package:flutter/material.dart';

import '../../../../core/theme/kairo_colors.dart';
import '../../domain/entities/chart_ai_analysis.dart';

/// Unified Single-Button Indicator & Tool Picker ("fx อินดิเคเตอร์") replacing
/// cluttered multi-row chip walls above TradingView charts.
class AiChartLayerToggles extends StatelessWidget {
  const AiChartLayerToggles({
    super.key,
    required this.showEma,
    required this.showSupportResistance,
    required this.showTrendline,
    required this.showTradePlan,
    required this.showVolume,
    this.showDemandSupply = false,
    this.showFvg = false,
    this.showOrderBlock = false,
    this.showFibo = true,
    this.showBollinger = false,
    this.showVwap = false,
    this.showSupertrend = false,
    this.showPivots = false,
    required this.onToggleEma,
    required this.onToggleSupportResistance,
    required this.onToggleTrendline,
    required this.onToggleTradePlan,
    required this.onToggleVolume,
    this.onToggleDemandSupply,
    this.onToggleFvg,
    this.onToggleOrderBlock,
    this.onToggleFibo,
    this.onToggleBollinger,
    this.onToggleVwap,
    this.onToggleSupertrend,
    this.onTogglePivots,
  });

  final bool showEma;
  final bool showSupportResistance;
  final bool showTrendline;
  final bool showTradePlan;
  final bool showVolume;
  final bool showDemandSupply;
  final bool showFvg;
  final bool showOrderBlock;
  final bool showFibo;
  final bool showBollinger;
  final bool showVwap;
  final bool showSupertrend;
  final bool showPivots;
  final VoidCallback onToggleEma;
  final VoidCallback onToggleSupportResistance;
  final VoidCallback onToggleTrendline;
  final VoidCallback onToggleTradePlan;
  final VoidCallback onToggleVolume;
  final VoidCallback? onToggleDemandSupply;
  final VoidCallback? onToggleFvg;
  final VoidCallback? onToggleOrderBlock;
  final VoidCallback? onToggleFibo;
  final VoidCallback? onToggleBollinger;
  final VoidCallback? onToggleVwap;
  final VoidCallback? onToggleSupertrend;
  final VoidCallback? onTogglePivots;

  int get _activeCount {
    int c = 0;
    if (showEma) c++;
    if (showSupportResistance) c++;
    if (showTrendline) c++;
    if (showTradePlan) c++;
    if (showVolume) c++;
    if (onToggleDemandSupply != null && showDemandSupply) c++;
    if (onToggleFvg != null && showFvg) c++;
    if (onToggleOrderBlock != null && showOrderBlock) c++;
    if (onToggleFibo != null && showFibo) c++;
    if (onToggleSupertrend != null && showSupertrend) c++;
    if (onToggleBollinger != null && showBollinger) c++;
    if (onToggleVwap != null && showVwap) c++;
    if (onTogglePivots != null && showPivots) c++;
    return c;
  }

  List<String> get _activeNames {
    final list = <String>[];
    if (showEma) list.add('EMA');
    if (showTradePlan) list.add('SL/Entry/TP');
    if (onToggleFibo != null && showFibo) list.add('Fibo');
    if (onToggleSupertrend != null && showSupertrend) list.add('Supertrend');
    if (onToggleBollinger != null && showBollinger) list.add('BB');
    if (onToggleVwap != null && showVwap) list.add('VWAP');
    if (onToggleDemandSupply != null && showDemandSupply) list.add('Demand/Supply');
    if (onToggleFvg != null && showFvg) list.add('FVG');
    if (onToggleOrderBlock != null && showOrderBlock) list.add('OB');
    return list;
  }

  void _openIndicatorChecklist(BuildContext context) {
    final palette = KairoPalette.of(context);
    var vEma = showEma;
    var vSr = showSupportResistance;
    var vTl = showTrendline;
    var vPlan = showTradePlan;
    var vVol = showVolume;
    var vDs = showDemandSupply;
    var vFvg = showFvg;
    var vOb = showOrderBlock;
    var vFibo = showFibo;
    var vSt = showSupertrend;
    var vBb = showBollinger;
    var vVwap = showVwap;
    var vPiv = showPivots;

    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.38),
      builder: (BuildContext ctx) {
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setLocal) {
            Widget tile({
              required String title,
              required String subtitle,
              required Color dot,
              required bool value,
              required VoidCallback onChanged,
            }) {
              return CheckboxListTile(
                dense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                activeColor: KairoColors.dimeMint,
                value: value,
                onChanged: (_) => onChanged(),
                title: Row(
                  children: <Widget>[
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: dot,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: palette.inkPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                subtitle: Text(
                  subtitle,
                  style: TextStyle(fontSize: 11, color: palette.inkSubtle),
                ),
              );
            }

            return Dialog(
              backgroundColor: palette.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              child: ConstrainedBox(
                constraints:
                    const BoxConstraints(maxWidth: 480, maxHeight: 580),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Icon(
                            Icons.tune_rounded,
                            size: 20,
                            color: palette.mintAccent,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'เลือกอินดิเคเตอร์ & เครื่องมือบนกราฟ',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: palette.inkPrimary,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ),
                      Text(
                        'ติ๊กเปิดเฉพาะเครื่องมือที่ต้องการ เพื่อไม่ให้เส้นทับกันและดูกราฟสบายตา',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: palette.inkSubtle,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Divider(height: 1, color: palette.border),
                      Expanded(
                        child: ListView(
                          children: <Widget>[
                            const SizedBox(height: 8),
                            Text(
                              'เส้นพื้นฐาน & แผนเทรด',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: palette.mintAccent,
                              ),
                            ),
                            tile(
                              title: 'EMA 20 · 50 · 200',
                              subtitle: 'เส้นค่าเฉลี่ยบอกแนวโน้มระยะสั้น–กลาง–ยาว',
                              dot: const Color(0xFF2563EB),
                              value: vEma,
                              onChanged: () {
                                setLocal(() => vEma = !vEma);
                                onToggleEma();
                              },
                            ),
                            tile(
                              title: 'SL / Entry / TP1 / TP2',
                              subtitle: 'กรอบจุดเข้า จุดตัดขาดทุน และเป้าทำกำไร AI',
                              dot: KairoColors.buyEmerald,
                              value: vPlan,
                              onChanged: () {
                                setLocal(() => vPlan = !vPlan);
                                onToggleTradePlan();
                              },
                            ),
                            tile(
                              title: 'แนวรับ – แนวต้าน (S1 / R1)',
                              subtitle: 'เส้นแนวรับและแนวต้านหลักจากจุดสวิงจริง',
                              dot: const Color(0xFFB45309),
                              value: vSr,
                              onChanged: () {
                                setLocal(() => vSr = !vSr);
                                onToggleSupportResistance();
                              },
                            ),
                            tile(
                              title: 'เส้นเทรนด์ไลน์ AI',
                              subtitle: 'ลากเส้นเชื่อมจุด Pivot ขาขึ้น/ขาลงอัตโนมัติ',
                              dot: const Color(0xFF0F766E),
                              value: vTl,
                              onChanged: () {
                                setLocal(() => vTl = !vTl);
                                onToggleTrendline();
                              },
                            ),
                            tile(
                              title: 'Volume (ปริมาณซื้อขาย)',
                              subtitle: 'แท่งปริมาณซื้อขายใต้กราฟ',
                              dot: KairoColors.dimeMint,
                              value: vVol,
                              onChanged: () {
                                setLocal(() => vVol = !vVol);
                                onToggleVolume();
                              },
                            ),
                            if (onToggleDemandSupply != null ||
                                onToggleFvg != null ||
                                onToggleOrderBlock != null) ...<Widget>[
                              const Divider(height: 16),
                              Text(
                                'Smart Money Concepts (SMC)',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: palette.mintAccent,
                                ),
                              ),
                            ],
                            if (onToggleDemandSupply != null)
                              tile(
                                title: 'Demand / Supply Zone',
                                subtitle: 'โซนฐานแรงซื้อ–แรงขายของรายใหญ่',
                                dot: KairoColors.buyEmerald,
                                value: vDs,
                                onChanged: () {
                                  setLocal(() => vDs = !vDs);
                                  onToggleDemandSupply!();
                                },
                              ),
                            if (onToggleFvg != null)
                              tile(
                                title: 'FVG (Fair Value Gap)',
                                subtitle: 'ช่องว่างราคา 3 แท่งที่ตลาดมักย้อนมาเติม',
                                dot: const Color(0xFF7C3AED),
                                value: vFvg,
                                onChanged: () {
                                  setLocal(() => vFvg = !vFvg);
                                  onToggleFvg!();
                                },
                              ),
                            if (onToggleOrderBlock != null)
                              tile(
                                title: 'Order Block (OB)',
                                subtitle: 'แท่งออเดอร์สถาบันก่อนเบรกโครงสร้าง',
                                dot: const Color(0xFF0284C7),
                                value: vOb,
                                onChanged: () {
                                  setLocal(() => vOb = !vOb);
                                  onToggleOrderBlock!();
                                },
                              ),
                            if (onToggleFibo != null ||
                                onToggleSupertrend != null) ...<Widget>[
                              const Divider(height: 16),
                              Text(
                                'อินดิเคเตอร์ระดับโปร TradingView',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: palette.mintAccent,
                                ),
                              ),
                            ],
                            if (onToggleFibo != null)
                              tile(
                                title: 'Fibonacci Golden Pocket (0.382–0.618)',
                                subtitle: 'หาจุดย่อเข้าแม่นยำในโซน Golden Pocket',
                                dot: const Color(0xFFCA8A04),
                                value: vFibo,
                                onChanged: () {
                                  setLocal(() => vFibo = !vFibo);
                                  onToggleFibo!();
                                },
                              ),
                            if (onToggleSupertrend != null)
                              tile(
                                title: 'Supertrend (ATR 10, 3)',
                                subtitle: 'เส้นจับเทรนด์เขียว–แดงพร้อมจุดไล่ Trailing SL',
                                dot: const Color(0xFF10B981),
                                value: vSt,
                                onChanged: () {
                                  setLocal(() => vSt = !vSt);
                                  onToggleSupertrend!();
                                },
                              ),
                            if (onToggleBollinger != null)
                              tile(
                                title: 'Bollinger Bands (20, 2σ)',
                                subtitle: 'กรอบความผันผวนจับจังหวะบีบตัวระเบิดราคา',
                                dot: const Color(0xFF6366F1),
                                value: vBb,
                                onChanged: () {
                                  setLocal(() => vBb = !vBb);
                                  onToggleBollinger!();
                                },
                              ),
                            if (onToggleVwap != null)
                              tile(
                                title: 'VWAP',
                                subtitle: 'ราคาเฉลี่ยถ่วงน้ำหนักต้นทุนสถาบัน',
                                dot: const Color(0xFFEC4899),
                                value: vVwap,
                                onChanged: () {
                                  setLocal(() => vVwap = !vVwap);
                                  onToggleVwap!();
                                },
                              ),
                            if (onTogglePivots != null)
                              tile(
                                title: 'Pivot Points (PP / R1 / S1)',
                                subtitle: 'ระดับแนวรับ–แนวต้านมาตรฐานรายวัน',
                                dot: const Color(0xFFF59E0B),
                                value: vPiv,
                                onChanged: () {
                                  setLocal(() => vPiv = !vPiv);
                                  onTogglePivots!();
                                },
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: () => Navigator.of(ctx).pop(),
                          style: FilledButton.styleFrom(
                            backgroundColor: KairoColors.dimeMint,
                            foregroundColor: Colors.white,
                          ),
                          child: const Text('ตกลง'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    final names = _activeNames;
    final preview = names.isEmpty
        ? 'ยังไม่ได้เปิดเส้นเสริม'
        : names.take(4).join(' · ') + (names.length > 4 ? ' +${names.length - 4}' : '');

    return InkWell(
      onTap: () => _openIndicatorChecklist(context),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: palette.surfaceSoft,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: palette.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.tune_rounded, size: 15, color: palette.mintAccent),
            const SizedBox(width: 7),
            Text(
              'fx อินดิเคเตอร์ ($_activeCount)',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: palette.inkPrimary,
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                preview,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'JetBrains Mono',
                  fontSize: 10.5,
                  color: palette.inkSubtle,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 16,
              color: palette.inkMuted,
            ),
          ],
        ),
      ),
    );
  }
}

class AiChartAnalysisSummaryCard extends StatelessWidget {
  const AiChartAnalysisSummaryCard({
    super.key,
    required this.analysis,
    required this.formatPrice,
  });

  final ChartAiAnalysis analysis;
  final String Function(double) formatPrice;

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    final trendColor =
        analysis.isUptrend ? KairoColors.buyEmerald : KairoColors.sellCoral;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.surfaceSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(Icons.psychology_rounded, size: 18, color: trendColor),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'สมอง AI วิเคราะห์ตามสภาวะตลาด · ${analysis.marketRegimeThai}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: palette.inkPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: analysis.aiSelectedCombo.map((String tech) {
              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                decoration: BoxDecoration(
                  color: palette.mintSoft,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: palette.mintAccent.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  'AI เลือกใช้: $tech',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: palette.mintAccent,
                  ),
                ),
              );
            }).toList(growable: false),
          ),
          const SizedBox(height: 8),
          Text(
            analysis.aiStrategyReasonThai,
            style: TextStyle(
              fontSize: 12.5,
              height: 1.5,
              color: palette.inkMuted,
            ),
          ),
          const SizedBox(height: 12),

          // Verified Chart Pattern + Bayesian Walk-Forward Probability Bar (Anti-Overconfidence)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: palette.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Text(
                      'แพทเทิร์นกราฟ & ความน่าจะเป็นเชิงสถิติ (Bayesian Backtest)',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: palette.inkPrimary,
                      ),
                    ),
                    Text(
                      'ขึ้น ${analysis.patternVerdict.probUpPct}% · ลง ${analysis.patternVerdict.probDownPct}%',
                      style: TextStyle(
                        fontFamily: 'JetBrains Mono',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: analysis.patternVerdict.probUpPct >= 50
                            ? KairoColors.buyEmerald
                            : KairoColors.sellCoral,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: SizedBox(
                    height: 9,
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          flex: analysis.patternVerdict.probUpPct,
                          child: Container(color: KairoColors.buyEmerald),
                        ),
                        const SizedBox(width: 2),
                        Expanded(
                          flex: analysis.patternVerdict.probDownPct,
                          child: Container(color: KairoColors.sellCoral),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '• แพทเทิร์นกราฟ: ${analysis.patternVerdict.patternNameThai}\n'
                  '• แท่งปิดล่าสุด: ${analysis.patternVerdict.candlestickSignalThai}\n'
                  '• ความน่าเชื่อถือตามข้อมูลจริง: ${analysis.patternVerdict.honestConfidenceNoteThai}',
                  style: TextStyle(
                    fontSize: 11.5,
                    height: 1.5,
                    color: palette.inkMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              _InfoBadge(
                title: '1. โครงสร้าง (BOS / CHoCH)',
                value: analysis.structureTagThai,
                accent: trendColor,
              ),
              _InfoBadge(
                title: '2. RSI Divergence',
                value: analysis.divergenceThai,
                accent: const Color(0xFF7C3AED),
              ),
              _InfoBadge(
                title: '3. Demand / Supply Zone',
                value:
                    'Demand ${analysis.demandZone != null ? formatPrice(analysis.demandZone!.high) : '-'} · Supply ${analysis.supplyZone != null ? formatPrice(analysis.supplyZone!.low) : '-'}',
                accent: KairoColors.buyEmerald,
              ),
              _InfoBadge(
                title: '4. FVG & Order Block',
                value:
                    '${analysis.fvgZone?.labelThai ?? 'ไม่พบ FVG ใกล้ราคา'} · ${analysis.orderBlockZone?.labelThai ?? 'รอ OB ใหม่'}',
                accent: const Color(0xFF0284C7),
              ),
              _InfoBadge(
                title: '5. Liquidity Sweep & Volume',
                value:
                    '${analysis.liquiditySweepThai} · ${analysis.volumeClimaxThai}',
                accent: KairoColors.holdAmber,
              ),
              _InfoBadge(
                title: '6. โซนของถูก/ของแพง (50%)',
                value: analysis.premiumDiscountThai,
                accent: palette.mintAccent,
              ),
              _InfoBadge(
                title: '7. เส้น EMA & โมเมนตัม',
                value: '${analysis.emaAlignmentThai} · ${analysis.rsiStatusThai}',
                accent: const Color(0xFF2563EB),
              ),
              _InfoBadge(
                title: '8. Fibonacci Golden Pocket (0.5–0.618)',
                value:
                    '${formatPrice(analysis.fib618)}–${formatPrice(analysis.fib500)} · ${analysis.fiboEntryNoteThai}',
                accent: const Color(0xFFCA8A04),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoBadge extends StatelessWidget {
  const _InfoBadge({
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            title,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: accent,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: palette.inkPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
