import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/kairo_colors.dart';
import '../../../../core/utils/kairo_formatters.dart';
import '../../../ai_advisor/domain/entities/ai_market_insight.dart';
import '../../../ai_advisor/presentation/providers/ai_insight_providers.dart';
import '../../../ai_advisor/presentation/screens/insight_story_dialog.dart';
import '../../../ai_advisor/presentation/widgets/ai_insight_card.dart';
import '../../../ai_advisor/presentation/widgets/asset_logo_avatar.dart';

/// DCA Wealth Simulator + Side-by-Side AI Asset Comparison Studio.
class LearnGuidesScreen extends ConsumerStatefulWidget {
  const LearnGuidesScreen({super.key});

  @override
  ConsumerState<LearnGuidesScreen> createState() => _LearnGuidesScreenState();
}

class _LearnGuidesScreenState extends ConsumerState<LearnGuidesScreen> {
  double _monthlyBaht = 5000;
  int _years = 5;
  double _expectedReturnPct = 10.0;

  String? _leftAssetId;
  String? _rightAssetId;

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final insights =
        ref.watch(allAiInsightsProvider).valueOrNull ?? const <AiMarketInsight>[];

    // DCA Compounding Calculation
    final months = _years * 12;
    final monthlyRate = (_expectedReturnPct / 100.0) / 12.0;
    final principalCurve = <double>[];
    final compoundedCurve = <double>[];
    var balance = 0.0;
    for (var m = 1; m <= months; m++) {
      balance = (balance + _monthlyBaht) * (1 + monthlyRate);
      if (m % 3 == 0 || m == months) {
        principalCurve.add(_monthlyBaht * m);
        compoundedCurve.add(balance);
      }
    }
    final totalPrincipal = _monthlyBaht * months;
    final totalProfit = balance - totalPrincipal;

