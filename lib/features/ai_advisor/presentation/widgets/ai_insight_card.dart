import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/kairo_colors.dart';
import '../../../../core/utils/kairo_formatters.dart';
import '../../domain/entities/ai_engine_type.dart';
import '../../domain/entities/ai_market_insight.dart';
import '../providers/ai_insight_providers.dart';
import 'ai_visual_graphics.dart';
import 'asset_logo_avatar.dart';

/// Unified, zero-clutter Tactile Editorial Card shared across ALL 7 asset
/// categories (Stocks, ETFs, SET, DR, Gold, Forex, Crypto).
///
/// Keeps the scan/browse surface calm and beginner-friendly (logo, price,
/// 1 visual gauge + sparkline, 1 plain-Thai takeaway) while detailed numbers
/// (`Entry`, `SL`, `TP1`, `TP2`, `Pips`, `Lot`, `5-Axis Radar`) open cleanly
/// inside the detail modal on tap.
class AiInsightCard extends ConsumerStatefulWidget {
  const AiInsightCard({
    super.key,
    required this.insight,
    required this.onTap,
  });

  final AiMarketInsight insight;
  final VoidCallback onTap;

  @override
  ConsumerState<AiInsightCard> createState() => _AiInsightCardState();
}

class _AiInsightCardState extends ConsumerState<AiInsightCard> {
  bool _isHovered = false;
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final insight = widget.insight;
    final isForex = insight.category == KairoAssetCategory.forex;

    final displayInThb = ref.watch(displayInThbProvider);
    final usdThb = ref.watch(liveUsdThbRateProvider);
    final isStarred =
        ref.watch(watchlistIdsProvider).contains(insight.assetId);
    final liveTick = ref.watch(
      livePriceTicksProvider.select((Map<String, LivePriceTick> m) => m[insight.assetId]),
    );
    final effectivePrice =
        (liveTick != null && liveTick.price > 0) ? liveTick.price : insight.price;
    final effectiveChangePct =
        liveTick != null ? liveTick.changePct : insight.changePct;

    final formattedPrice = KairoFormatters.formatPrice(
      effectivePrice,
      nativeCurrency: insight.currency,
      displayInThb: displayInThb && (!isForex || insight.currency == 'THB'),
      usdThbRate: usdThb,
      quoteCurrency: insight.quoteCurrency,
    );
    final isUp = effectiveChangePct >= 0;
    final changeColor = isUp ? KairoColors.buyEmerald : KairoColors.sellCoral;

    // Unified Semantic Badge & Color (handles 2-way Forex vs 3-zone Stocks cleanly)
    late final Color statusColor;
    late final Color statusBg;
    late final String statusLabel;
    late final double visualGaugeVal;
    late final String gaugeHint;

    if (isForex) {
      if (insight.signalDirection == 'LONG') {
        statusColor = KairoColors.buyEmerald;
        statusBg = palette.buyBg();
        statusLabel = 'สัญญาณ BUY';
        visualGaugeVal = 0.20;
        gaugeHint = 'จังหวะซื้อ (Long)';
      } else if (insight.signalDirection == 'SHORT') {
        statusColor = KairoColors.sellCoral;
        statusBg = palette.sellBg();
        statusLabel = 'สัญญาณ SELL';
        visualGaugeVal = 0.80;
        gaugeHint = 'จังหวะขาย (Short)';
      } else {
        statusColor = KairoColors.holdAmber;
        statusBg = palette.holdBg();
        statusLabel = 'รอดูจังหวะ';
        visualGaugeVal = 0.50;
        gaugeHint = 'รอสัญญาณชัด';
      }
    } else {
      final zp = ZoneVisualPalette.fromZone(insight.zone, palette);
      statusColor = zp.foreground;
      statusBg = zp.softBackground;
      statusLabel = insight.zone.label;
      visualGaugeVal = insight.gaugeValue;
      gaugeHint = insight.zone.shortHint;
    }

