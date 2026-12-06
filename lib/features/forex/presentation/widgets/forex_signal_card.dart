import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/kairo_colors.dart';
import '../../../../core/utils/kairo_formatters.dart';
import '../../../ai_advisor/domain/entities/ai_market_insight.dart';
import '../../../ai_advisor/presentation/providers/ai_insight_providers.dart';
import '../../../ai_advisor/presentation/widgets/asset_logo_avatar.dart';

/// Dedicated Leveraged Forex Signal Ticket Card.
///
/// Deliberately distinct from Stock cards: highlights 2-way signal direction
/// (`BUY LONG` / `SELL SHORT` / `WAIT`), 6-factor confluence score, exact Entry,
/// Stop-Loss in Pips, Take-Profit 1/2 in Pips, and Risk:Reward ratio.
class ForexSignalCard extends ConsumerStatefulWidget {
  const ForexSignalCard({
    super.key,
    required this.insight,
    required this.onTap,
  });

  final AiMarketInsight insight;
  final VoidCallback onTap;

  @override
  ConsumerState<ForexSignalCard> createState() => _ForexSignalCardState();
}

class _ForexSignalCardState extends ConsumerState<ForexSignalCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    final insight = widget.insight;
    final plan = insight.plans.first; // M15/H1 Precision Signal
    final displayInThb = ref.watch(displayInThbProvider);
    final usdThb = ref.watch(liveUsdThbRateProvider);

    final isLong = insight.signalDirection == 'LONG';
    final isShort = insight.signalDirection == 'SHORT';

    final signalColor = isLong
        ? KairoColors.buyEmerald
        : isShort
            ? KairoColors.sellCoral
            : KairoColors.holdAmber;
    final signalBg = isLong
        ? palette.buyBg()
        : isShort
            ? palette.sellBg()
            : palette.holdBg();
    final signalText = isLong
        ? 'BUY (ขาขึ้น)'
        : isShort
            ? 'SELL (ขาลง)'
            : 'WAIT (รอเบรก)';

    String fmt(double v) => KairoFormatters.formatPrice(
          v,
          nativeCurrency: insight.currency,
          displayInThb: displayInThb && insight.currency == 'THB',
          usdThbRate: usdThb,
          quoteCurrency: insight.quoteCurrency,
        );

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _isHovered ? 1.012 : 1.0,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutBack,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: _isHovered
                    ? signalColor.withValues(alpha: 0.65)
                    : palette.border,
                width: _isHovered ? 1.5 : 1.1,
              ),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: Colors.black.withValues(
                    alpha: palette.isDark ? 0.24 : (_isHovered ? 0.08 : 0.03),
                  ),
                  blurRadius: _isHovered ? 22 : 12,
                  offset: Offset(0, _isHovered ? 8 : 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                // Header: Dual Flag + Symbol + Live Rate + 2-Way Signal Pill
                Row(
                  children: <Widget>[
                    AssetLogoAvatar(insight: insight, size: 42),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            insight.symbol,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Plus Jakarta Sans',
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '${fmt(insight.price)}  (${KairoFormatters.formatSignedPct(insight.changePct)})',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Plus Jakarta Sans',
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: insight.changePct >= 0
                                  ? KairoColors.buyEmerald
                                  : KairoColors.sellCoral,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: signalBg,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: signalColor.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Text(
                        signalText,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: signalColor,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Confluence & Pattern Strip
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: <Widget>[
                    _TinyFxPill(
                      text:
                          'AI Confluence ${insight.confluencePassed}/${insight.confluenceTotal}',
                      fg: signalColor,
                      bg: signalBg,
                    ),
                    _TinyFxPill(
                      text: 'R:R 1:${plan.riskReward}',
                      fg: KairoColors.dimeMint,
                      bg: palette.mintSoft,
                    ),
                    _TinyFxPill(
                      text: insight.chartPatternThai.split(' (').first,
                      fg: palette.inkMuted,
                      bg: palette.surfaceSoft,
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Signal Ticket Grid: Entry, SL (Pips), TP1 (Pips), TP2 (Pips)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: palette.canvas,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: palette.border),
                  ),
                  child: Column(
                    children: <Widget>[
                      _TicketRow(
                        label: 'จุดเข้า (Entry)',
                        value:
                            '${fmt(plan.entryLow)} – ${fmt(plan.entryHigh)}',
                        valueColor: palette.inkPrimary,
                      ),
                      const SizedBox(height: 6),
                      _TicketRow(
                        label: 'ตัดขาดทุน (SL)',
                        value:
                            '${fmt(plan.stopLoss)}  (-${KairoFormatters.commaInt(insight.slPips.round())} Pips)',
                        valueColor: KairoColors.sellCoral,
                      ),
                      const SizedBox(height: 6),
                      _TicketRow(
                        label: 'เป้าทำกำไร 1 (TP1)',
                        value:
                            '${fmt(plan.takeProfit1)}  (+${KairoFormatters.commaInt(insight.tp1Pips.round())} Pips)',
                        valueColor: KairoColors.buyEmerald,
                      ),
                      const SizedBox(height: 6),
                      _TicketRow(
                        label: 'เป้าทำกำไร 2 (TP2)',
                        value:
                            '${fmt(plan.takeProfit2)}  (+${KairoFormatters.commaInt(insight.tp2Pips.round())} Pips)',
                        valueColor: KairoColors.dimeTeal,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 10),

                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        'คำนวณ Lot & ดูกราฟ H1/H4',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: palette.inkSubtle,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.candlestick_chart_rounded,
                      size: 16,
                      color: signalColor,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'เปิดห้องสัญญาณ',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: signalColor,
                      ),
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

class _TinyFxPill extends StatelessWidget {
  const _TinyFxPill({
    required this.text,
    required this.fg,
    required this.bg,
  });

  final String text;
  final Color fg;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}

class _TicketRow extends StatelessWidget {
  const _TicketRow({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: palette.inkMuted,
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontFamily: 'Plus Jakarta Sans',
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: valueColor,
            ),
          ),
        ),
      ],
    );
  }
}
