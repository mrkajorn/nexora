import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/kairo_colors.dart';
import '../../../ai_advisor/domain/entities/ai_engine_type.dart';
import '../../../ai_advisor/domain/entities/ai_market_insight.dart';

/// 2. Live Currency Strength Meter across 8 major currencies:
/// USD, EUR, GBP, JPY, CHF, AUD, CAD, THB — calculated directly from live Forex pair % changes.
class CurrencyStrengthMeter extends StatelessWidget {
  const CurrencyStrengthMeter({
    super.key,
    required this.allItems,
    required this.onSelectPair,
  });

  final List<AiMarketInsight> allItems;
  final ValueChanged<AiMarketInsight> onSelectPair;

  static const List<String> _currencies = <String>[
    'USD',
    'EUR',
    'GBP',
    'JPY',
    'CHF',
    'AUD',
    'CAD',
    'THB',
  ];

  static const Map<String, String> _currencyFlags = <String, String>{
    'USD': '🇺🇸',
    'EUR': '🇪🇺',
    'GBP': '🇬🇧',
    'JPY': '🇯🇵',
    'CHF': '🇨🇭',
    'AUD': '🇦🇺',
    'CAD': '🇨🇦',
    'THB': '🇹🇭',
  };

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    final fxItems = allItems
        .where((AiMarketInsight i) => i.category == KairoAssetCategory.forex)
        .toList(growable: false);
    if (fxItems.isEmpty) return const SizedBox.shrink();

    // Aggregate relative strength from all live pairs
    final sums = <String, double>{for (final c in _currencies) c: 0.0};
    final counts = <String, int>{for (final c in _currencies) c: 0};

    for (final item in fxItems) {
      final clean = item.symbol.replaceAll('/', '').toUpperCase();
      if (clean.length < 6) continue;
      final base = clean.substring(0, 3);
      final quote = clean.substring(3, 6);
      final chg = item.changePct.clamp(-4.0, 4.0);
      if (sums.containsKey(base)) {
        sums[base] = sums[base]! + chg;
        counts[base] = counts[base]! + 1;
      }
      if (sums.containsKey(quote)) {
        sums[quote] = sums[quote]! - chg;
        counts[quote] = counts[quote]! + 1;
      }
    }

    final rawAvg = <String, double>{};
    for (final c in _currencies) {
      final n = math.max(1, counts[c]!);
      rawAvg[c] = sums[c]! / n;
    }

    final minVal = rawAvg.values.reduce(math.min);
    final maxVal = rawAvg.values.reduce(math.max);
    final span = math.max(0.2, maxVal - minVal);

    final ranked = _currencies.map((String code) {
      final norm = (((rawAvg[code]! - minVal) / span) * 72 + 18).clamp(12.0, 96.0);
      return (code: code, score: norm, raw: rawAvg[code]!);
    }).toList()
      ..sort((a, b) => b.score.compareTo(a.score));

    final strongest = ranked.first.code;
    final weakest = ranked.last.code;

    // Find best matching live pair for Strongest vs Weakest
    AiMarketInsight? bestPair;
    for (final item in fxItems) {
      final clean = item.symbol.replaceAll('/', '').toUpperCase();
      if (clean == '$strongest$weakest' || clean == '$weakest$strongest') {
        bestPair = item;
        break;
      }
    }
    bestPair ??= fxItems.first;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Icon(
                    Icons.equalizer_rounded,
                    size: 19,
                    color: KairoColors.dimeMint,
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'มิเตอร์ความแข็ง–อ่อน 8 สกุลเงินโลก (Currency Strength)',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: palette.inkPrimary,
                        ),
                      ),
                      Text(
                        'คำนวณจากคู่เงินสดทั้งหมด · จับคู่แข็งสุดชนอ่อนสุดเพื่อหาเทรนด์ชัด',
                        style:
                            TextStyle(fontSize: 11.5, color: palette.inkSubtle),
                      ),
                    ],
                  ),
                ],
              ),
              InkWell(
                onTap: () => onSelectPair(bestPair!),
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: KairoColors.buyEmerald.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: KairoColors.buyEmerald.withValues(alpha: 0.38),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        'คู่เด่น: $strongest แข็ง vs $weakest อ่อน → ${bestPair.symbol}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: KairoColors.buyEmerald,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        size: 14,
                        color: KairoColors.buyEmerald,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints box) {
              final cols = box.maxWidth >= 720 ? 4 : 2;
              const gap = 10.0;
              final tileW = (box.maxWidth - gap * (cols - 1)) / cols;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: ranked.map((entry) {
                  final strong = entry.score >= 60;
                  final weak = entry.score <= 40;
                  final col = strong
                      ? KairoColors.buyEmerald
                      : weak
                          ? KairoColors.sellCoral
                          : KairoColors.holdAmber;
                  return SizedBox(
                    width: tileW,
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: palette.surfaceSoft,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: palette.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Text(
                                '${_currencyFlags[entry.code] ?? ''} ${entry.code}',
                                style: TextStyle(
                                  fontFamily: 'JetBrains Mono',
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: palette.inkPrimary,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                '${entry.score.round()}',
                                style: TextStyle(
                                  fontFamily: 'JetBrains Mono',
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: col,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: SizedBox(
                              height: 6,
                              child: Stack(
                                children: <Widget>[
                                  Container(color: palette.border),
                                  TweenAnimationBuilder<double>(
                                    tween: Tween<double>(
                                      begin: 0,
                                      end: entry.score / 100.0,
                                    ),
                                    duration:
                                        const Duration(milliseconds: 520),
                                    curve: Curves.easeOutCubic,
                                    builder: (_, double v, __) {
                                      return FractionallySizedBox(
                                        widthFactor: v,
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