    final plainTakeaway = isForex
        ? (insight.signalDirection == 'LONG'
            ? 'AI มองแนวโน้มกำลังฟื้นตัวขึ้น มีแผนตั้งเป้าทำกำไร +${KairoFormatters.commaInt(insight.tp1Pips.round())} Pips พร้อมจุดป้องกัน SL ชัดเจน'
            : insight.signalDirection == 'SHORT'
                ? 'AI มองแรงขายยังคุมตลาด แนะนำฝั่ง SELL รอทำกำไรด้านล่าง +${KairoFormatters.commaInt(insight.tp1Pips.round())} Pips'
                : 'ราคายังแกว่งตัวในกรอบแคบ AI แนะนำรอจังหวะเบรกกรอบก่อนค่อยเข้า')
        : insight.headlineThai;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() {
        _isHovered = false;
        _isPressed = false;
      }),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapCancel: () => setState(() => _isPressed = false),
        onTapUp: (_) => setState(() => _isPressed = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _isPressed ? 0.988 : (_isHovered ? 1.008 : 1.0),
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: _isHovered
                    ? statusColor.withValues(alpha: 0.55)
                    : palette.border,
                width: _isHovered ? 1.4 : 1.0,
              ),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: Colors.black.withValues(
                    alpha: palette.isDark
                        ? (_isHovered ? 0.28 : 0.14)
                        : (_isHovered ? 0.06 : 0.025),
                  ),
                  blurRadius: _isHovered ? 24 : 12,
                  offset: Offset(0, _isHovered ? 8 : 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                // 1. Clean Top Identity: Circular Logo + Symbol/Subtitle + Favorite Star
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    Hero(
                      tag: 'kairo-logo-${insight.assetId}',
                      child: AssetLogoAvatar(insight: insight, size: 46),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Flexible(
                                child: Text(
                                  insight.symbol,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontFamily: 'JetBrains Mono',
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: insight.category.accentColor
                                      .withValues(alpha: 0.11),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  insight.category.shortThai,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: insight.category.accentColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            insight.thaiSubtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodyMedium?.copyWith(
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip:
                          isStarred ? 'นำออกจากรายการโปรด' : 'ติดดาวรายการโปรด',
                      onPressed: () => ref
                          .read(watchlistIdsProvider.notifier)
                          .toggle(insight.assetId),
                      icon: Icon(
                        isStarred
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        color: isStarred
                            ? KairoColors.holdAmber
                            : palette.inkSubtle,
                        size: 21,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // 2. Price + Sparkline + Simple Visual Gauge (Zero Number Clutter)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: palette.canvas,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              formattedPrice,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'JetBrains Mono',
                                fontSize: 17.5,
                                fontWeight: FontWeight.w700,
                                color: palette.inkPrimary,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${isUp ? '▲' : '▼'} ${KairoFormatters.formatSignedPct(effectiveChangePct)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'JetBrains Mono',
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: changeColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      AiSparklineMini(
                        points: insight.sparkline,
                        color: changeColor,
                        width: 72,
                        height: 34,
                      ),
                      const SizedBox(width: 12),
                      _SimpleVisualGauge(
                        value: visualGaugeVal,
                        color: statusColor,
                        hint: gaugeHint,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                // 3. Single Clear Status Badge + Pattern Tag
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: statusBg,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: statusColor.withValues(alpha: 0.28),
                        ),
                      ),
                      child: Text(
                        statusLabel,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: statusColor,
                        ),
                      ),
                    ),
                    Text(
                      insight.chartPatternThai.split(' (').first,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: palette.inkMuted,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                // 4. Plain-Thai 1-Takeaway Explanation (Easy for Absolute Beginners)
                Text(
                  plainTakeaway,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodyMedium?.copyWith(
                    fontSize: 13.5,
                    height: 1.48,
                    color: palette.inkPrimary,
                  ),
                ),

                const SizedBox(height: 14),
                  ],
                ),

                // 5. Minimal Editorial Footer CTA
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        isForex
                            ? 'ความมั่นใจ AI ${insight.confluencePassed}/${insight.confluenceTotal}'
                            : 'คะแนน AI ${insight.aiScore}/100',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: palette.inkSubtle,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          isForex ? 'ดูจุดเข้า & TP/SL' : 'เปิดกราฟ & แผน AI',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: palette.mintAccent,
                          ),
                        ),
                        const SizedBox(width: 4),
                        AnimatedSlide(
                          offset: _isHovered
                              ? const Offset(0.18, 0)
                              : Offset.zero,
                          duration: const Duration(milliseconds: 180),
                          child: Icon(
                            Icons.arrow_forward_rounded,
                            size: 15,
                            color: palette.mintAccent,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SimpleVisualGauge extends StatelessWidget {
  const _SimpleVisualGauge({
    required this.value,
    required this.color,
    required this.hint,
  });

  final double value;
  final Color color;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    return SizedBox(
      width: 78,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          SizedBox(
            width: 78,
            height: 36,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0.5, end: value.clamp(0.05, 0.95)),
              duration: const Duration(milliseconds: 650),
              curve: Curves.easeOutBack,
              builder: (BuildContext context, double animatedVal, _) {
                return CustomPaint(
                  painter: _CalmZoneArcPainter(
                    normalizedValue: animatedVal,
                    activeColor: color,
                    needleColor: palette.inkPrimary,
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 2),
          Text(
            hint,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 9.8,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class ZoneVisualPalette {
  const ZoneVisualPalette({
    required this.foreground,
    required this.softBackground,
    required this.icon,
  });

  final Color foreground;
  final Color softBackground;
  final IconData icon;

  factory ZoneVisualPalette.fromZone(
    MarketActionZone zone,
    KairoPalette palette,
  ) {
    return switch (zone) {
      MarketActionZone.buyZone => ZoneVisualPalette(
          foreground: KairoColors.buyEmerald,
          softBackground: palette.buyBg(),
          icon: Icons.check_circle_outline_rounded,
        ),
      MarketActionZone.holdZone => ZoneVisualPalette(
          foreground: KairoColors.holdAmber,
          softBackground: palette.holdBg(),
          icon: Icons.schedule_rounded,
        ),
      MarketActionZone.sellZone => ZoneVisualPalette(
          foreground: KairoColors.sellCoral,
          softBackground: palette.sellBg(),
          icon: Icons.local_fire_department_outlined,
        ),
    };
  }
}

class ZoneStatusPill extends StatelessWidget {
  const ZoneStatusPill({
    super.key,
    required this.zone,
  });

  final MarketActionZone zone;

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    final zp = ZoneVisualPalette.fromZone(zone, palette);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
      decoration: BoxDecoration(
        color: zp.softBackground,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: zp.foreground.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(zp.icon, size: 13.5, color: zp.foreground),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              zone.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: zp.foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CalmZoneArcPainter extends CustomPainter {
  const _CalmZoneArcPainter({
    required this.normalizedValue,
    required this.activeColor,
    required this.needleColor,
  });

  final double normalizedValue;
  final Color activeColor;
  final Color needleColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height - 3);
    final radius = math.min(size.width / 2 - 5, size.height - 6);
    final rect = Rect.fromCircle(center: center, radius: radius);

    const strokeWidth = 7.0;
    const gapRadians = 0.09;
    const segmentSweep = (math.pi - (gapRadians * 2)) / 3;

    final segments = <(double start, Color color)>[
      (math.pi, KairoColors.buyEmerald),
      (math.pi + segmentSweep + gapRadians, KairoColors.holdAmber),
      (math.pi + (segmentSweep + gapRadians) * 2, KairoColors.sellCoral),
    ];

    for (final seg in segments) {
      final active = seg.$2 == activeColor;
      canvas.drawArc(
        rect,
        seg.$1,
        segmentSweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.round
          ..color = seg.$2.withValues(alpha: active ? 0.95 : 0.22),
      );
    }

    final angle = math.pi + (normalizedValue * math.pi);
    final tip = Offset(
      center.dx + math.cos(angle) * (radius - 2),
      center.dy + math.sin(angle) * (radius - 2),
    );
    canvas.drawLine(
      center,
      tip,
      Paint()
        ..color = needleColor
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(center, 3.4, Paint()..color = needleColor);
  }

  @override
  bool shouldRepaint(covariant _CalmZoneArcPainter oldDelegate) =>
      oldDelegate.normalizedValue != normalizedValue ||
      oldDelegate.activeColor != activeColor;
}
