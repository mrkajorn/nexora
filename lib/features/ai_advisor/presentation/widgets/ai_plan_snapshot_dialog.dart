import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../core/theme/kairo_colors.dart';
import '../../domain/entities/ai_market_insight.dart';
import '../../domain/entities/chart_ai_analysis.dart';
import '../../domain/entities/ohlcv_candle.dart';
import 'tv_magic_capture.dart';

/// Plan timing metadata derived from the latest CLOSED candle & timeframe.
class AiPlanTimingInfo {
  const AiPlanTimingInfo({
    required this.closedCandleTime,
    required this.validUntil,
    required this.closedTimeLabel,
    required this.validUntilLabel,
    required this.validityHorizonLabel,
  });

  final DateTime closedCandleTime;
  final DateTime validUntil;
  final String closedTimeLabel;
  final String validUntilLabel;
  final String validityHorizonLabel;

  static AiPlanTimingInfo compute({
    required List<OhlcvCandle> candles,
    required String timeframe,
  }) {
    final closedCandle = candles.length >= 2
        ? candles[candles.length - 2]
        : (candles.isNotEmpty ? candles.last : null);
    final closedDt = closedCandle != null
        ? DateTime.fromMillisecondsSinceEpoch(closedCandle.timestampMs)
            .toLocal()
        : DateTime.now();

    final (Duration ttl, String horizonText) = switch (timeframe) {
      '1m' => (const Duration(minutes: 15), '15 นาที'),
      '5m' => (const Duration(minutes: 45), '45 นาที'),
      '15m' || 'M15' => (const Duration(hours: 2), '2 ชม.'),
      '30m' => (const Duration(hours: 4), '4 ชม.'),
      '1h' || 'H1' => (const Duration(hours: 6), '6 ชม.'),
      '4h' || 'H4' => (const Duration(hours: 24), '24 ชม.'),
      '1d' || 'D1' => (const Duration(days: 5), '5 วันทำการ'),
      '1w' || 'W1' => (const Duration(days: 21), '3 สัปดาห์'),
      '1mn' => (const Duration(days: 60), '2 เดือน'),
      '1W' => (const Duration(hours: 12), '12 ชม.'),
      '1M' => (const Duration(days: 5), '5 วัน'),
      '3M' => (const Duration(days: 7), '7 วัน'),
      '6M' => (const Duration(days: 14), '14 วัน'),
      '1Y' => (const Duration(days: 30), '30 วัน'),
      _ => (const Duration(hours: 12), '12 ชม.'),
    };

    final now = DateTime.now();
    final rawExpiry = closedDt.add(ttl);
    final effectiveExpiry = rawExpiry.isAfter(now) ? rawExpiry : now.add(ttl);

    return AiPlanTimingInfo(
      closedCandleTime: closedDt,
      validUntil: effectiveExpiry,
      closedTimeLabel: _fmtThaiDt(closedDt),
      validUntilLabel: _fmtThaiDt(effectiveExpiry),
      validityHorizonLabel: horizonText,
    );
  }

  static String _fmtThaiDt(DateTime dt) {
    final dd = dt.day.toString().padLeft(2, '0');
    final mm = dt.month.toString().padLeft(2, '0');
    final yy = (dt.year + 543) % 100;
    final hh = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$dd/$mm/$yy $hh:$min น.';
  }
}

/// Clean, compact bar directly above the live TradingView chart:
/// Shows plan time (from latest closed candle), valid-until time,
/// and the "กราฟ Magic AI (แคปจริง)" button.
class AiPlanTimingAndSnapshotBar extends StatelessWidget {
  const AiPlanTimingAndSnapshotBar({
    super.key,
    required this.insight,
    required this.candles,
    required this.analysis,
    required this.plan,
    required this.timeframe,
    required this.formatPrice,
    required this.isShort,
    this.showDemandSupply = false,
    this.showFvg = false,
    this.showOrderBlock = false,
    this.showFibo = true,
  });

