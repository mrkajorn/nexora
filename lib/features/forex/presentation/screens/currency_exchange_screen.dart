import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/kairo_colors.dart';
import '../../../../core/utils/kairo_formatters.dart';
import '../../../ai_advisor/domain/entities/ai_engine_type.dart';
import '../../../ai_advisor/domain/entities/ai_market_insight.dart';
import '../../../ai_advisor/presentation/providers/ai_insight_providers.dart';
import '../../../ai_advisor/presentation/widgets/asset_logo_avatar.dart';
import 'forex_signal_modal.dart';

/// Dedicated Standalone Currency Exchange & Timing Workspace ("อัตราแลกเปลี่ยน").
///
/// Helps travelers and investors calculate exact exchange amounts via direct
/// number input (no sliders) and instantly see whether today's rate is a great
/// deal or expensive across all popular Thai-Baht currency pairs.
class CurrencyExchangeScreen extends ConsumerStatefulWidget {
  const CurrencyExchangeScreen({super.key});

  @override
  ConsumerState<CurrencyExchangeScreen> createState() =>
      _CurrencyExchangeScreenState();
}

class _CurrencyExchangeScreenState
    extends ConsumerState<CurrencyExchangeScreen> {
  final TextEditingController _amountCtrl = TextEditingController(text: '30000');
  double _inputAmount = 30000;
  bool _thbToForeign = true;
  String? _selectedAssetId;

  static const Map<String, (String flag, String code, String thaiName, double unit)>
      _currencyMeta = <String, (String, String, String, double)>{
    'USD/THB': ('🇺🇸', 'USD', 'ดอลลาร์สหรัฐ', 1),
    'JPY/THB': ('🇯🇵', 'JPY', 'เยนญี่ปุ่น (ต่อ 100 เยน)', 100),
    'EUR/THB': ('🇪🇺', 'EUR', 'ยูโรยุโรป', 1),
    'GBP/THB': ('🇬🇧', 'GBP', 'ปอนด์อังกฤษ', 1),
    'SGD/THB': ('🇸🇬', 'SGD', 'ดอลลาร์สิงคโปร์', 1),
    'HKD/THB': ('🇭🇰', 'HKD', 'ดอลลาร์ฮ่องกง', 1),
    'CNY/THB': ('🇨🇳', 'CNY', 'หยวนจีน', 1),
    'KRW/THB': ('🇰🇷', 'KRW', 'วอนเกาหลี (ต่อ 100 วอน)', 100),
    'AUD/THB': ('🇦🇺', 'AUD', 'ดอลลาร์ออสเตรเลีย', 1),
    'CHF/THB': ('🇨🇭', 'CHF', 'ฟรังก์สวิส', 1),
    'TWD/THB': ('🇹🇼', 'TWD', 'ดอลลาร์ไต้หวัน', 1),
    'CAD/THB': ('🇨🇦', 'CAD', 'ดอลลาร์แคนาดา', 1),
    'NZD/THB': ('🇳🇿', 'NZD', 'ดอลลาร์นิวซีแลนด์', 1),
    'MYR/THB': ('🇲🇾', 'MYR', 'ริงกิตมาเลเซีย', 1),
  };

  @override
  void dispose() {
    _amountCtrl.dispose();
    super.dispose();
  }

  void _setAmount(double val) {
    setState(() {
      _inputAmount = val;
      _amountCtrl.text = val.round().toString();
    });
  }

  (String verdict, String detail, Color color, double posRatio) _evaluateWorthiness(
    AiMarketInsight item,
  ) {
    final lo = item.low52w > 0 ? item.low52w : item.price * 0.92;
    final hi = item.high52w > lo ? item.high52w : item.price * 1.08;
    final pos = ((item.price - lo) / math.max(1e-6, hi - lo)).clamp(0.0, 1.0);

    // Lower THB per foreign unit = cheaper to buy foreign currency = WORTH IT!
    if (pos <= 0.36) {
      return (
        '🟢 เรทถูกกว่าค่าเฉลี่ย · คุ้มน่าแลกวันนี้!',
        'เรทปัจจุบันอยู่โซนล่างของรอบปี (${(pos * 100).round()}%) ได้เปรียบมาก เหมาะทยอยแลกเก็บ 50–70% ของงบที่ต้องใช้',
        KairoColors.buyEmerald,
        pos,
      );
    }
    if (pos <= 0.66) {
      return (
        '🟡 เรทกลางกรอบ · แบ่งแลกบางส่วนได้',
        'เรทอยู่ระดับกลางๆ (${(pos * 100).round()}%) แนะนำแบ่งแลกวันนี้ 30–40% แล้วรอจังหวะบาทแข็งค่อยแลกเพิ่ม',
        KairoColors.holdAmber,
        pos,
      );
    }
    return (
      '🔴 เรทค่อนข้างแพง · รอดูจังหวะก่อน',
      'เรทอยู่โซนบนของรอบปี (${(pos * 100).round()}%) ถ้ายังไม่รีบเดินทาง แนะนำรอให้บาทแข็งค่าลงใกล้แนวรับก่อนค่อยแลก',
      KairoColors.sellCoral,
      pos,
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    final allAsync = ref.watch(allAiInsightsProvider);
    final all = allAsync.valueOrNull ?? const <AiMarketInsight>[];

    // All popular THB exchange rate pairs
    final thbPairs = all
        .where(
          (AiMarketInsight i) =>
              i.category == KairoAssetCategory.forex &&
              (i.symbol.toUpperCase().contains('THB') ||
                  i.assetId.toUpperCase().contains('THB')),
        )
        .toList(growable: false);

    final selected = thbPairs.isEmpty
        ? null
        : thbPairs.firstWhere(
            (AiMarketInsight i) => i.assetId == _selectedAssetId,
            orElse: () => thbPairs.first,
          );

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: KairoResponsive.maxContentWidth(context),
        ),
        child: SingleChildScrollView(
          padding: KairoResponsive.pagePadding(context, top: 26, bottom: 92),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'CURRENCY EXCHANGE & TIMING AI · เช็กเรทเงินสด & ความคุ้มค่า',
                style: textTheme.labelMedium?.copyWith(
                  color: palette.mintAccent,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.7,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'อัตราแลกเปลี่ยน & เช็กว่าแลกวันไหนคุ้ม',
                style: textTheme.displaySmall,
              ),
              const SizedBox(height: 6),
              Text(
                'รวมทุกสกุลเงินยอดฮิตเทียบเงินบาท กรอกจำนวนเงินเพื่อคำนวณทันที พร้อมวิเคราะห์ว่าเรทวันนี้ถูกหรือแพงกว่ากรอบรอบปี',
                style: textTheme.bodyLarge?.copyWith(color: palette.inkMuted),
              ),
              const SizedBox(height: 20),

              if (selected == null)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: KairoColors.dimeMint,
                    ),
                  ),
                )
              else ...<Widget>[
                // 1. Direct-Input Currency Calculator + AI "Worth It Today?" Panel
                Builder(
                  builder: (BuildContext context) {
                    final sym = selected.symbol.toUpperCase();
                    final meta = _currencyMeta[sym] ??
                        ('💱', sym.replaceAll('/THB', ''), selected.name, 1.0);
                    final thbPerUnit = math.max(1e-6, selected.price);
                    final unit = meta.$4;
                    final converted = _thbToForeign
                        ? (_inputAmount / thbPerUnit) * unit
                        : (_inputAmount / unit) * thbPerUnit;

                    final eval = _evaluateWorthiness(selected);
                    final lo52 = selected.low52w > 0
                        ? selected.low52w
                        : selected.price * 0.92;
                    final hi52 = selected.high52w > lo52
                        ? selected.high52w
                        : selected.price * 1.08;

                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: palette.surface,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: palette.border),
                      ),
                      child: LayoutBuilder(
                        builder: (BuildContext context, BoxConstraints box) {
                          final wide = box.maxWidth >= 780;

                          final calcColumn = Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  AssetLogoAvatar(insight: selected, size: 36),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(
                                          '${meta.$1} ${meta.$2} · ${meta.$3}',
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                            color: palette.inkPrimary,
                                          ),
                                        ),
                                        Text(
                                          'เรทสดวันนี้: ${unit > 1 ? '${unit.round()} ${meta.$2}' : '1 ${meta.$2}'} = ฿${KairoFormatters.commaDouble(selected.price, decimals: 2)}',
                                          style: TextStyle(
                                            fontFamily: 'JetBrains Mono',
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                            color: palette.mintAccent,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: () => setState(
                                      () => _thbToForeign = !_thbToForeign,
                                    ),
                                    icon: const Icon(
                                      Icons.swap_horiz_rounded,
                                      size: 16,
                                    ),
                                    label: Text(
                                      _thbToForeign
                                          ? 'บาท → ${meta.$2}'
                                          : '${meta.$2} → บาท',
                                      style: const TextStyle(fontSize: 11.5),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                _thbToForeign
                                    ? 'กรอกจำนวนเงินบาท (฿ THB)'
                                    : 'กรอกจำนวนเงิน ${meta.$2}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: palette.inkMuted,
                                ),
                              ),
                              const SizedBox(height: 6),
                              TextField(
                                controller: _amountCtrl,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                onChanged: (String txt) {
                                  final v = double.tryParse(
                                    txt.replaceAll(',', ''),
                                  );
                                  if (v != null && v >= 0) {
                                    setState(() => _inputAmount = v);
                                  }
                                },
                                style: const TextStyle(
                                  fontFamily: 'JetBrains Mono',
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                                decoration: InputDecoration(
                                  prefixText:
                                      _thbToForeign ? '฿ ' : '${meta.$2} ',
                                  filled: true,
                                  fillColor: palette.surfaceSoft,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide:
                                        BorderSide(color: palette.border),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: const <double>[
                                  10000,
                                  30000,
                                  50000,
                                  100000,
                                ].map((double preset) {
                                  final active =
                                      (_inputAmount - preset).abs() < 1;
                                  return InkWell(
                                    onTap: () => _setAmount(preset),
                                    borderRadius: BorderRadius.circular(999),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: active
                                            ? KairoColors.dimeMint
                                            : palette.surfaceSoft,
                                        borderRadius:
                                            BorderRadius.circular(999),
                                        border: Border.all(
                                          color: active
                                              ? KairoColors.dimeMint
                                              : palette.border,
                                        ),
                                      ),
                                      child: Text(
                                        KairoFormatters.commaInt(
                                          preset.round(),
                                        ),
                                        style: TextStyle(
                                          fontFamily: 'JetBrains Mono',
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: active
                                              ? Colors.white
                                              : palette.inkMuted,
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(growable: false),
                              ),
                              const SizedBox(height: 16),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: palette.mintSoft.withValues(
                                    alpha: palette.isDark ? 0.5 : 0.75,
                                  ),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: palette.mintAccent
                                        .withValues(alpha: 0.32),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      'จำนวนเงินที่จะได้รับโดยประมาณ',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: palette.inkMuted,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      _thbToForeign
                                          ? '${KairoFormatters.commaDouble(converted, decimals: unit > 1 ? 0 : 2)} ${meta.$2}'
                                          : '฿${KairoFormatters.commaDouble(converted, decimals: 2)}',
                                      style: TextStyle(
                                        fontFamily: 'Newsreader',
                                        fontSize: 32,
                                        fontWeight: FontWeight.w600,
                                        color: palette.inkPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          );

                          final timingColumn = Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: palette.surfaceSoft,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: eval.$3.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  'AI ประเมินความคุ้มค่า · แลกวันนี้ดีไหม?',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: palette.inkSubtle,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  eval.$1,
                                  style: TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w800,
                                    color: eval.$3,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  eval.$2,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    height: 1.5,
                                    color: palette.inkPrimary,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  'ตำแหน่งเรทวันนี้เทียบกรอบ 52 สัปดาห์ (ซ้าย = ถูกคุ้ม · ขวา = แพง)',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    color: palette.inkSubtle,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(999),
                                  child: SizedBox(
                                    height: 8,
                                    child: Stack(
                                      children: <Widget>[
                                        Container(
                                          decoration: const BoxDecoration(
                                            gradient: LinearGradient(
                                              colors: <Color>[
                                                KairoColors.buyEmerald,
                                                KairoColors.holdAmber,
                                                KairoColors.sellCoral,
                                              ],
                                            ),
                                          ),
                                        ),
                                        Align(
                                          alignment: Alignment(
                                            (eval.$4 * 2 - 1).clamp(-0.95, 0.95),
                                            0,
                                          ),
                                          child: Container(
                                            width: 12,
                                            height: 12,
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: Colors.black87,
                                                width: 2,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: <Widget>[
                                    Text(
                                      'ถูกสุด ฿${lo52.toStringAsFixed(2)}',
                                      style: const TextStyle(
                                        fontFamily: 'JetBrains Mono',
                                        fontSize: 10.5,
                                        color: KairoColors.buyEmerald,
                                      ),
                                    ),
                                    Text(
                                      'แพงสุด ฿${hi52.toStringAsFixed(2)}',
                                      style: const TextStyle(
                                        fontFamily: 'JetBrains Mono',
                                        fontSize: 10.5,
                                        color: KairoColors.sellCoral,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                SizedBox(
                                  width: double.infinity,
                                  child: FilledButton.icon(
                                    onPressed: () =>
                                        ForexSignalModal.open(context, selected),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: KairoColors.dimeMint,
                                      foregroundColor: Colors.white,
                                    ),
                                    icon: const Icon(
                                      Icons.candlestick_chart_rounded,
                                      size: 17,
                                    ),
                                    label: Text(
                                      'เปิดกราฟ TradingView & แผน AI ของ ${selected.symbol}',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );

                          if (wide) {
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Expanded(flex: 6, child: calcColumn),
                                const SizedBox(width: 20),
                                Expanded(flex: 5, child: timingColumn),
                              ],
                            );
                          }
                          return Column(
                            children: <Widget>[
                              calcColumn,
                              const SizedBox(height: 16),
                              timingColumn,
                            ],
                          );
                        },
                      ),
                    );
                  },
                ),

                const SizedBox(height: 22),
                Text(
                  'เรทแลกเปลี่ยนยอดฮิตทั้งหมด (${thbPairs.length} สกุลเงิน · กดเลือกเพื่อคำนวณ)',
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: 12),

                LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints box) {
                    const gap = 12.0;
                    final cardW = KairoResponsive.cardWidth(
                      box.maxWidth,
                      gap: gap,
                      maxColumns: 3,
                    );
                    return Wrap(
                      spacing: gap,
                      runSpacing: gap,
                      children: thbPairs.map((AiMarketInsight item) {
                        final isSel = item.assetId == selected.assetId;
                        final eval = _evaluateWorthiness(item);
                        final sym = item.symbol.toUpperCase();
                        final meta = _currencyMeta[sym] ??
                            ('💱', sym.replaceAll('/THB', ''), item.name, 1.0);
                        return SizedBox(
                          width: cardW,
                          child: InkWell(
                            onTap: () =>
                                setState(() => _selectedAssetId = item.assetId),
                            borderRadius: BorderRadius.circular(18),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: isSel
                                    ? palette.mintSoft.withValues(
                                        alpha: palette.isDark ? 0.55 : 0.7,
                                      )
                                    : palette.surface,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: isSel
                                      ? KairoColors.dimeMint
                                      : palette.border,
                                  width: isSel ? 1.6 : 1.0,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Row(
                                    children: <Widget>[
                                      AssetLogoAvatar(insight: item, size: 32),
                                      const SizedBox(width: 9),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: <Widget>[
                                            Text(
                                              '${meta.$1} ${item.symbol}',
                                              style: TextStyle(
                                                fontFamily: 'JetBrains Mono',
                                                fontSize: 13,
                                                fontWeight: FontWeight.w800,
                                                color: palette.inkPrimary,
                                              ),
                                            ),
                                            Text(
                                              meta.$3,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: palette.inkSubtle,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: <Widget>[
                                          Text(
                                            '฿${KairoFormatters.commaDouble(item.price, decimals: 2)}',
                                            style: TextStyle(
                                              fontFamily: 'JetBrains Mono',
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w800,
                                              color: palette.inkPrimary,
                                            ),
                                          ),
                                          Text(
                                            KairoFormatters.formatSignedPct(
                                              item.changePct,
                                            ),
                                            style: TextStyle(
                                              fontFamily: 'JetBrains Mono',
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w700,
                                              color: item.changePct <= 0
                                                  ? KairoColors.buyEmerald
                                                  : KairoColors.sellCoral,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: <Widget>[
                                      Expanded(
                                        child: Text(
                                          eval.$1.split(' · ').first,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color: eval.$3,
                                          ),
                                        ),
                                      ),
                                      InkWell(
                                        onTap: () => ForexSignalModal.open(
                                          context,
                                          item,
                                        ),
                                        child: Text(
                                          'กราฟ →',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color: palette.mintAccent,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }).toList(growable: false),
                    );
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
