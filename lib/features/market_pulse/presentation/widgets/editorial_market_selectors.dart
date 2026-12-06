import 'package:flutter/material.dart';

import '../../../../core/theme/kairo_colors.dart';
import '../../../../core/widgets/kairo_symmetric_grid.dart';
import '../../../ai_advisor/domain/entities/ai_engine_type.dart';
import '../../../ai_advisor/presentation/providers/ai_insight_providers.dart';

/// Tactile Editorial Scope Selector replacing plain text tabs for
/// "ครบทุกตลาด", "ตลาดหุ้น", and "ตลาดฟอเร็กซ์".
class EditorialMarketScopeSelector extends StatelessWidget {
  const EditorialMarketScopeSelector({
    super.key,
    required this.selectedScope,
    required this.totalCount,
    required this.stockCount,
    required this.forexCount,
    required this.onSelect,
  });

  final MarketScopeMode selectedScope;
  final int totalCount;
  final int stockCount;
  final int forexCount;
  final ValueChanged<MarketScopeMode> onSelect;

  @override
  Widget build(BuildContext context) {
    final cards = MarketScopeMode.values.map((MarketScopeMode mode) {
      final active = mode == selectedScope;
      final (IconData icon, Color accent, String subtitle, int count) =
          switch (mode) {
        MarketScopeMode.all => (
            Icons.public_rounded,
            KairoColors.dimeMint,
            'รวมทั้ง 7 ตลาดทั่วโลก',
            totalCount,
          ),
        MarketScopeMode.stockMarket => (
            Icons.candlestick_chart_rounded,
            const Color(0xFF3D5A80),
            'หุ้นสหรัฐ · ETF · หุ้นไทย · DR',
            stockCount,
          ),
        MarketScopeMode.forexMarket => (
            Icons.currency_exchange_rounded,
            KairoColors.holdAmber,
            'คู่เงินโลก · ทองคำ · คริปโต',
            forexCount,
          ),
      };

      return _ScopeFolioCard(
        title: mode.labelThai,
        subtitle: subtitle,
        count: count,
        icon: icon,
        accent: accent,
        active: active,
        onTap: () => onSelect(mode),
      );
    }).toList(growable: false);

    return KairoSymmetricGrid(
      desktopColumns: 3,
      tabletColumns: 3,
      mobileColumns: 1,
      desktopBreakpoint: 900,
      tabletBreakpoint: 680,
      horizontalGap: 14,
      verticalGap: 12,
      children: cards,
    );
  }
}