  final AiMarketInsight insight;
  final List<OhlcvCandle> candles;
  final ChartAiAnalysis analysis;
  final AiHorizonPlan plan;
  final String timeframe;
  final String Function(double) formatPrice;
  final bool isShort;
  final bool showDemandSupply;
  final bool showFvg;
  final bool showOrderBlock;
  final bool showFibo;

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    final timing = AiPlanTimingInfo.compute(
      candles: candles,
      timeframe: timeframe,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: palette.surfaceSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.border),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          Wrap(
            spacing: 12,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Text(
                'แท่งปิดล่าสุด: ${timing.closedTimeLabel}',
                style: TextStyle(
                  fontFamily: 'JetBrains Mono',
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: palette.inkPrimary,
                ),
              ),
              Text(
                '· ใช้ได้ถึง ${timing.validUntilLabel} (${timing.validityHorizonLabel})',
                style: TextStyle(
                  fontFamily: 'JetBrains Mono',
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: palette.inkMuted,
                ),
              ),
            ],
          ),
          FilledButton.icon(
            onPressed: () => AiPlanSnapshotDialog.open(
              context,
              insight: insight,
              candles: candles,
              analysis: analysis,
              plan: plan,
              timing: timing,
              timeframe: timeframe,
              formatPrice: formatPrice,
              isShort: isShort,
              showDemandSupply: showDemandSupply,
              showFvg: showFvg,
              showOrderBlock: showOrderBlock,
              showFibo: showFibo,
            ),
            style: FilledButton.styleFrom(
              backgroundColor: KairoColors.dimeMint,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
              visualDensity: VisualDensity.compact,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            icon: const Icon(Icons.auto_awesome_rounded, size: 15),
            label: const Text(
              'กราฟ Magic AI (แคปจริง)',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

/// Real TradingView Screenshot Magic AI Modal:
/// Captures the REAL live TradingView chart via `chart.takeScreenshot()` and
/// overlays pixel-accurate Entry/TP/SL zones, closed-candle marker, and Thai AI notes.
class AiPlanSnapshotDialog extends StatelessWidget {
  const AiPlanSnapshotDialog({
    super.key,
    required this.insight,
    required this.analysis,
    required this.plan,
    required this.timing,
    required this.timeframe,
    required this.formatPrice,
    required this.capturedDataUrl,
    required this.capturedBytes,
  });

  final AiMarketInsight insight;
  final ChartAiAnalysis analysis;
  final AiHorizonPlan plan;
  final AiPlanTimingInfo timing;
  final String timeframe;
  final String Function(double) formatPrice;
  final String capturedDataUrl;
  final Uint8List? capturedBytes;

  static Future<void> open(
    BuildContext context, {
    required AiMarketInsight insight,
    required List<OhlcvCandle> candles,
    required ChartAiAnalysis analysis,
    required AiHorizonPlan plan,
    required AiPlanTimingInfo timing,
    required String timeframe,
    required String Function(double) formatPrice,
    required bool isShort,
    bool showDemandSupply = false,
    bool showFvg = false,
    bool showOrderBlock = false,
    bool showFibo = true,
  }) {
    final dataUrl = captureTradingViewMagicPng(
      insight.assetId,
      <String, dynamic>{
        'symbol': insight.symbol,
        'tf': timeframe,
        'closedTime': timing.closedTimeLabel,
        'validUntil': timing.validUntilLabel,
        'entryLow': plan.entryLow,
        'entryHigh': plan.entryHigh,
        'tp1': plan.takeProfit1,
        'tp2': plan.takeProfit2,
        'stopLoss': plan.stopLoss,
        'entryText': '${formatPrice(plan.entryLow)}–${formatPrice(plan.entryHigh)}',
        'tp1Text': formatPrice(plan.takeProfit1),
        'slText': formatPrice(plan.stopLoss),
        'showDemandSupply': showDemandSupply,
        'showFvg': showFvg,
        'showOrderBlock': showOrderBlock,
        'showFibo': showFibo,
        'fib500': analysis.fib500,
        'fib618': analysis.fib618,
        if (analysis.demandZone != null)
          'demandZone': analysis.demandZone!.toJson(),
        if (analysis.supplyZone != null)
          'supplyZone': analysis.supplyZone!.toJson(),
        if (analysis.fvgZone != null) 'fvgZone': analysis.fvgZone!.toJson(),
        if (analysis.orderBlockZone != null)
          'orderBlockZone': analysis.orderBlockZone!.toJson(),
      },
    );

    Uint8List? pngBytes;
    if (dataUrl.startsWith('data:image/png;base64,')) {
      try {
        pngBytes = base64Decode(dataUrl.split(',').last);
      } catch (_) {}
    }

    return showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (_) => AiPlanSnapshotDialog(
        insight: insight,
        analysis: analysis,
        plan: plan,
        timing: timing,
        timeframe: timeframe,
        formatPrice: formatPrice,
        capturedDataUrl: dataUrl,
        capturedBytes: pngBytes,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 960),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: palette.border, width: 1.2),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: palette.mintSoft,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.auto_awesome_rounded,
                        size: 19,
                        color: palette.mintAccent,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'กราฟ Magic AI · ${insight.symbol} ($timeframe)',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: palette.inkPrimary,
                            ),
                          ),
                          Text(
                            'แคปจากกราฟ TradingView ของจริง แล้ววาดโซน Entry / TP / SL และเส้นทางแผน AI ทับลงบนภาพจริง',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: palette.inkSubtle,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (capturedDataUrl.isNotEmpty)
                      OutlinedButton.icon(
                        onPressed: () => downloadMagicPng(
                          capturedDataUrl,
                          'kairo-magic-${insight.symbol.replaceAll('/', '')}-$timeframe.png',
                        ),
                        icon: const Icon(Icons.download_rounded, size: 16),
                        label: const Text('บันทึกรูป'),
                      ),
                    const SizedBox(width: 6),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Real Captured TradingView Image with AI Zones & Callouts
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: palette.surfaceSoft,
                      border: Border.all(color: palette.border),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: capturedBytes != null
                        ? Image.memory(
                            capturedBytes!,
                            fit: BoxFit.contain,
                            gaplessPlayback: true,
                          )
                        : Padding(
                            padding: const EdgeInsets.all(36),
                            child: Center(
                              child: Text(
                                'กรุณาเปิดกราฟในโหมด TradingView เพื่อให้ AI แคปภาพกราฟจริงและวาดโซนวิเคราะห์ทับลงไป',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: palette.inkMuted,
                                ),
                              ),
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 12),

                // Concise 3-item Plan Legend
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: palette.surfaceSoft,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: palette.border),
                  ),
                  child: Text(
                    'สภาวะตลาด: ${analysis.marketRegimeThai} · AI เลือกใช้: ${analysis.aiSelectedCombo.join(' + ')}\n'
                    'เวลาคิดแผน (แท่งปิดล่าสุด): ${timing.closedTimeLabel} · ใช้ได้ถึง: ${timing.validUntilLabel}\n'
                    '① โซนน่าเข้า Entry: ${formatPrice(plan.entryLow)}–${formatPrice(plan.entryHigh)}   '
                    '② เป้าทำกำไร TP1: ${formatPrice(plan.takeProfit1)} / TP2: ${formatPrice(plan.takeProfit2)}   '
                    '③ ยกเลิกแผนทันทีเมื่อปิดหลุด SL: ${formatPrice(plan.stopLoss)}',
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.6,
                      color: palette.inkPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
