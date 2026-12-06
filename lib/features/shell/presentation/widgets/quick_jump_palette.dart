import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../../../core/isolate/ai_isolate_host.dart';
import '../../../../core/theme/kairo_colors.dart';
import '../../../../core/utils/kairo_formatters.dart';
import '../../../ai_advisor/domain/entities/ai_engine_type.dart';
import '../../../ai_advisor/domain/entities/ai_market_insight.dart';
import '../../../ai_advisor/presentation/providers/ai_insight_providers.dart';
import '../../../ai_advisor/presentation/screens/insight_story_dialog.dart';
import '../../../ai_advisor/presentation/widgets/asset_logo_avatar.dart';
import '../../../forex/presentation/screens/forex_signal_modal.dart';

class _GlobalTickerEntry {
  const _GlobalTickerEntry({
    required this.symbol,
    required this.name,
    required this.category,
    required this.yahooSymbol,
    required this.currency,
  });

  final String symbol;
  final String name;
  final String category;
  final String yahooSymbol;
  final String currency;
}

/// NEXORA Global Quick Jump Command Palette (Cmd+K / Ctrl+K):
/// Instantly searches both the 124 flagship live assets AND the 10,409+ verified
/// global equity/ETF/Crypto/Forex/SET directory with real-time TradingView resolution.
class QuickJumpCommandPalette extends ConsumerStatefulWidget {
  const QuickJumpCommandPalette({super.key});

  static Future<void> open(BuildContext context) {
    return showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.42),
      builder: (_) => const QuickJumpCommandPalette(),
    );
  }

  @override
  ConsumerState<QuickJumpCommandPalette> createState() =>
      _QuickJumpCommandPaletteState();
}

