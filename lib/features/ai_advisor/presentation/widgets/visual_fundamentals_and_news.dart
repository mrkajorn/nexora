import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../../../core/theme/kairo_colors.dart';
import '../../../../core/utils/kairo_formatters.dart';
import '../../../../core/widgets/kairo_symmetric_grid.dart';
import '../../domain/entities/ai_market_insight.dart';
import '../../domain/repositories/ai_advisor_repository.dart';

/// Graphical 52-Week Price Range Scale + Visual Fundamental Metric Bars.
/// Replaces plain text chips so beginners can read valuation & price position in 2 seconds.
class VisualFundamentals52wCard extends StatelessWidget {
  const VisualFundamentals52wCard({
    super.key,
    required this.insight,
    required this.formatPrice,
  });

  final AiMarketInsight insight;
  final String Function(double) formatPrice;

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    final lo = insight.low52w > 0 ? insight.low52w : insight.price * 0.85;
    final hi = insight.high52w > lo ? insight.high52w : insight.price * 1.15;
    final pos = ((insight.price - lo) / math.max(1e-6, hi - lo)).clamp(0.0, 1.0);
    final posPct = (pos * 100).round();

    final (String zoneNote, Color zoneCol) = pos <= 0.35
        ? ('โซนล่างของรอบปี · ราคายังไม่แพง', KairoColors.buyEmerald)
        : pos <= 0.70
            ? ('กลางกรอบ 52 สัปดาห์ · ราคาสมดุล', KairoColors.holdAmber)
            : ('ใกล้จุดสูงสุดรอบปี · ระวังไล่ราคา', KairoColors.sellCoral);