    final leftAsset = insights.isEmpty
        ? null
        : insights.firstWhere(
            (AiMarketInsight i) => i.assetId == (_leftAssetId ?? 'NASDAQ:NVDA'),
            orElse: () => insights.first,
          );
    final rightAsset = insights.length < 2
        ? leftAsset
        : insights.firstWhere(
            (AiMarketInsight i) =>
                i.assetId == (_rightAssetId ?? 'THGOLD:965'),
            orElse: () => insights[1],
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
                'SMART WEALTH TOOLS · จำลองออม & เปรียบเทียบด้วยกราฟิกเข้าใจง่าย',
                style: textTheme.labelMedium?.copyWith(
                  color: KairoColors.dimeMint,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'จำลองออมรายเดือน DCA & เทียบสินทรัพย์ตัวต่อตัว',
                style: textTheme.displaySmall,
              ),
              const SizedBox(height: 22),

              // 1. Visual DCA Compounding Simulator
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(color: palette.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'จำลองพลังการออมสม่ำเสมอทุกเดือน (DCA Simulator)',
                      style: textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'เริ่มจากเงินก้อนเล็ก ๆ ทุกเดือน ให้ดอกเบี้ยและผลตอบแทนทบต้นทำงานแทนคุณ',
                      style: textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 16,
                      runSpacing: 10,
                      children: <Widget>[
                        _DcaResultCard(
                          label: 'เงินต้นสะสมทั้งหมด',
                          value: KairoFormatters.formatMoney(totalPrincipal),
                          color: palette.inkPrimary,
                        ),
                        _DcaResultCard(
                          label: 'กำไรทบต้นที่งอกเงย',
                          value: '+${KairoFormatters.formatMoney(totalProfit)}',
                          color: KairoColors.buyEmerald,
                        ),
                        _DcaResultCard(
                          label: 'มูลค่าพอร์ตปลายทาง ($_years ปี)',
                          value: KairoFormatters.formatMoney(balance),
                          color: KairoColors.dimeMintDeep,
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      height: 170,
                      width: double.infinity,
                      child: CustomPaint(
                        painter: _DcaGrowthChartPainter(
                          principal: principalCurve,
                          compounded: compoundedCurve,
                          gridColor: palette.border,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        const Text('ออมเดือนละ'),
                        Text(
                          '${KairoFormatters.formatMoney(_monthlyBaht)} / เดือน',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: KairoColors.dimeMint,
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      min: 500,
                      max: 50000,
                      divisions: 99,
                      value: _monthlyBaht,
                      activeColor: KairoColors.dimeMint,
                      onChanged: (double v) =>
                          setState(() => _monthlyBaht = v),
                    ),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text('ระยะเวลาออม: $_years ปี'),
                              Slider(
                                min: 1,
                                max: 25,
                                divisions: 24,
                                value: _years.toDouble(),
                                activeColor: KairoColors.dimeMint,
                                onChanged: (double v) =>
                                    setState(() => _years = v.round()),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'ผลตอบแทนเฉลี่ย: ${_expectedReturnPct.toStringAsFixed(1)}%/ปี',
                              ),
                              Slider(
                                min: 3,
                                max: 20,
                                divisions: 34,
                                value: _expectedReturnPct,
                                activeColor: KairoColors.dimeTeal,
                                onChanged: (double v) =>
                                    setState(() => _expectedReturnPct = v),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // 2. Side-by-Side AI Asset Comparison
              if (leftAsset != null && rightAsset != null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: palette.surface,
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(color: palette.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'จับคู่เทียบหมัดต่อหมัดด้วย AI (Compare Studio)',
                        style: textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'เลือก 2 สินทรัพย์ที่คุณลังเล เพื่อเทียบความคุ้มค่า ความปลอดภัย และจังหวะเข้าซื้อแบบเห็นภาพทันที',
                        style: textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: _AssetPickerBox(
                              current: leftAsset,
                              all: insights,
                              onSelect: (AiMarketInsight v) =>
                                  setState(() => _leftAssetId = v.assetId),
                            ),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 10),
                            child: Text(
                              'VS',
                              style: TextStyle(
                                fontFamily: 'Plus Jakarta Sans',
                                fontWeight: FontWeight.w800,
                                color: KairoColors.dimeMint,
                              ),
                            ),
                          ),
                          Expanded(
                            child: _AssetPickerBox(
                              current: rightAsset,
                              all: insights,
                              onSelect: (AiMarketInsight v) =>
                                  setState(() => _rightAssetId = v.assetId),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      _CompareMetricBar(
                        label: 'คะแนนความน่าสนใจรวมจาก AI',
                        leftVal: leftAsset.aiScore,
                        rightVal: rightAsset.aiScore,
                      ),
                      _CompareMetricBar(
                        label: 'ความคุ้มค่าราคา (Valuation)',
                        leftVal: leftAsset.radarValuation,
                        rightVal: rightAsset.radarValuation,
                      ),
                      _CompareMetricBar(
                        label: 'ความแข็งแกร่งแนวโน้มขาขึ้น',
                        leftVal: leftAsset.radarTrend,
                        rightVal: rightAsset.radarTrend,
                      ),
                      _CompareMetricBar(
                        label: 'ความนิ่งปลอดภัยต่อมือใหม่',
                        leftVal: leftAsset.radarSafety,
                        rightVal: rightAsset.radarSafety,
                      ),
                      _CompareMetricBar(
                        label: 'จังหวะเข้าสะสมวันนี้',
                        leftVal: leftAsset.radarTiming,
                        rightVal: rightAsset.radarTiming,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DcaResultCard extends StatelessWidget {
  const _DcaResultCard({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: palette.canvas,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(label, style: TextStyle(fontSize: 12, color: palette.inkMuted)),
          const SizedBox(height: 3),
          Text(
            value,
            style: TextStyle(
              fontFamily: 'Plus Jakarta Sans',
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _DcaGrowthChartPainter extends CustomPainter {
  const _DcaGrowthChartPainter({
    required this.principal,
    required this.compounded,
    required this.gridColor,
  });

  final List<double> principal;
  final List<double> compounded;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (compounded.length < 2) return;
    final maxV = math.max(compounded.last, 1.0);

    Offset pt(List<double> series, int i) {
      final x = (i / (series.length - 1)) * size.width;
      final y = size.height - ((series[i] / maxV) * (size.height - 14)) - 4;
      return Offset(x, y);
    }

    for (var g = 1; g <= 3; g++) {
      final y = size.height * g / 4;
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        Paint()..color = gridColor.withValues(alpha: 0.6),
      );
    }

    final compPath = Path()..moveTo(pt(compounded, 0).dx, pt(compounded, 0).dy);
    final prinPath = Path()..moveTo(pt(principal, 0).dx, pt(principal, 0).dy);
    for (var i = 1; i < compounded.length; i++) {
      final cp = pt(compounded, i);
      final pp = pt(principal, i);
      compPath.lineTo(cp.dx, cp.dy);
      prinPath.lineTo(pp.dx, pp.dy);
    }

    final fill = Path.from(compPath)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            KairoColors.dimeMint.withValues(alpha: 0.26),
            KairoColors.dimeMint.withValues(alpha: 0.0),
          ],
        ).createShader(Offset.zero & size),
    );

    canvas.drawPath(
      prinPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..color = Colors.grey.withValues(alpha: 0.6),
    );
    canvas.drawPath(
      compPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..color = KairoColors.dimeMint,
    );
  }

  @override
  bool shouldRepaint(covariant _DcaGrowthChartPainter oldDelegate) =>
      oldDelegate.compounded != compounded;
}

class _AssetPickerBox extends StatelessWidget {
  const _AssetPickerBox({
    required this.current,
    required this.all,
    required this.onSelect,
  });

  final AiMarketInsight current;
  final List<AiMarketInsight> all;
  final ValueChanged<AiMarketInsight> onSelect;

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.canvas,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              AssetLogoAvatar(insight: current, size: 38),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<AiMarketInsight>(
                    isExpanded: true,
                    value: current,
                    items: all.take(50).map((AiMarketInsight item) {
                      return DropdownMenuItem<AiMarketInsight>(
                        value: item,
                        child: Text(
                          '${item.symbol} (${item.category.shortThai})',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      );
                    }).toList(growable: false),
                    onChanged: (AiMarketInsight? v) {
                      if (v != null) onSelect(v);
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              ZoneStatusPill(zone: current.zone),
              TextButton(
                onPressed: () => InsightStoryPage.open(context, current),
                child: const Text('ดูกราฟ AI'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CompareMetricBar extends StatelessWidget {
  const _CompareMetricBar({
    required this.label,
    required this.leftVal,
    required this.rightVal,
  });

  final String label;
  final int leftVal;
  final int rightVal;

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    final leftWins = leftVal >= rightVal;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                '$leftVal',
                style: TextStyle(
                  fontFamily: 'Plus Jakarta Sans',
                  fontWeight: FontWeight.w800,
                  color: leftWins ? KairoColors.dimeMint : palette.inkMuted,
                ),
              ),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: palette.inkPrimary,
                  ),
                ),
              ),
              Text(
                '$rightVal',
                style: TextStyle(
                  fontFamily: 'Plus Jakarta Sans',
                  fontWeight: FontWeight.w800,
                  color: !leftWins ? KairoColors.dimeMint : palette.inkMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Row(
            children: <Widget>[
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    minHeight: 8,
                    value: leftVal / 100.0,
                    backgroundColor: palette.surfaceSoft,
                    color: leftWins ? KairoColors.dimeMint : palette.inkSubtle,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    minHeight: 8,
                    value: rightVal / 100.0,
                    backgroundColor: palette.surfaceSoft,
                    color: !leftWins ? KairoColors.dimeMint : palette.inkSubtle,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
