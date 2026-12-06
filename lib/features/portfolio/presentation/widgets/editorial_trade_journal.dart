import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/kairo_colors.dart';

enum TradeOutcome { open, winTp, lossSl }

class TradeJournalEntry {
  const TradeJournalEntry({
    required this.id,
    required this.symbol,
    required this.direction,
    required this.entryPrice,
    required this.stopLoss,
    required this.takeProfit,
    required this.mood,
    required this.noteThai,
    required this.createdAt,
    this.outcome = TradeOutcome.open,
  });

  final String id;
  final String symbol;
  final String direction; // LONG | SHORT
  final double entryPrice;
  final double stopLoss;
  final double takeProfit;
  final String mood;
  final String noteThai;
  final DateTime createdAt;
  final TradeOutcome outcome;

  TradeJournalEntry copyWith({TradeOutcome? outcome}) => TradeJournalEntry(
        id: id,
        symbol: symbol,
        direction: direction,
        entryPrice: entryPrice,
        stopLoss: stopLoss,
        takeProfit: takeProfit,
        mood: mood,
        noteThai: noteThai,
        createdAt: createdAt,
        outcome: outcome ?? this.outcome,
      );
}

class TradeJournalNotifier extends StateNotifier<List<TradeJournalEntry>> {
  TradeJournalNotifier()
      : super(<TradeJournalEntry>[
          TradeJournalEntry(
            id: 'seed-1',
            symbol: 'EUR/USD',
            direction: 'SHORT',
            entryPrice: 1.0835,
            stopLoss: 1.0910,
            takeProfit: 1.0680,
            mood: 'ตามแผน AI',
            noteThai: 'ราคาติดแนวต้าน R1 + เทรนด์ H4 ขาลง วาง SL เหนือ Swing High',
            createdAt: DateTime.now().subtract(const Duration(hours: 6)),
            outcome: TradeOutcome.winTp,
          ),
          TradeJournalEntry(
            id: 'seed-2',
            symbol: 'NVDA',
            direction: 'LONG',
            entryPrice: 131.50,
            stopLoss: 118.00,
            takeProfit: 168.00,
            mood: 'ตามแผน AI',
            noteThai: 'ทยอยสะสมในกรอบ Entry + RSI ยังไม่แพง ถือระยะกลาง',
            createdAt: DateTime.now().subtract(const Duration(days: 1)),
            outcome: TradeOutcome.open,
          ),
        ]);

  void addEntry(TradeJournalEntry entry) {
    state = <TradeJournalEntry>[entry, ...state];
  }

  void setOutcome(String id, TradeOutcome outcome) {
    state = state
        .map((TradeJournalEntry e) =>
            e.id == id ? e.copyWith(outcome: outcome) : e)
        .toList(growable: false);
  }

  void removeEntry(String id) {
    state = state
        .where((TradeJournalEntry e) => e.id != id)
        .toList(growable: false);
  }
}

final tradeJournalProvider =
    StateNotifierProvider<TradeJournalNotifier, List<TradeJournalEntry>>(
  (Ref ref) => TradeJournalNotifier(),
);

/// Opens a quick 3-second Trade Journal Logger pre-filled from any asset chart.
Future<void> openQuickTradeJournalDialog(
  BuildContext context,
  WidgetRef ref, {
  required String symbol,
  required String direction,
  required double entryPrice,
  required double stopLoss,
  required double takeProfit,
}) async {
  final noteCtrl = TextEditingController();
  var mood = 'ตามแผน AI';
  const moods = <String>[
    'ตามแผน AI',
    'มั่นใจสูง',
    'กลัวตกรถ (FOMO)',
    'ลังเล / ลองไม้เล็ก',
  ];

  await showDialog<void>(
    context: context,
    builder: (BuildContext ctx) {
      return StatefulBuilder(
        builder: (BuildContext ctx, StateSetter setLocal) {
          return AlertDialog(
            title: Text('บันทึกแผนเทรด $symbol ($direction)'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Entry ${entryPrice.toStringAsFixed(entryPrice >= 10 ? 2 : 4)} · '
                    'SL ${stopLoss.toStringAsFixed(stopLoss >= 10 ? 2 : 4)} · '
                    'TP ${takeProfit.toStringAsFixed(takeProfit >= 10 ? 2 : 4)}',
                    style: const TextStyle(
                      fontFamily: 'JetBrains Mono',
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'สภาพจิตใจตอนเข้า:',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: moods.map((String m) {
                      final active = mood == m;
                      return ChoiceChip(
                        label: Text(m, style: const TextStyle(fontSize: 11.5)),
                        selected: active,
                        onSelected: (_) => setLocal(() => mood = m),
                      );
                    }).toList(growable: false),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: noteCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      hintText:
                          'เหตุผลที่เข้าเทรด (เช่น ย่อแตะ EMA20 + แนวรับ S1)...',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('ยกเลิก'),
              ),
              FilledButton(
                onPressed: () {
                  ref.read(tradeJournalProvider.notifier).addEntry(
                        TradeJournalEntry(
                          id: DateTime.now().millisecondsSinceEpoch.toString(),
                          symbol: symbol,
                          direction: direction,
                          entryPrice: entryPrice,
                          stopLoss: stopLoss,
                          takeProfit: takeProfit,
                          mood: mood,
                          noteThai: noteCtrl.text.trim().isEmpty
                              ? 'เข้าตามกรอบ Entry & SL/TP ที่ AI วางแผนไว้'
                              : noteCtrl.text.trim(),
                          createdAt: DateTime.now(),
                        ),
                      );
                  Navigator.of(ctx).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'บันทึกแผน $symbol ลงสมุดเทรด (แท็บพอร์ต) เรียบร้อยแล้ว',
                      ),
                    ),
                  );
                },
                child: const Text('บันทึกแผน'),
              ),
            ],
          );
        },
      );
    },
  );
  noteCtrl.dispose();
}

