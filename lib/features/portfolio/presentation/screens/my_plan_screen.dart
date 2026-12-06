import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/kairo_colors.dart';
import '../../../../core/utils/kairo_formatters.dart';
import '../../../ai_advisor/domain/entities/ai_engine_type.dart';
import '../../../ai_advisor/domain/entities/ai_market_insight.dart';
import '../../../ai_advisor/presentation/providers/ai_insight_providers.dart';
import '../../../ai_advisor/presentation/screens/insight_story_dialog.dart';
import '../../../ai_advisor/presentation/widgets/ai_visual_graphics.dart';
import '../../../ai_advisor/presentation/widgets/asset_logo_avatar.dart';
import '../../../learn/presentation/screens/learn_guides_screen.dart';
import '../../../market_pulse/presentation/screens/multi_chart_split_screen.dart';
import '../../../shell/presentation/providers/navigation_provider.dart';
import '../widgets/editorial_trade_journal.dart';

class SimulatedPosition {
  const SimulatedPosition({
    required this.assetId,
    required this.symbol,
    required this.shares,
    required this.avgCostNative,
    required this.nativeCurrency,
  });

  final String assetId;
  final String symbol;
  final double shares;
  final double avgCostNative;
  final String nativeCurrency;
}

class PortfolioNotifier extends StateNotifier<List<SimulatedPosition>> {
  PortfolioNotifier()
      : super(const <SimulatedPosition>[
          SimulatedPosition(
            assetId: 'NASDAQ:NVDA',
            symbol: 'NVDA',
            shares: 8,
            avgCostNative: 124.0,
            nativeCurrency: 'USD',
          ),
          SimulatedPosition(
            assetId: 'NASDAQ:QQQ',
            symbol: 'QQQ',
            shares: 4,
            avgCostNative: 492.0,
            nativeCurrency: 'USD',
          ),
          SimulatedPosition(
            assetId: 'SET:ADVANC',
            symbol: 'ADVANC',
            shares: 200,
            avgCostNative: 258.0,
            nativeCurrency: 'THB',
          ),
          SimulatedPosition(
            assetId: 'THGOLD:965',
            symbol: 'GOLD96.5',
            shares: 1.5,
            avgCostNative: 43200.0,
            nativeCurrency: 'THB',
          ),
        ]);

  void addOrUpdatePosition(SimulatedPosition next) {
    final idx =
        state.indexWhere((SimulatedPosition p) => p.assetId == next.assetId);
    if (idx < 0) {
      state = <SimulatedPosition>[...state, next];
    } else {
      final old = state[idx];
      final totalShares = old.shares + next.shares;
      final blendedCost = ((old.shares * old.avgCostNative) +
              (next.shares * next.avgCostNative)) /
          totalShares;
      final copy = List<SimulatedPosition>.from(state);
      copy[idx] = SimulatedPosition(
        assetId: old.assetId,
        symbol: old.symbol,
        shares: totalShares,
        avgCostNative: blendedCost,
        nativeCurrency: old.nativeCurrency,
      );
      state = copy;
    }
  }

  void removePosition(String assetId) {
    state = state
        .where((SimulatedPosition p) => p.assetId != assetId)
        .toList(growable: false);
  }
}

final portfolioPositionsProvider =
    StateNotifierProvider<PortfolioNotifier, List<SimulatedPosition>>(
  (Ref ref) => PortfolioNotifier(),
);

/// Dime!-inspired Portfolio Overview + AI Health Check + 100% Leak-Free Privacy Mode.
class MyPlanScreen extends ConsumerWidget {
  const MyPlanScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = KairoPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final subTab = ref.watch(portfolioWorkspaceTabProvider);