class _ScopeFolioCard extends StatefulWidget {
  const _ScopeFolioCard({
    required this.title,
    required this.subtitle,
    required this.count,
    required this.icon,
    required this.accent,
    required this.active,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final int count;
  final IconData icon;
  final Color accent;
  final bool active;
  final VoidCallback onTap;

  @override
  State<_ScopeFolioCard> createState() => _ScopeFolioCardState();
}

class _ScopeFolioCardState extends State<_ScopeFolioCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    final active = widget.active;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: active
                ? widget.accent.withValues(alpha: palette.isDark ? 0.16 : 0.08)
                : (_hovered ? palette.surfaceSoft : palette.surface),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: active
                  ? widget.accent
                  : (_hovered
                      ? widget.accent.withValues(alpha: 0.4)
                      : palette.border),
              width: active ? 1.6 : 1.0,
            ),
            boxShadow: active
                ? <BoxShadow>[
                    BoxShadow(
                      color: widget.accent.withValues(alpha: 0.10),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : const <BoxShadow>[],
          ),
          child: Row(
            children: <Widget>[
              ClipOval(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: active
                        ? widget.accent
                        : widget.accent.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    widget.icon,
                    size: 20,
                    color: active ? Colors.white : widget.accent,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: palette.inkPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: palette.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: active
                      ? widget.accent.withValues(alpha: 0.16)
                      : palette.surfaceSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${widget.count}',
                  style: TextStyle(
                    fontFamily: 'JetBrains Mono',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: active ? widget.accent : palette.inkMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Visual Editorial Category Deck with circular emblems, short Thai subtitles,
/// and live asset counts for every market category (US Stocks, ETFs, SET, DR, Gold, Crypto, Forex).
class EditorialCategoryDeck extends StatelessWidget {
  const EditorialCategoryDeck({
    super.key,
    required this.visibleCategories,
    required this.selectedCategory,
    required this.totalCount,
    required this.categoryCounts,
    required this.onSelect,
  });

  final List<KairoAssetCategory> visibleCategories;
  final KairoAssetCategory? selectedCategory;
  final int totalCount;
  final Map<KairoAssetCategory, int> categoryCounts;
  final ValueChanged<KairoAssetCategory?> onSelect;

  @override
  Widget build(BuildContext context) {
    final tiles = <Widget>[
      _CategoryMedalCard(
        label: 'ทุกหมวดหมู่',
        subtitle: 'รวมทุกสินทรัพย์',
        count: totalCount,
        icon: Icons.grid_view_rounded,
        accent: KairoColors.dimeMint,
        selected: selectedCategory == null,
        onTap: () => onSelect(null),
      ),
      ...visibleCategories.map((KairoAssetCategory cat) {
        final String subtitle = switch (cat) {
          KairoAssetCategory.usStock => 'หุ้นสหรัฐชั้นนำ',
          KairoAssetCategory.usEtf => 'กองทุนดัชนีโลก',
          KairoAssetCategory.thStock => 'หุ้นไทย SET50',
          KairoAssetCategory.thDr => 'DR หุ้นนอกเงินบาท',
          KairoAssetCategory.goldCommodity => 'ทองคำ & แร่โลก',
          KairoAssetCategory.crypto => 'สินทรัพย์ดิจิทัล',
          KairoAssetCategory.forex => 'คู่เงินตลาดโลก',
        };
        return _CategoryMedalCard(
          label: cat.shortThai,
          subtitle: subtitle,
          count: categoryCounts[cat] ?? 0,
          icon: cat.icon,
          accent: cat.accentColor,
          selected: selectedCategory == cat,
          onTap: () => onSelect(cat),
        );
      }),
    ];

    final desktopCols = tiles.length == 4
        ? 4
        : tiles.length == 5
            ? 5
            : 4;

    return KairoSymmetricGrid(
      desktopColumns: desktopCols,
      tabletColumns: 2,
      mobileColumns: 2,
      desktopBreakpoint: 860,
      tabletBreakpoint: 520,
      horizontalGap: 12,
      verticalGap: 12,
      children: tiles,
    );
  }
}

class _CategoryMedalCard extends StatefulWidget {
  const _CategoryMedalCard({
    required this.label,
    required this.subtitle,
    required this.count,
    required this.icon,
    required this.accent,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String subtitle;
  final int count;
  final IconData icon;
  final Color accent;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_CategoryMedalCard> createState() => _CategoryMedalCardState();
}

class _CategoryMedalCardState extends State<_CategoryMedalCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    final selected = widget.selected;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: selected
                ? widget.accent
                : (_hovered ? palette.surfaceSoft : palette.surface),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected
                  ? widget.accent
                  : (_hovered
                      ? widget.accent.withValues(alpha: 0.45)
                      : palette.border),
              width: selected ? 1.4 : 1.0,
            ),
            boxShadow: selected
                ? <BoxShadow>[
                    BoxShadow(
                      color: widget.accent.withValues(alpha: 0.22),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : const <BoxShadow>[],
          ),
          child: Row(
            children: <Widget>[
              ClipOval(
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: selected
                        ? Colors.white.withValues(alpha: 0.22)
                        : widget.accent.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    widget.icon,
                    size: 17,
                    color: selected ? Colors.white : widget.accent,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      widget.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: selected ? Colors.white : palette.inkPrimary,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      widget.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: selected
                            ? Colors.white.withValues(alpha: 0.86)
                            : palette.inkSubtle,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: selected
                      ? Colors.white.withValues(alpha: 0.22)
                      : palette.surfaceSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${widget.count}',
                  style: TextStyle(
                    fontFamily: 'JetBrains Mono',
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : palette.inkMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
