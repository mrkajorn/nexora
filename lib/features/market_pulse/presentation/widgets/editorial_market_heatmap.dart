import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/kairo_colors.dart';
import '../../../../core/utils/kairo_formatters.dart';
import '../../../ai_advisor/domain/entities/ai_engine_type.dart';
import '../../../ai_advisor/domain/entities/ai_market_insight.dart';

/// 3. Live Market Heatmap & Capital Flow across all 7 asset categories.
/// Tap any heatmap block to jump straight to that asset's TradingView chart.
class EditorialMarketHeatmap extends StatefulWidget {
  const EditorialMarketHeatmap({
    super.key,
    required this.allItems,
    required this.onSelectAsset,
  });

  final List<AiMarketInsight> allItems;
  final ValueChanged<AiMarketInsight> onSelectAsset;

  @override
  State<EditorialMarketHeatmap> createState() => _EditorialMarketHeatmapState();
}

class _EditorialMarketHeatmapState extends State<EditorialMarketHeatmap> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    if (widget.allItems.isEmpty) return const SizedBox.shrink();

    // Compute average daily change per category for Capital Flow
    final byCat = <KairoAssetCategory, List<double>>{};
    for (final item in widget.allItems) {
      byCat.putIfAbsent(item.category, () => <double>[]).add(item.changePct);
    }
    final catFlows = byCat.entries.map((e) {
      final avg = e.value.reduce((a, b) => a + b) / math.max(1, e.value.length);
      return (cat: e.key, avgPct: avg);
    }).toList()
      ..sort((a, b) => b.avgPct.compareTo(a.avgPct));

    // Top 12 most active movers for the heatmap tiles
    final movers = List<AiMarketInsight>.from(widget.allItems)
      ..sort((a, b) => b.changePct.abs().compareTo(a.changePct.abs()));
    final topTiles = movers.take(12).toList(growable: false);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(
                Icons.grid_view_rounded,
                size: 18,
                color: KairoColors.dimeMint,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'แผนที่กระแสเงิน & ความร้อนตลาด (Live Heatmap)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: palette.inkPrimary,
                      ),
                    ),
                    Text(
                      'สีเขียว = เงินไหลเข้า · สีอิฐ = แรงขาย · กดเพื่อเปิดกราฟ',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, color: palette.inkSubtle),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: () => setState(() => _expanded = !_expanded),
                icon: Icon(
                  _expanded
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  size: 18,
                ),
                label: Text(_expanded ? 'ซ่อน' : 'แสดง'),
              ),
            ],
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: !_expanded
                ? const SizedBox(width: double.infinity, height: 0)
                : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const SizedBox(height: 12),
                // Capital Flow Strip across 7 Categories
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: catFlows.map((flow) {
                    final up = flow.avgPct >= 0;
                    final col =
                        up ? KairoColors.buyEmerald : KairoColors.sellCoral;
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: col.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: col.withValues(alpha: 0.28)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(flow.cat.icon, size: 13, color: col),
                          const SizedBox(width: 5),
                          Text(
                            flow.cat.shortThai,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: palette.inkPrimary,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            KairoFormatters.formatSignedPct(flow.avgPct),
                            style: TextStyle(
                              fontFamily: 'JetBrains Mono',
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: col,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(growable: false),
                ),
                const SizedBox(height: 12),
                // Interactive Asset Heatmap Grid
                LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints box) {
                    final cols = box.maxWidth >= 1000
                        ? 6
                        : box.maxWidth >= 640
                            ? 4
                            : 2;
                    const gap = 8.0;
                    final tileW = math.max(
                      80.0,
                      (box.maxWidth - gap * (cols - 1)) / cols,
                    );
                    return Wrap(
                      spacing: gap,
                      runSpacing: gap,
                      children: topTiles.map((AiMarketInsight item) {
                        return SizedBox(
                          width: tileW,
                          child: _HeatmapBlock(
                            insight: item,
                            onTap: () => widget.onSelectAsset(item),
                          ),
                        );
                      }).toList(growable: false),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeatmapBlock extends StatefulWidget {
  const _HeatmapBlock({
    required this.insight,
    required this.onTap,
  });

  final AiMarketInsight insight;
  final VoidCallback onTap;

  @override
  State<_HeatmapBlock> createState() => _HeatmapBlockState();
}

class _HeatmapBlockState extends State<_HeatmapBlock> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final pct = widget.insight.changePct;
    final up = pct >= 0;
    final intensity = (pct.abs() / 4.5).clamp(0.18, 0.88);
    final base = up ? KairoColors.buyEmerald : KairoColors.sellCoral;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedScale(
          scale: _hovered ? 1.025 : 1.0,
          duration: const Duration(milliseconds: 160),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            decoration: BoxDecoration(
              color: base.withValues(alpha: intensity * 0.26 + 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: base.withValues(alpha: _hovered ? 0.85 : 0.35),
                width: _hovered ? 1.5 : 1.0,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        widget.insight.symbol,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'JetBrains Mono',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Text(
                      widget.insight.category.shortThai,
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        color: base,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  KairoFormatters.formatSignedPct(pct),
                  style: TextStyle(
                    fontFamily: 'JetBrains Mono',
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: base,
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