    final switcherBar = Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: KairoResponsive.maxContentWidth(context),
        ),
        child: Padding(
          padding: KairoResponsive.pagePadding(context, top: 20, bottom: 0),
          child: Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: palette.border),
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: _WorkspaceSubTabButton(
                    icon: Icons.pie_chart_rounded,
                    label: 'พอร์ต & บันทึกเทรด',
                    active: subTab == 0,
                    onTap: () => ref
                        .read(portfolioWorkspaceTabProvider.notifier)
                        .state = 0,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _WorkspaceSubTabButton(
                    icon: Icons.auto_graph_rounded,
                    label: 'ออม DCA & เทียบ',
                    active: subTab == 1,
                    onTap: () => ref
                        .read(portfolioWorkspaceTabProvider.notifier)
                        .state = 1,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _WorkspaceSubTabButton(
                    icon: Icons.grid_view_rounded,
                    label: 'หลายกราฟพร้อมกัน',
                    active: subTab == 2,
                    onTap: () => ref
                        .read(portfolioWorkspaceTabProvider.notifier)
                        .state = 2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (subTab == 1) {
      return Column(
        children: <Widget>[
          switcherBar,
          const Expanded(child: LearnGuidesScreen()),
        ],
      );
    }
    if (subTab == 2) {
      return Column(
        children: <Widget>[
          switcherBar,
          const Expanded(child: MultiChartSplitScreen()),
        ],
      );
    }

    final positions = ref.watch(portfolioPositionsProvider);
    final insights =
        ref.watch(allAiInsightsProvider).valueOrNull ?? const <AiMarketInsight>[];
    final usdThb = ref.watch(liveUsdThbRateProvider);
    final privacy = ref.watch(privacyModeProvider);
    final displayInThb = ref.watch(displayInThbProvider);

    final byId = <String, AiMarketInsight>{
      for (final i in insights) i.assetId: i,
    };

    var totalCostThb = 0.0;
    var totalValueThb = 0.0;
    var estDivThb = 0.0;
    final catValues = <KairoAssetCategory, double>{};

    final enriched =
        <(SimulatedPosition pos, AiMarketInsight? live, double valThb, double pnlThb, double pnlPct)>[];

    for (final p in positions) {
      final live = byId[p.assetId] ??
          insights.cast<AiMarketInsight?>().firstWhere(
                (AiMarketInsight? i) => i?.symbol == p.symbol,
                orElse: () => null,
              );
      final livePx = live?.price ?? p.avgCostNative;
      final fx = p.nativeCurrency == 'USD' ? usdThb : 1.0;
      final costThb = p.shares * p.avgCostNative * fx;
      final valThb = p.shares * livePx * fx;
      final pnlThb = valThb - costThb;
      final pnlPct = costThb > 0 ? (pnlThb / costThb) * 100.0 : 0.0;

      totalCostThb += costThb;
      totalValueThb += valThb;
      if (live?.divYield != null && live!.divYield! > 0) {
        estDivThb += valThb * (live.divYield! / 100.0);
      }
      if (live != null) {
        catValues[live.category] = (catValues[live.category] ?? 0) + valThb;
      }
      enriched.add((p, live, valThb, pnlThb, pnlPct));
    }

    final totalPnlThb = totalValueThb - totalCostThb;
    final totalPnlPct =
        totalCostThb > 0 ? (totalPnlThb / totalCostThb) * 100.0 : 0.0;

    // AI Portfolio Diversification Health Score
    final uniqueCats = catValues.keys.length;
    final healthScore =
        (58 + (uniqueCats * 9).clamp(0, 32) + (totalPnlPct >= 0 ? 5 : 0))
            .clamp(35, 96);

    String fmtMoney(double thb) => KairoFormatters.formatMoney(
          thb,
          displayInThb: displayInThb,
          usdThbRate: usdThb,
          privacyMasked: privacy,
        );

    return Column(
      children: <Widget>[
        switcherBar,
        Expanded(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: KairoResponsive.maxContentWidth(context),
              ),
              child: SingleChildScrollView(
                padding:
                    KairoResponsive.pagePadding(context, top: 20, bottom: 52),
                child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              // Header + Privacy Toggle + Add Position Button
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'PORTFOLIO & AI HEALTH · ข้อมูลเก็บเฉพาะในเครื่องคุณ',
                        style: textTheme.labelMedium?.copyWith(
                          color: KairoColors.dimeMint,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'พอร์ตของฉัน & ตรวจสุขภาพด้วย AI',
                        style: textTheme.displaySmall,
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      OutlinedButton.icon(
                        onPressed: () => ref
                            .read(privacyModeProvider.notifier)
                            .state = !privacy,
                        icon: Icon(
                          privacy
                              ? Icons.visibility_off_rounded
                              : Icons.visibility_outlined,
                          size: 18,
                        ),
                        label: Text(
                          privacy ? 'ซ่อนยอดเงินอยู่ (100%)' : 'ซ่อนยอดเงินพอร์ต',
                        ),
                      ),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: KairoColors.dimeMint,
                        ),
                        onPressed: insights.isEmpty
                            ? null
                            : () => _openAddPositionModal(
                                  context,
                                  ref,
                                  insights,
                                ),
                        icon: const Icon(Icons.add_rounded, size: 19),
                        label: const Text('บันทึกซื้อเข้าพอร์ต'),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 22),

              // 1. Hero Wealth Summary + Donut Allocation + AI Health Score
              LayoutBuilder(
                builder: (BuildContext context, BoxConstraints box) {
                  final wide = box.maxWidth >= 740;
                  final summaryCard = Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: palette.surface,
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(color: palette.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('มูลค่าพอร์ตรวมสุทธิ', style: textTheme.labelMedium),
                        const SizedBox(height: 6),
                        Text(
                          fmtMoney(totalValueThb),
                          style: const TextStyle(
                            fontFamily: 'Plus Jakarta Sans',
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: totalPnlThb >= 0
                                ? palette.buyBg()
                                : palette.sellBg(),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            privacy
                                ? 'กำไร/ขาดทุนรวม: ••••••'
                                : 'กำไร/ขาดทุนรวม ${fmtMoney(totalPnlThb)} (${KairoFormatters.formatSignedPct(totalPnlPct)})',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: totalPnlThb >= 0
                                  ? KairoColors.buyEmerald
                                  : KairoColors.sellCoral,
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: <Widget>[
                            _MiniWealthStat(
                              label: 'เงินต้นลงทุนรวม',
                              value: fmtMoney(totalCostThb),
                            ),
                            _MiniWealthStat(
                              label: 'ปันผลคาดการณ์/ปี',
                              value: fmtMoney(estDivThb),
                            ),
                            _MiniWealthStat(
                              label: 'จำนวนสินทรัพย์',
                              value: '${positions.length} รายการ',
                            ),
                          ],
                        ),
                      ],
                    ),
                  );

                  final healthCard = Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: palette.surface,
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(color: palette.border),
                    ),
                    child: Row(
                      children: <Widget>[
                        SizedBox(
                          width: 96,
                          height: 96,
                          child: CustomPaint(
                            painter: _PortfolioDonutPainter(
                              slices: catValues,
                              emptyColor: palette.border,
                            ),
                            child: Center(
                              child: AiScoreRing(
                                score: healthScore,
                                size: 54,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'คะแนนสุขภาพพอร์ต AI: $healthScore/100',
                                style: textTheme.titleMedium,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                uniqueCats >= 3
                                    ? 'กระจายความเสี่ยงได้ดีมาก มีทั้งหุ้นเติบโต หุ้นปันผล และสินทรัพย์ปลอดภัยช่วยพยุงพอร์ตยามตลาดแกว่ง'
                                    : 'แนะนำเพิ่มทองคำหรือ ETF ดัชนีกว้างอีกเล็กน้อย เพื่อช่วยลดความผันผวนของพอร์ตรวม',
                                style: textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );

                  if (wide) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(flex: 6, child: summaryCard),
                        const SizedBox(width: 16),
                        Expanded(flex: 5, child: healthCard),
                      ],
                    );
                  }
                  return Column(
                    children: <Widget>[
                      summaryCard,
                      const SizedBox(height: 16),
                      healthCard,
                    ],
                  );
                },
              ),

              const SizedBox(height: 24),
              Text(
                'สินทรัพย์ที่ถือครองในพอร์ต (${enriched.length})',
                style: textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),

              ...enriched.map(
                  ((
                    SimulatedPosition,
                    AiMarketInsight?,
                    double,
                    double,
                    double
                  ) row) {
                final pos = row.$1;
                final live = row.$2;
                final valThb = row.$3;
                final pnlThb = row.$4;
                final pnlPct = row.$5;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: InkWell(
                    onTap: live != null
                        ? () => InsightStoryPage.open(context, live)
                        : null,
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: palette.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: palette.border),
                      ),
                      child: Row(
                        children: <Widget>[
                          if (live != null)
                            AssetLogoAvatar(insight: live, size: 44)
                          else
                            const CircleAvatar(child: Icon(Icons.layers)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  pos.symbol,
                                  style: const TextStyle(
                                    fontFamily: 'Plus Jakarta Sans',
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  privacy
                                      ? 'จำนวน ••• หน่วย · ต้นทุนเฉลี่ย •••'
                                      : 'จำนวน ${pos.shares.toStringAsFixed(pos.shares % 1 == 0 ? 0 : 2)} หน่วย · ต้นทุนเฉลี่ย ${pos.nativeCurrency == 'THB' ? '฿' : '\$'}${pos.avgCostNative.toStringAsFixed(2)}',
                                  style: textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: <Widget>[
                              Text(
                                fmtMoney(valThb),
                                style: const TextStyle(
                                  fontFamily: 'Plus Jakarta Sans',
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                privacy
                                    ? '••••••'
                                    : '${fmtMoney(pnlThb)} (${KairoFormatters.formatSignedPct(pnlPct)})',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: pnlThb >= 0
                                      ? KairoColors.buyEmerald
                                      : KairoColors.sellCoral,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 6),
                          IconButton(
                            tooltip: 'ลบรายการ',
                            onPressed: () => ref
                                .read(portfolioPositionsProvider.notifier)
                                .removePosition(pos.assetId),
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              size: 19,
                              color: palette.inkSubtle,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
              const SizedBox(height: 22),
              const EditorialTradeJournalSection(),
            ],
          ),
        ),
      ),
    ),
        ),
      ],
    );
  }

  void _openAddPositionModal(
    BuildContext context,
    WidgetRef ref,
    List<AiMarketInsight> insights,
  ) {
    var selected = insights.first;
    final sharesCtrl = TextEditingController(text: '5');
    final costCtrl =
        TextEditingController(text: selected.price.toStringAsFixed(2));

    showDialog<void>(
      context: context,
      builder: (BuildContext ctx) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              title: const Text('เพิ่มสินทรัพย์เข้าพอร์ตจำลอง'),
              content: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    DropdownButtonFormField<AiMarketInsight>(
                      isExpanded: true,
                      value: selected,
                      items: insights.take(60).map((AiMarketInsight item) {
                        return DropdownMenuItem<AiMarketInsight>(
                          value: item,
                          child: Text(
                            '${item.symbol} · ${item.category.shortThai}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(growable: false),
                      onChanged: (AiMarketInsight? v) {
                        if (v == null) return;
                        setModalState(() {
                          selected = v;
                          costCtrl.text = v.price.toStringAsFixed(2);
                        });
                      },
                      decoration:
                          const InputDecoration(labelText: 'เลือกสินทรัพย์'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: sharesCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration:
                          const InputDecoration(labelText: 'จำนวนหน่วย / หุ้น'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: costCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText:
                            'ราคาต้นทุนต่อหน่วย (${selected.currency})',
                      ),
                    ),
                  ],
                ),
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('ยกเลิก'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: KairoColors.dimeMint,
                  ),
                  onPressed: () {
                    final sh = double.tryParse(sharesCtrl.text) ?? 0;
                    final px =
                        double.tryParse(costCtrl.text) ?? selected.price;
                    if (sh > 0 && px > 0) {
                      ref
                          .read(portfolioPositionsProvider.notifier)
                          .addOrUpdatePosition(
                            SimulatedPosition(
                              assetId: selected.assetId,
                              symbol: selected.symbol,
                              shares: sh,
                              avgCostNative: px,
                              nativeCurrency: selected.currency,
                            ),
                          );
                    }
                    Navigator.of(ctx).pop();
                  },
                  child: const Text('บันทึกเข้าพอร์ต'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _MiniWealthStat extends StatelessWidget {
  const _MiniWealthStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: palette.canvas,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(label, style: TextStyle(fontSize: 11.5, color: palette.inkMuted)),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontFamily: 'Plus Jakarta Sans',
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: palette.inkPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _PortfolioDonutPainter extends CustomPainter {
  const _PortfolioDonutPainter({
    required this.slices,
    required this.emptyColor,
  });

  final Map<KairoAssetCategory, double> slices;
  final Color emptyColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 6;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final total = slices.values.fold(0.0, (double a, double b) => a + b);
    if (total <= 0) {
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9
          ..color = emptyColor,
      );
      return;
    }

    var startAngle = -math.pi / 2;
    for (final entry in slices.entries) {
      final sweep = (entry.value / total) * 2 * math.pi;
      canvas.drawArc(
        rect,
        startAngle,
        math.max(0.04, sweep - 0.05),
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9.5
          ..strokeCap = StrokeCap.round
          ..color = entry.key.accentColor,
      );
      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _PortfolioDonutPainter oldDelegate) =>
      oldDelegate.slices != slices;
}

class _WorkspaceSubTabButton extends StatelessWidget {
  const _WorkspaceSubTabButton({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(13),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: active ? palette.mintAccent : Colors.transparent,
          borderRadius: BorderRadius.circular(13),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(
              icon,
              size: 16,
              color: active ? Colors.white : palette.inkMuted,
            ),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                  color: active ? Colors.white : palette.inkMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