class _QuickJumpCommandPaletteState
    extends ConsumerState<QuickJumpCommandPalette> {
  final TextEditingController _ctrl = TextEditingController();
  String _query = '';
  Timer? _debounce;
  Timer? _globalTickTimer;
  bool _searchingGlobal = false;
  bool _resolvingSymbol = false;
  String? _resolveError;
  int _globalCatalogTotal = 10409;
  List<_GlobalTickerEntry> _globalResults = const <_GlobalTickerEntry>[];
  Map<String, ({double price, double changePct})> _globalLiveTicks =
      const <String, ({double price, double changePct})>{};

  @override
  void initState() {
    super.initState();
    _fetchGlobalSearch('');
    _globalTickTimer = Timer.periodic(
      const Duration(seconds: 3),
      (_) => _pollVisibleGlobalTicks(),
    );
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _globalTickTimer?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _pollVisibleGlobalTicks() async {
    if (_globalResults.isEmpty || !mounted) return;
    final syms = _globalResults
        .take(14)
        .map((_GlobalTickerEntry e) => e.yahooSymbol)
        .toList(growable: false);
    if (syms.isEmpty) return;
    try {
      final uri = Uri.base.resolve(
        '/api/live-ticks?extra=${Uri.encodeQueryComponent(syms.join(','))}',
      );
      if (uri.scheme != 'http' && uri.scheme != 'https') return;
      final res = await http.get(uri).timeout(const Duration(seconds: 4));
      if (!mounted || res.statusCode != 200) return;
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final raw = data['ticks'] as Map<String, dynamic>? ?? const <String, dynamic>{};
      if (raw.isEmpty) return;
      final next = Map<String, ({double price, double changePct})>.from(_globalLiveTicks);
      raw.forEach((String sym, dynamic v) {
        if (v is! Map<String, dynamic>) return;
        final p = (v['p'] as num?)?.toDouble() ?? 0.0;
        final c = (v['c'] as num?)?.toDouble() ?? 0.0;
        if (p > 0) next[sym.toUpperCase()] = (price: p, changePct: c);
      });
      setState(() => _globalLiveTicks = next);
    } catch (_) {}
  }

  void _onQueryChanged(String value) {
    setState(() {
      _query = value;
      _resolveError = null;
    });
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 180), () {
      _fetchGlobalSearch(value.trim());
    });
  }

  Future<void> _fetchGlobalSearch(String q) async {
    try {
      final uri = Uri.base.resolve(
        '/api/search-global?q=${Uri.encodeQueryComponent(q)}',
      );
      if (uri.scheme != 'http' && uri.scheme != 'https') return;
      if (mounted) setState(() => _searchingGlobal = true);
      final res = await http.get(uri).timeout(const Duration(seconds: 6));
      if (!mounted) return;
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final total = (data['totalCatalog'] as num?)?.toInt() ?? 10409;
        final rawItems = data['items'] as List<dynamic>? ?? const <dynamic>[];
        final parsed = rawItems
            .whereType<Map<String, dynamic>>()
            .map(
              (Map<String, dynamic> m) => _GlobalTickerEntry(
                symbol: (m['s'] as String? ?? '').trim(),
                name: (m['n'] as String? ?? '').trim(),
                category: (m['c'] as String? ?? 'usStock').trim(),
                yahooSymbol: (m['y'] as String? ?? m['s'] as String? ?? '').trim(),
                currency: (m['cur'] as String? ?? 'USD').trim(),
              ),
            )
            .where((_GlobalTickerEntry e) => e.symbol.isNotEmpty)
            .toList(growable: false);
        setState(() {
          _globalCatalogTotal = total > 0 ? total : 10409;
          _globalResults = parsed;
          _searchingGlobal = false;
        });
        _pollVisibleGlobalTicks();
      } else {
        setState(() => _searchingGlobal = false);
      }
    } catch (_) {
      if (mounted) setState(() => _searchingGlobal = false);
    }
  }

  void _openAsset(AiMarketInsight item) {
    Navigator.of(context).pop();
    if (item.category == KairoAssetCategory.forex) {
      ForexSignalModal.open(context, item);
    } else {
      InsightStoryPage.open(context, item);
    }
  }

  Future<void> _resolveAndOpenGlobal(_GlobalTickerEntry entry) async {
    setState(() {
      _resolvingSymbol = true;
      _resolveError = null;
    });
    try {
      final uri = Uri.base.resolve(
        '/api/resolve-asset?symbol=${Uri.encodeQueryComponent(entry.yahooSymbol)}',
      );
      final res = await http.get(uri).timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) {
        throw Exception('ไม่พบราคาสดของ ${entry.symbol} จากตลาดโลกในขณะนี้');
      }
      final live = jsonDecode(res.body) as Map<String, dynamic>;
      final price = (live['price'] as num?)?.toDouble() ?? 0.0;
      if (price <= 0) {
        throw Exception('ราคาสดของ ${entry.symbol} ไม่พร้อมใช้งาน');
      }
      final changePct = (live['changePct'] as num?)?.toDouble() ?? 0.0;
      final high52w = (live['high52w'] as num?)?.toDouble() ?? price * 1.15;
      final low52w = (live['low52w'] as num?)?.toDouble() ?? price * 0.85;
      final spark = (live['sparkline'] as List<dynamic>? ?? const <dynamic>[])
          .map((dynamic v) => (v as num).toDouble())
          .toList(growable: false);
      final currency = (live['currency'] as String? ?? entry.currency).trim();

      final catWire = switch (entry.category) {
        'usEtf' => 'US_ETF',
        'thStock' => 'TH_STOCK',
        'thDr' => 'TH_DR',
        'goldCommodity' => 'GOLD',
        'crypto' => 'CRYPTO',
        'forex' => 'FOREX',
        _ => 'US_STOCK',
      };

      final rawMap = <String, dynamic>{
        'id': 'GLOBAL:${entry.yahooSymbol}',
        'symbol': entry.symbol,
        'name': entry.name,
        'thai': '${entry.name} · คลังสินทรัพย์โลก NEXORA',
        'exchange': entry.yahooSymbol.endsWith('.BK') ? 'SET' : 'GLOBAL',
        'category': catWire,
        'currency': currency,
        'unit': 1,
        'price': price,
        'changePct': changePct,
        'high52w': high52w,
        'low52w': low52w,
        'sparkline': spark.length >= 4 ? spark : <double>[price, price, price, price],
      };

      final host = AiIsolateHost();
      final results = await host.analyzeUniverseBatchOffThread(
        rawItems: <Map<String, dynamic>>[rawMap],
        isLiveRestData: true,
      );
      if (!mounted) return;
      setState(() => _resolvingSymbol = false);
      if (results.isNotEmpty) {
        _openAsset(results.first);
      } else {
        setState(() => _resolveError = 'ไม่สามารถวิเคราะห์ข้อมูลของ ${entry.symbol} ได้');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _resolvingSymbol = false;
        _resolveError = '$e'.replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = KairoPalette.of(context);
    final displayInThb = ref.watch(displayInThbProvider);
    final usdThb = ref.watch(liveUsdThbRateProvider);
    final allAsync = ref.watch(allAiInsightsProvider);
    final all = allAsync.valueOrNull ?? const <AiMarketInsight>[];

    final q = _query.trim().toLowerCase();
    final curatedMatches = (q.isEmpty
            ? all.take(6).toList(growable: false)
            : all
                .where(
                  (AiMarketInsight i) =>
                      i.symbol.toLowerCase().contains(q) ||
                      i.name.toLowerCase().contains(q) ||
                      i.thaiSubtitle.toLowerCase().contains(q) ||
                      i.category.shortThai.toLowerCase().contains(q),
                )
                .take(8)
                .toList(growable: false));

    final curatedSymbols =
        curatedMatches.map((AiMarketInsight e) => e.symbol.toUpperCase()).toSet();
    final extraGlobal = _globalResults
        .where(
          (_GlobalTickerEntry e) => !curatedSymbols.contains(e.symbol.toUpperCase()),
        )
        .take(14)
        .toList(growable: false);

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 660, maxHeight: 580),
        child: Container(
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: KairoColors.dimeMint.withValues(alpha: 0.35),
              width: 1.3,
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.25),
                blurRadius: 40,
                offset: const Offset(0, 16),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 14, 10),
                child: Row(
                  children: <Widget>[
                    const Icon(
                      Icons.travel_explore_rounded,
                      size: 21,
                      color: KairoColors.dimeMint,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _ctrl,
                        autofocus: true,
                        onChanged: _onQueryChanged,
                        onSubmitted: (_) {
                          if (curatedMatches.isNotEmpty) {
                            _openAsset(curatedMatches.first);
                          } else if (extraGlobal.isNotEmpty) {
                            _resolveAndOpenGlobal(extraGlobal.first);
                          }
                        },
                        decoration: InputDecoration(
                          hintText:
                              'ค้นหาคลัง $_globalCatalogTotal+ สินทรัพย์ทั่วโลก (เช่น PLTR, SMCI, SONY, BABA, NVDA, XAU, BTC)…',
                          hintStyle: TextStyle(
                            fontSize: 13,
                            color: palette.inkSubtle,
                          ),
                          border: InputBorder.none,
                          isDense: true,
                        ),
                      ),
                    ),
                    if (_searchingGlobal || _resolvingSymbol)
                      const Padding(
                        padding: EdgeInsets.only(right: 8),
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: KairoColors.dimeMint,
                          ),
                        ),
                      ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: palette.mintSoft,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${KairoFormatters.commaInt(_globalCatalogTotal)}+ LIVE',
                        style: TextStyle(
                          fontFamily: 'JetBrains Mono',
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: palette.mintAccent,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (_resolveError != null)
                Container(
                  width: double.infinity,
                  color: KairoColors.sellCoral.withValues(alpha: 0.12),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                  child: Text(
                    _resolveError!,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: KairoColors.sellCoral,
                    ),
                  ),
                ),
              Divider(height: 1, color: palette.border),
              Flexible(
                child: (curatedMatches.isEmpty && extraGlobal.isEmpty)
                    ? Padding(
                        padding: const EdgeInsets.all(28),
                        child: Text(
                          'ไม่พบสินทรัพย์ที่ตรงกับ "$_query"',
                          style: TextStyle(color: palette.inkMuted),
                        ),
                      )
                    : ListView(
                        shrinkWrap: true,
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        children: <Widget>[
                          if (curatedMatches.isNotEmpty) ...<Widget>[
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                              child: Text(
                                'สินทรัพย์ยอดนิยมพร้อมบทวิเคราะห์ AI ทันที',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: palette.inkSubtle,
                                ),
                              ),
                            ),
                            ...curatedMatches.map((AiMarketInsight item) {
                              final up = item.changePct >= 0;
                              final col = up
                                  ? KairoColors.buyEmerald
                                  : KairoColors.sellCoral;
                              final pxStr = KairoFormatters.formatPrice(
                                item.price,
                                nativeCurrency: item.currency,
                                displayInThb: displayInThb,
                                usdThbRate: usdThb,
                                quoteCurrency: item.quoteCurrency,
                              );
                              return ListTile(
                                dense: true,
                                onTap: () => _openAsset(item),
                                leading: AssetLogoAvatar(insight: item, size: 34),
                                title: Row(
                                  children: <Widget>[
                                    Text(
                                      item.symbol,
                                      style: const TextStyle(
                                        fontFamily: 'JetBrains Mono',
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        item.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: palette.inkMuted,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                subtitle: Text(
                                  '${item.category.shortThai} · คะแนน AI ${item.aiScore}/100',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: palette.inkSubtle,
                                  ),
                                ),
                                trailing: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: <Widget>[
                                    Text(
                                      pxStr,
                                      style: TextStyle(
                                        fontFamily: 'JetBrains Mono',
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: palette.inkPrimary,
                                      ),
                                    ),
                                    Text(
                                      KairoFormatters.formatSignedPct(
                                        item.changePct,
                                      ),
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
                            }),
                          ],
                          if (extraGlobal.isNotEmpty) ...<Widget>[
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                              child: Text(
                                'คลังสินทรัพย์ทั่วโลก (${KairoFormatters.commaInt(_globalCatalogTotal)}+ รายการ · ดึงราคาสดและกราฟ TradingView จริง)',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: palette.mintAccent,
                                ),
                              ),
                            ),
                            ...extraGlobal.map((_GlobalTickerEntry e) {
                              final tick = _globalLiveTicks[e.yahooSymbol.toUpperCase()] ??
                                  _globalLiveTicks[e.symbol.toUpperCase()];
                              final hasTick = tick != null && tick.price > 0;
                              final tickUp = hasTick && tick.changePct >= 0;
                              final tickCol = tickUp
                                  ? KairoColors.buyEmerald
                                  : KairoColors.sellCoral;
                              return ListTile(
                                dense: true,
                                enabled: !_resolvingSymbol,
                                onTap: () => _resolveAndOpenGlobal(e),
                                leading: Container(
                                  width: 34,
                                  height: 34,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: palette.mintSoft,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    e.symbol.length >= 2
                                        ? e.symbol.substring(0, 2)
                                        : e.symbol,
                                    style: TextStyle(
                                      fontFamily: 'JetBrains Mono',
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: palette.mintAccent,
                                    ),
                                  ),
                                ),
                                title: Row(
                                  children: <Widget>[
                                    Text(
                                      e.symbol,
                                      style: const TextStyle(
                                        fontFamily: 'JetBrains Mono',
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        e.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: palette.inkMuted,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                subtitle: Text(
                                  'เปิดกราฟ TradingView สด + วิเคราะห์ AI 9 เทคนิค (${e.currency})',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: palette.inkSubtle,
                                  ),
                                ),
                                trailing: hasTick
                                    ? Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        crossAxisAlignment: CrossAxisAlignment.end,
                                        children: <Widget>[
                                          Text(
                                            KairoFormatters.formatPrice(
                                              tick.price,
                                              nativeCurrency: e.currency,
                                              displayInThb: displayInThb,
                                              usdThbRate: usdThb,
                                            ),
                                            style: TextStyle(
                                              fontFamily: 'JetBrains Mono',
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w700,
                                              color: palette.inkPrimary,
                                            ),
                                          ),
                                          Text(
                                            KairoFormatters.formatSignedPct(
                                              tick.changePct,
                                            ),
                                            style: TextStyle(
                                              fontFamily: 'JetBrains Mono',
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: tickCol,
                                            ),
                                          ),
                                        ],
                                      )
                                    : const Icon(
                                        Icons.arrow_forward_ios_rounded,
                                        size: 13,
                                        color: KairoColors.dimeMint,
                                      ),
                              );
                            }),
                          ],
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
