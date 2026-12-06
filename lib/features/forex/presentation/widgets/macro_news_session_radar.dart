import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/kairo_colors.dart';

/// 5. High-Impact Macro News Countdown & Live Global Session Volatility Radar.
/// Warns Forex & Gold traders ahead of CPI / NFP / FOMC volatility windows
/// and highlights active London–New York liquidity overlap in Thailand time (ICT).
class MacroNewsSessionRadar extends StatefulWidget {
  const MacroNewsSessionRadar({super.key});

  @override
  State<MacroNewsSessionRadar> createState() => _MacroNewsSessionRadarState();
}

class _MacroNewsSessionRadarState extends State<MacroNewsSessionRadar> {
  late Timer _clockTimer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _clockTimer.cancel();
    super.dispose();
  }

  (String title, String impact, Duration remaining, String advice)
      _nextMacroEvent(DateTime now) {
    final utc = now.toUtc();
    // Next major US 12:30 UTC (19:30 Thai) macro release window
    var target = DateTime.utc(utc.year, utc.month, utc.day, 12, 30);
    if (!target.isAfter(utc)) {
      target = target.add(const Duration(days: 1));
    }
    final diff = target.difference(utc);
    final dow = target.weekday;
    if (dow == DateTime.friday) {
      return (
        'US Non-Farm Payrolls (NFP)',
        'ข่าวแรงระดับสูง · USD / XAU',
        diff,
        'ระวังสเปรดถ่างและกราฟสะบัดแรงช่วง 19:30 น. ควรลด Lot หรือรอแท่ง 15m ปิดก่อน',
      );
    }
    if (dow == DateTime.wednesday) {
      return (
        'FOMC / US Core CPI Window',
        'ข่าวแรงระดับสูง · ดอกเบี้ย & เงินเฟ้อ',
        diff,
        'ช่วงข่าวเงินเฟ้อ/ดอกเบี้ยสหรัฐฯ ทองคำและ EUR/USD มักเหวี่ยง 80–200 pips',
      );
    }
    return (
      'US Macro & NY Open Liquidity (19:30 น.)',
      'ช่วงเปิดตลาดนิวยอร์ก · ผันผวนสูง',
      diff,
      'ช่วงตลาดลอนดอนซ้อนนิวยอร์ก (19:00–23:00 น.) กราฟวิ่งชัดสุด เหมาะตามเทรนด์หลัก',
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    final event = _nextMacroEvent(_now);
    final h = event.$3.inHours.toString().padLeft(2, '0');
    final m = (event.$3.inMinutes % 60).toString().padLeft(2, '0');
    final s = (event.$3.inSeconds % 60).toString().padLeft(2, '0');

    final utcHour = _now.toUtc().hour;
    final sessions = <(String name, String thaiHours, bool open, double vol)>[
      ('Sydney', '04:00–13:00', utcHour >= 21 || utcHour < 6, 0.38),
      ('Tokyo', '06:00–15:00', utcHour >= 0 && utcHour < 9, 0.56),
      ('London', '14:00–23:00', utcHour >= 7 && utcHour < 16, 0.88),
      ('New York', '19:00–04:00', utcHour >= 12 && utcHour < 21, 0.94),
    ];
    final isOverlap = utcHour >= 12 && utcHour < 16;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(18),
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
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: KairoColors.holdAmber.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.notifications_active_rounded,
                      size: 18,
                      color: KairoColors.holdAmber,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        event.$1,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: palette.inkPrimary,
                        ),
                      ),
                      Text(
                        event.$2,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: KairoColors.holdAmber,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: KairoColors.holdAmber.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: KairoColors.holdAmber.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  'นับถอยหลัง $h:$m:$s',
                  style: const TextStyle(
                    fontFamily: 'JetBrains Mono',
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: KairoColors.holdAmber,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            event.$4,
            style: TextStyle(fontSize: 12, color: palette.inkMuted),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints box) {
              final cols = box.maxWidth >= 600 ? 4 : 2;
              const gap = 8.0;
              final w = (box.maxWidth - gap * (cols - 1)) / cols;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: sessions.map((ses) {
                  final col = ses.$3
                      ? KairoColors.buyEmerald
                      : palette.inkSubtle;
                  return SizedBox(
                    width: w,
                    child: Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: ses.$3
                            ? KairoColors.buyEmerald.withValues(alpha: 0.08)
                            : palette.surfaceSoft,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: ses.$3
                              ? KairoColors.buyEmerald.withValues(alpha: 0.35)
                              : palette.border,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Container(
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  color: col,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                ses.$1,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: palette.inkPrimary,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                ses.$3 ? 'เปิด' : 'ปิด',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: col,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${ses.$2} น.',
                            style: TextStyle(
                              fontFamily: 'JetBrains Mono',
                              fontSize: 10,
                              color: palette.inkSubtle,
                            ),
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: SizedBox(
                              height: 4,
                              child: Stack(
                                children: <Widget>[
                                  Container(color: palette.border),
                                  FractionallySizedBox(
                                    widthFactor: ses.$3 ? ses.$4 : 0.15,
                                    child: Container(color: col),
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
          if (isOverlap) ...<Widget>[
            const SizedBox(height: 8),
            const Text(
              '🔥 ขณะนี้เป็นช่วง London–New York Overlap สภาพคล่องสูงสุดของวัน',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: KairoColors.buyEmerald,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
