/// Smart price, currency, and market-cap formatter in Thai & USD.
///
/// Eliminates all precision & currency-conversion bugs from v1.0.29:
/// - Micro-cap crypto (`PEPE`, `SHIB` < 0.001) preserves up to 8 decimals automatically.
/// - `displayInThb` converts every price (Spot, Entry, SL, TP1, TP2, 52W) consistently.
/// - `privacyMasked` hides portfolio amounts uniformly with zero leaks.
abstract final class KairoFormatters {
  static String formatPrice(
    double rawPrice, {
    required String nativeCurrency,
    required bool displayInThb,
    required double usdThbRate,
    String? quoteCurrency,
  }) {
    // Global non-THB Forex cross pairs like EUR/JPY, USD/JPY, USD/CNH keep their real quote unit
    if (quoteCurrency != null &&
        quoteCurrency.isNotEmpty &&
        quoteCurrency != 'THB' &&
        quoteCurrency != 'USD') {
      return '${_smartDecimal(rawPrice)} $quoteCurrency';
    }

    var value = rawPrice;
    var symbol = nativeCurrency == 'THB' ? '฿' : '\$';

    if (displayInThb && nativeCurrency == 'USD') {
      value = rawPrice * usdThbRate;
      symbol = '฿';
    }

    return '$symbol${_smartDecimal(value)}';
  }

  static String formatMoney(
    double thbAmount, {
    bool displayInThb = true,
    double usdThbRate = 33.85,
    bool privacyMasked = false,
  }) {
    if (privacyMasked) {
      return displayInThb ? '฿ ••••••' : '\$ ••••••';
    }
    final isNeg = thbAmount < 0;
    final absThb = thbAmount.abs();
    final val = displayInThb
        ? absThb
        : (usdThbRate > 0 ? absThb / usdThbRate : absThb);
    final sym = displayInThb ? '฿' : '\$';
    final formatted = val >= 100
        ? _commaInt(val.round())
        : val.toStringAsFixed(2);
    return '${isNeg ? '-' : ''}$sym$formatted';
  }

  static String formatSignedPct(double pct) {
    final sign = pct > 0 ? '+' : '';
    return '$sign${pct.toStringAsFixed(2)}%';
  }

  static String formatMarketCapThai(double? cap, String currency) {
    if (cap == null || cap <= 0) return '—';
    final prefix = currency == 'THB' ? '฿' : '\$';
    if (cap >= 1e12) {
      return '$prefix${(cap / 1e12).toStringAsFixed(2)} ล้านล้าน';
    }
    if (cap >= 1e9) {
      return '$prefix${(cap / 1e9).toStringAsFixed(1)} พันล้าน';
    }
    if (cap >= 1e6) {
      return '$prefix${(cap / 1e6).toStringAsFixed(0)} ล้าน';
    }
    return '$prefix${_commaInt(cap.round())}';
  }

  static String commaInt(int n) => _commaInt(n);

  static String commaDouble(double v, {int decimals = 2}) {
    final neg = v < 0;
    final absV = v.abs();
    final fixed = absV.toStringAsFixed(decimals);
    final parts = fixed.split('.');
    final intPart = _commaInt(int.parse(parts[0]));
    return '${neg ? '-' : ''}$intPart${parts.length > 1 ? '.${parts[1]}' : ''}';
  }

  static String _smartDecimal(double v) {
    final absV = v.abs();
    if (absV == 0) return '0.00';
    if (absV >= 1000) {
      final intPart = v.truncate();
      final decPart = (absV - intPart.abs()).toStringAsFixed(2).substring(1);
      return '${_commaInt(intPart)}$decPart';
    }
    if (absV >= 10) return v.toStringAsFixed(2);
    if (absV >= 1) return v.toStringAsFixed(3);
    if (absV >= 0.01) return v.toStringAsFixed(4);
    if (absV >= 0.0001) return v.toStringAsFixed(6);
    return v.toStringAsFixed(8);
  }

  static String _commaInt(int n) {
    final neg = n < 0;
    final s = n.abs().toString();
    final buf = StringBuffer();
    if (neg) buf.write('-');
    for (var i = 0; i < s.length; i++) {
      buf.write(s[i]);
      final rem = s.length - 1 - i;
      if (rem > 0 && rem % 3 == 0) buf.write(',');
    }
    return buf.toString();
  }
}
