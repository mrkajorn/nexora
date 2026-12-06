/// Raw market candle fetched via standard REST APIs.
///
/// IMPORTANT UX RULE: Raw OHLCV numbers are NEVER rendered directly on Kairo's
/// default screens. They exist solely as input to the background isolate so the
/// on-device AI can translate market math into plain human language.
class OhlcvCandle {
  const OhlcvCandle({
    required this.timestampMs,
    required this.open,
    required this.high,
    required this.low,
    required this.close,
    required this.volume,
  });

  final int timestampMs;
  final double open;
  final double high;
  final double low;
  final double close;
  final double volume;

  /// Serializes to primitive map for zero-copy-friendly Isolate message passing.
  Map<String, double> toIsolateMap() => <String, double>{
        't': timestampMs.toDouble(),
        'o': open,
        'h': high,
        'l': low,
        'c': close,
        'v': volume,
      };

  factory OhlcvCandle.fromIsolateMap(Map<String, dynamic> map) {
    return OhlcvCandle(
      timestampMs: (map['t'] as num).toInt(),
      open: (map['o'] as num).toDouble(),
      high: (map['h'] as num).toDouble(),
      low: (map['l'] as num).toDouble(),
      close: (map['c'] as num).toDouble(),
      volume: (map['v'] as num).toDouble(),
    );
  }
}