/// 5. Full Editorial AI Trade Journal mounted on MyPlanScreen (พอร์ต).
class EditorialTradeJournalSection extends ConsumerWidget {
  const EditorialTradeJournalSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = KairoPalette.of(context);
    final entries = ref.watch(tradeJournalProvider);

    final closed = entries
        .where((TradeJournalEntry e) => e.outcome != TradeOutcome.open)
        .toList(growable: false);
    final wins = closed
        .where((TradeJournalEntry e) => e.outcome == TradeOutcome.winTp)
        .length;
    final winRate = closed.isEmpty ? 0 : ((wins / closed.length) * 100).round();
    final disciplined = entries
        .where((TradeJournalEntry e) => e.mood == 'ตามแผน AI')
        .length;
    final discPct =
        entries.isEmpty ? 0 : ((disciplined / entries.length) * 100).round();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(22),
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
                    Icons.menu_book_rounded,
                    size: 20,
                    color: KairoColors.dimeMint,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'สมุดบันทึกการเทรด (AI Trade Journal)',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: palette.inkPrimary,
                          ),
                        ),
                        Text(
                          'จดเหตุผลก่อนเข้า · ติดตามวินัย · ปรับปรุงจุดพลาดอย่างมืออาชีพ',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: palette.inkSubtle,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                children: <Widget>[
                  _JournalMetricPill(
                    label: 'Win-Rate',
                    value: closed.isEmpty ? 'รอปิดไม้' : '$winRate%',
                    color: KairoColors.buyEmerald,
                  ),
                  _JournalMetricPill(
                    label: 'ทำตามแผน AI',
                    value: '$discPct%',
                    color: const Color(0xFF2563EB),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (entries.isEmpty)
            Text(
              'ยังไม่มีบันทึก — กดปุ่ม "บันทึกลงสมุดเทรด" จากหน้ากราฟสินทรัพย์ใดก็ได้เพื่อเริ่มจดบันทึก',
              style: TextStyle(fontSize: 12.5, color: palette.inkMuted),
            )
          else
            Column(
              children: entries.map((TradeJournalEntry e) {
                final dirCol = e.direction == 'LONG'
                    ? KairoColors.buyEmerald
                    : KairoColors.sellCoral;
                final dec = e.entryPrice >= 10 ? 2 : 4;
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: palette.surfaceSoft,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: palette.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: <Widget>[
                              Text(
                                e.symbol,
                                style: TextStyle(
                                  fontFamily: 'JetBrains Mono',
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: palette.inkPrimary,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: dirCol.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  e.direction,
                                  style: TextStyle(
                                    fontFamily: 'JetBrains Mono',
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: dirCol,
                                  ),
                                ),
                              ),
                              Text(
                                '· ${e.mood}',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: palette.inkMuted,
                                ),
                              ),
                            ],
                          ),
                          Wrap(
                            spacing: 6,
                            children: <Widget>[
                              _OutcomeBtn(
                                label: 'กำลังถือ',
                                active: e.outcome == TradeOutcome.open,
                                color: KairoColors.holdAmber,
                                onTap: () => ref
                                    .read(tradeJournalProvider.notifier)
                                    .setOutcome(e.id, TradeOutcome.open),
                              ),
                              _OutcomeBtn(
                                label: 'ชนะ TP',
                                active: e.outcome == TradeOutcome.winTp,
                                color: KairoColors.buyEmerald,
                                onTap: () => ref
                                    .read(tradeJournalProvider.notifier)
                                    .setOutcome(e.id, TradeOutcome.winTp),
                              ),
                              _OutcomeBtn(
                                label: 'แพ้ SL',
                                active: e.outcome == TradeOutcome.lossSl,
                                color: KairoColors.sellCoral,
                                onTap: () => ref
                                    .read(tradeJournalProvider.notifier)
                                    .setOutcome(e.id, TradeOutcome.lossSl),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Entry ${e.entryPrice.toStringAsFixed(dec)} · SL ${e.stopLoss.toStringAsFixed(dec)} · TP ${e.takeProfit.toStringAsFixed(dec)}',
                        style: TextStyle(
                          fontFamily: 'JetBrains Mono',
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: palette.inkSubtle,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        e.noteThai,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: palette.inkPrimary,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(growable: false),
            ),
        ],
      ),
    );
  }
}

class _JournalMetricPill extends StatelessWidget {
  const _JournalMetricPill({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '$label: $value',
        style: TextStyle(
          fontFamily: 'JetBrains Mono',
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _OutcomeBtn extends StatelessWidget {
  const _OutcomeBtn({
    required this.label,
    required this.active,
    required this.color,
    required this.onTap,
  });

  final String label;
  final bool active;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
        decoration: BoxDecoration(
          color: active ? color : palette.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: active ? color : palette.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: active ? Colors.white : palette.inkMuted,
          ),
        ),
      ),
    );
  }
}