    final metricCards = <Widget>[];
    if (insight.peRatio != null && insight.peRatio! > 0) {
      final pe = insight.peRatio!;
      final score = (1.0 - ((pe - 10) / 45)).clamp(0.15, 0.95);
      final col = pe <= 18
          ? KairoColors.buyEmerald
          : pe <= 32
              ? KairoColors.holdAmber
              : KairoColors.sellCoral;
      final hint = pe <= 18
          ? 'ราคาถูกคุ้มค่า'
          : pe <= 32
              ? 'สมเหตุสมผล'
              : 'หุ้นเติบโต (P/E สูง)';
      metricCards.add(
        _VisualMetricBarTile(
          icon: Icons.speed_rounded,
          title: 'ความถูกแพง (P/E)',
          value: '${pe.toStringAsFixed(1)}x',
          hint: hint,
          fill: score,
          color: col,
        ),
      );
    }
    if (insight.divYield != null && insight.divYield! > 0) {
      final div = insight.divYield!;
      final fill = (div / 7.0).clamp(0.15, 1.0);
      metricCards.add(
        _VisualMetricBarTile(
          icon: Icons.payments_outlined,
          title: 'เงินปันผล (Yield)',
          value: '${div.toStringAsFixed(2)}%/ปี',
          hint: div >= 4.0 ? 'ปันผลเด่นมาก' : 'มีปันผลสม่ำเสมอ',
          fill: fill,
          color: KairoColors.buyEmerald,
        ),
      );
    }
    if (insight.roe != null) {
      final roe = insight.roe!;
      final fill = (roe / 35.0).clamp(0.12, 1.0);
      final col = roe >= 15
          ? KairoColors.buyEmerald
          : roe >= 8
              ? KairoColors.holdAmber
              : KairoColors.sellCoral;
      metricCards.add(
        _VisualMetricBarTile(
          icon: Icons.workspace_premium_outlined,
          title: 'ทำกำไรต่อทุน (ROE)',
          value: '${roe.toStringAsFixed(1)}%',
          hint: roe >= 15 ? 'บริหารทุนเก่งมาก' : 'ระดับมาตรฐาน',
          fill: fill,
          color: col,
        ),
      );
    }
    if (insight.marketCap != null && insight.marketCap! > 0) {
      final mc = insight.marketCap!;
      final fill = mc >= 200e9
          ? 0.95
          : mc >= 20e9
              ? 0.72
              : 0.48;
      metricCards.add(
        _VisualMetricBarTile(
          icon: Icons.account_balance_outlined,
          title: 'ขนาดมูลค่าตลาด',
          value: KairoFormatters.formatMarketCapThai(mc, insight.currency),
          hint: mc >= 200e9
              ? 'บริษัทระดับยักษ์ใหญ่'
              : mc >= 20e9
                  ? 'บริษัทขนาดใหญ่'
                  : 'ขนาดกลาง–เติบโต',
          fill: fill,
          color: const Color(0xFF2563EB),
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.surfaceSoft,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.analytics_outlined,
                size: 18,
                color: palette.mintAccent,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'ข้อมูลพื้นฐาน & กรอบราคา 52 สัปดาห์',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: palette.inkPrimary,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                decoration: BoxDecoration(
                  color: zoneCol.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'ตำแหน่ง $posPct%',
                  style: TextStyle(
                    fontFamily: 'JetBrains Mono',
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: zoneCol,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Visual 52-Week Price Range Bar with Animated Live Marker
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: palette.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      zoneNote,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: zoneCol,
                      ),
                    ),
                    Text(
                      'ปัจจุบัน ${formatPrice(insight.price)}',
                      style: TextStyle(
                        fontFamily: 'JetBrains Mono',
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: palette.inkPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints box) {
                    final w = box.maxWidth;
                    return SizedBox(
                      height: 22,
                      child: Stack(
                        alignment: Alignment.centerLeft,
                        children: <Widget>[
                          Container(
                            height: 8,
                            width: w,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              gradient: const LinearGradient(
                                colors: <Color>[
                                  KairoColors.buyEmerald,
                                  KairoColors.holdAmber,
                                  KairoColors.sellCoral,
                                ],
                              ),
                            ),
                          ),
                          TweenAnimationBuilder<double>(
                            tween: Tween<double>(begin: 0, end: pos),
                            duration: const Duration(milliseconds: 520),
                            curve: Curves.easeOutCubic,
                            builder: (_, double v, __) {
                              return Positioned(
                                left: (w * v - 9).clamp(0, w - 18),
                                child: Container(
                                  width: 18,
                                  height: 18,
                                  decoration: BoxDecoration(
                                    color: palette.surface,
                                    shape: BoxShape.circle,
                                    border:
                                        Border.all(color: zoneCol, width: 3),
                                    boxShadow: <BoxShadow>[
                                      BoxShadow(
                                        color: zoneCol.withValues(alpha: 0.35),
                                        blurRadius: 8,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Text(
                      'ต่ำสุด 52W: ${formatPrice(lo)}',
                      style: const TextStyle(
                        fontFamily: 'JetBrains Mono',
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: KairoColors.buyEmerald,
                      ),
                    ),
                    Text(
                      'สูงสุด 52W: ${formatPrice(hi)}',
                      style: const TextStyle(
                        fontFamily: 'JetBrains Mono',
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: KairoColors.sellCoral,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          if (metricCards.isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            KairoSymmetricGrid(
              desktopColumns: metricCards.length >= 4 ? 4 : metricCards.length,
              tabletColumns: 2,
              mobileColumns: 1,
              desktopBreakpoint: 780,
              tabletBreakpoint: 460,
              horizontalGap: 12,
              verticalGap: 10,
              children: metricCards,
            ),
          ],
        ],
      ),
    );
  }
}

class _VisualMetricBarTile extends StatelessWidget {
  const _VisualMetricBarTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.hint,
    required this.fill,
    required this.color,
  });

  final IconData icon;
  final String title;
  final String value;
  final String hint;
  final double fill;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: palette.inkMuted,
                  ),
                ),
              ),
              Text(
                value,
                style: TextStyle(
                  fontFamily: 'JetBrains Mono',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: palette.inkPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: SizedBox(
              height: 5,
              child: Stack(
                children: <Widget>[
                  Container(color: palette.border),
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0, end: fill),
                    duration: const Duration(milliseconds: 480),
                    curve: Curves.easeOutCubic,
                    builder: (_, double v, __) {
                      return FractionallySizedBox(
                        widthFactor: v,
                        child: Container(color: color),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            hint,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

/// Live Asset News Card with 1-click Real Thai Translation ("แปลเป็นภาษาไทย")
/// powered by `/api/translate-th`, usable on EVERY asset (Stocks, ETFs, Gold, Crypto, Forex).
class TranslatableAssetNewsCard extends StatefulWidget {
  const TranslatableAssetNewsCard({
    super.key,
    required this.symbol,
    required this.news,
  });

  final String symbol;
  final List<AssetNewsItem> news;

  @override
  State<TranslatableAssetNewsCard> createState() =>
      _TranslatableAssetNewsCardState();
}

class _TranslatableAssetNewsCardState extends State<TranslatableAssetNewsCard> {
  bool _showThai = false;
  bool _translating = false;
  final Map<String, String> _translatedMap = <String, String>{};

  Future<void> _toggleTranslate() async {
    if (_showThai) {
      setState(() => _showThai = false);
      return;
    }

    final missing = widget.news
        .where((AssetNewsItem n) => !_translatedMap.containsKey(n.title))
        .toList(growable: false);

    if (missing.isEmpty) {
      setState(() => _showThai = true);
      return;
    }

    setState(() => _translating = true);
    try {
      await Future.wait(missing.map((AssetNewsItem item) async {
        final uri = Uri.parse(
          '/api/translate-th?q=${Uri.encodeQueryComponent(item.title)}',
        );
        final res = await http.get(uri).timeout(const Duration(seconds: 5));
        if (res.statusCode == 200) {
          final json = jsonDecode(res.body) as Map<String, dynamic>;
          final th = (json['translated'] as String?)?.trim();
          if (th != null && th.isNotEmpty) {
            _translatedMap[item.title] = th;
          }
        }
      }));
    } catch (_) {
      // Keep original text if offline
    } finally {
      if (mounted) {
        setState(() {
          _translating = false;
          _showThai = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    if (widget.news.isEmpty) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: 10,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    Icons.newspaper_rounded,
                    size: 18,
                    color: palette.mintAccent,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'ข่าวสารล่าสุดของ ${widget.symbol}',
                    style: textTheme.titleMedium,
                  ),
                ],
              ),
              FilledButton.tonalIcon(
                onPressed: _translating ? null : _toggleTranslate,
                style: FilledButton.styleFrom(
                  backgroundColor: _showThai
                      ? KairoColors.dimeMint
                      : palette.mintSoft,
                  foregroundColor:
                      _showThai ? Colors.white : palette.mintAccent,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  visualDensity: VisualDensity.compact,
                ),
                icon: _translating
                    ? const SizedBox(
                        width: 13,
                        height: 13,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.translate_rounded, size: 15),
                label: Text(
                  _translating
                      ? 'กำลังแปลเป็นไทย…'
                      : (_showThai ? 'แสดงต้นฉบับ (EN)' : 'แปลข่าวเป็นภาษาไทย'),
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...widget.news.map((AssetNewsItem n) {
            final displayTitle =
                _showThai ? (_translatedMap[n.title] ?? n.title) : n.title;
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: palette.surfaceSoft,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: palette.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    displayTitle,
                    style: textTheme.bodyLarge?.copyWith(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      height: 1.45,
                      color: palette.inkPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: <Widget>[
                      Text(
                        n.publisher,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: palette.inkSubtle,
                        ),
                      ),
                      if (_showThai && _translatedMap.containsKey(n.title)) ...<Widget>[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: palette.mintSoft,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'แปลไทยแล้ว',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: palette.mintAccent,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
