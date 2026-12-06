import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/kairo_colors.dart';
import '../../../ai_advisor/domain/entities/ai_market_insight.dart';
import '../../../ai_advisor/presentation/providers/ai_insight_providers.dart';

/// 3. Watchlist ★ + "ใกล้แตะจุดเข้า Entry" Live Scanner Strip.
/// Automatically highlights assets within ~1.8% of their AI Entry Zone + starred favorites.
class WatchlistAndEntryScanner extends ConsumerStatefulWidget {
  const WatchlistAndEntryScanner({
    super.key,
    required this.allItems,
    required this.onSelectAsset,
  });

  final List<AiMarketInsight> allItems;
  final ValueChanged<AiMarketInsight> onSelectAsset;

  @override
  ConsumerState<WatchlistAndEntryScanner> createState() =>
      _WatchlistAndEntryScannerState();
}

class _WatchlistAndEntryScannerState
    extends ConsumerState<WatchlistAndEntryScanner> {
  bool _showWatchlistTab = false;
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    final watchlist = ref.watch(watchlistIdsProvider);
    if (widget.allItems.isEmpty) return const SizedBox.shrink();

    // Scan for assets closest to their AI Entry Zone
    final scored = widget.allItems.map((AiMarketInsight item) {
      final plan = item.plans.isNotEmpty ? item.plans.first : null;
      final entryMid = plan != null
          ? (plan.entryLow + plan.entryHigh) / 2
          : item.price;
      final inZone = plan != null &&
          item.price >= plan.entryLow * 0.996 &&
          item.price <= plan.entryHigh * 1.004;
      final distPct =
          ((item.price - entryMid).abs() / math.max(1e-6, entryMid)) * 100.0;
      return (item: item, distPct: distPct, inZone: inZone);
    }).toList()
      ..sort((a, b) => a.distPct.compareTo(b.distPct));

    final nearEntry = scored.take(8).toList(growable: false);
    final starred = widget.allItems
        .where((AiMarketInsight i) => watchlist.contains(i.assetId))
        .toList(growable: false);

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
              Icon(
                _showWatchlistTab
                    ? Icons.star_rounded
                    : Icons.track_changes_rounded,
                size: 18,
                color: _showWatchlistTab
                    ? KairoColors.holdAmber
                    : KairoColors.buyEmerald,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      _showWatchlistTab
                          ? 'รายการโปรดของคุณ (${starred.length})'
                          : 'สแกนเนอร์ใกล้จุดเข้า (${nearEntry.length}) & รายการโปรด',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: palette.inkPrimary,
                      ),
                    ),
                    Text(
                      'คัดสินทรัพย์ที่ราคาใกล้โซน Entry ที่สุด + ★ รายการที่บันทึกไว้ (${starred.length})',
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
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: palette.surfaceSoft,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: palette.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      _ScannerTabPill(
                        label: 'ใกล้จุดเข้า (${nearEntry.length})',
                        active: !_showWatchlistTab,
                        onTap: () => setState(() => _showWatchlistTab = false),
                      ),
                      _ScannerTabPill(
                        label: '★ รายการโปรด (${starred.length})',
                        active: _showWatchlistTab,
                        onTap: () => setState(() => _showWatchlistTab = true),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                if (_showWatchlistTab)
                  starred.isEmpty
                      ? Text(
                          'ยังไม่มีรายการโปรด — กดปุ่มดาว ★ ที่การ์ดหรือหน้ากราฟสินทรัพย์เพื่อบันทึกไว้ดูเร็วๆ',
                          style:
                              TextStyle(fontSize: 12, color: palette.inkMuted),
                        )
                      : Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: starred.map((AiMarketInsight item) {
                            return _ScannerChip(
                              symbol: item.symbol,
                              badge: '${item.aiScore}/100',
                              highlight: item.aiScore >= 70,
                              isStarred: true,
                              onTap: () => widget.onSelectAsset(item),
                              onToggleStar: () => ref
                                  .read(watchlistIdsProvider.notifier)
                                  .toggle(item.assetId),
                            );
                          }).toList(growable: false),
                        )
                else
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: nearEntry.map((entry) {
                      final badge = entry.inZone
                          ? 'ถึงจุดเข้า!'
                          : 'ห่าง ${entry.distPct.toStringAsFixed(1)}%';
                      return _ScannerChip(
                        symbol: entry.item.symbol,
                        badge: badge,
                        highlight: entry.inZone,
                        isStarred: watchlist.contains(entry.item.assetId),
                        onTap: () => widget.onSelectAsset(entry.item),
                        onToggleStar: () => ref
                            .read(watchlistIdsProvider.notifier)
                            .toggle(entry.item.assetId),
                      );
                    }).toList(growable: false),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ScannerTabPill extends StatelessWidget {
  const _ScannerTabPill({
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
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active ? palette.inkPrimary : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: active ? palette.canvas : palette.inkMuted,
          ),
        ),
      ),
    );
  }
}

class _ScannerChip extends StatelessWidget {
  const _ScannerChip({
    required this.symbol,
    required this.badge,
    required this.highlight,
    required this.isStarred,
    required this.onTap,
    required this.onToggleStar,
  });

  final String symbol;
  final String badge;
  final bool highlight;
  final bool isStarred;
  final VoidCallback onTap;
  final VoidCallback onToggleStar;

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    final col = highlight ? KairoColors.buyEmerald : KairoColors.holdAmber;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: col.withValues(alpha: 0.09),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: col.withValues(alpha: 0.32)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            GestureDetector(
              onTap: onToggleStar,
              child: Icon(
                isStarred ? Icons.star_rounded : Icons.star_border_rounded,
                size: 15,
                color: isStarred ? KairoColors.holdAmber : palette.inkSubtle,
              ),
            ),
            const SizedBox(width: 5),
            Text(
              symbol,
              style: TextStyle(
                fontFamily: 'JetBrains Mono',
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: palette.inkPrimary,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              badge,
              style: TextStyle(
                fontFamily: 'JetBrains Mono',
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: col,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
