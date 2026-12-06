import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;

import '../../domain/entities/ohlcv_candle.dart';
import '../../domain/repositories/ai_advisor_repository.dart';

class RawUniverseRestPayload {
  const RawUniverseRestPayload({
    required this.items,
    required this.usdThbRate,
    required this.xauUsdSpot,
    required this.isLiveRestData,
  });

  final List<Map<String, dynamic>> items;
  final double usdThbRate;
  final double xauUsdSpot;
  final bool isLiveRestData;
}

/// Fetches the complete 7-category market universe & multi-timeframe OHLCV candles.
class OhlcvRestDatasource {
  OhlcvRestDatasource({http.Client? httpClient}) : _injectedClient = httpClient;

  final http.Client? _injectedClient;
  http.Client? _lazyClient;

  http.Client get _client => _injectedClient ?? (_lazyClient ??= http.Client());

  Future<RawUniverseRestPayload> fetchUniverseSnapshot() async {
    // 1. Try local relay when hosted over HTTP(S)
    try {
      final uri = Uri.base.resolve('/api/universe');
      if (uri.scheme == 'http' || uri.scheme == 'https') {
        final res = await _client
            .get(uri)
            .timeout(const Duration(milliseconds: 9500));
        if (res.statusCode == 200) {
          final map = jsonDecode(res.body) as Map<String, dynamic>;
          final list = (map['items'] as List<dynamic>? ?? const <dynamic>[])
              .map((dynamic e) =>
                  (e as Map<dynamic, dynamic>).cast<String, dynamic>())
              .toList(growable: false);
          if (list.length >= 15) {
            return RawUniverseRestPayload(
              items: list,
              usdThbRate: ((map['usdThbRate'] as num?) ?? 33.85).toDouble(),
              xauUsdSpot: ((map['xauUsdSpot'] as num?) ?? 2910.0).toDouble(),
              isLiveRestData: true,
            );
          }
        }
      }
    } catch (_) {
      // Fall through to direct standalone REST endpoints
    }

    // 2. Direct Standalone Live Fetch (works natively on macOS/Windows/iOS/Android without any local server!)
    try {
      final standaloneItems = await _fetchStandaloneLiveSnapshot();
      if (standaloneItems != null && standaloneItems.items.length >= 10) {
        return standaloneItems;
      }
    } catch (_) {
      // Fall back to offline safety catalog when completely offline
    }

    return RawUniverseRestPayload(
      items: buildOfflineUniverseCatalog(),
      usdThbRate: 33.85,
      xauUsdSpot: 2915.0,
      isLiveRestData: false,
    );
  }

  Future<RawUniverseRestPayload?> _fetchStandaloneLiveSnapshot() async {
    final seedCatalog = buildOfflineUniverseCatalog();
    final yahooSymbols = <String>[
      'NVDA',
      'AAPL',
      'MSFT',
      'GOOGL',
      'TSLA',
      'QQQ',
      'VOO',
      'SCHD',
      'ADVANC.BK',
      'PTT.BK',
      'SCB.BK',
      'KKP.BK',
      'NVDA80.BK',
      'AAPL80.BK',
      'NDX01.BK',
      'GC=F',
      'SI=F',
      'CL=F',
      'THB=X',
      'JPYTHB=X',
      'EURTHB=X',
      'EURUSD=X',
      'JPY=X',
      'GBPUSD=X',
    ];

    final sparkUrl = Uri.parse(
      'https://query1.finance.yahoo.com/v7/finance/spark'
      '?symbols=${Uri.encodeComponent(yahooSymbols.join(','))}'
      '&range=1mo&interval=1d',
    );
    final binanceUrl = Uri.parse(
      'https://data-api.binance.vision/api/v3/ticker/24hr'
      '?symbols=${Uri.encodeComponent('["BTCUSDT","ETHUSDT","SOLUSDT","PEPEUSDT"]')}',
    );

    final responses = await Future.wait<http.Response?>(<Future<http.Response?>>[
      _client
          .get(sparkUrl, headers: const <String, String>{'User-Agent': 'Mozilla/5.0'})
          .timeout(const Duration(milliseconds: 5500))
          .then<http.Response?>((http.Response r) => r)
          .catchError((_) => null),
      _client
          .get(binanceUrl)
          .timeout(const Duration(milliseconds: 4500))
          .then<http.Response?>((http.Response r) => r)
          .catchError((_) => null),
    ]);

    final sparkRes = responses[0];
    final binRes = responses[1];
    if ((sparkRes == null || sparkRes.statusCode != 200) &&
        (binRes == null || binRes.statusCode != 200)) {
      return null;
    }

    final liveBySymbol = <String, Map<String, dynamic>>{};
    var usdThb = 33.85;
    var xauUsd = 2915.0;

    if (sparkRes != null && sparkRes.statusCode == 200) {
      final decoded = jsonDecode(sparkRes.body) as Map<String, dynamic>;
      final list =
          ((decoded['spark'] as Map<String, dynamic>?)?['result'] as List<dynamic>?) ??
              const <dynamic>[];
      for (final dynamic row in list) {
        final r = row as Map<String, dynamic>;
        final ySym = r['symbol'] as String?;
        final respList = r['response'] as List<dynamic>?;
        if (ySym == null || respList == null || respList.isEmpty) continue;
        final first = respList.first as Map<String, dynamic>;
        final meta = first['meta'] as Map<String, dynamic>?;
        final px = (meta?['regularMarketPrice'] as num?)?.toDouble();
        if (px == null || px <= 0) continue;
        final prev = (meta?['chartPreviousClose'] as num?)?.toDouble() ?? px;
        final chg = prev > 0 ? ((px - prev) / prev) * 100.0 : 0.0;
        final quotes = ((first['indicators'] as Map<String, dynamic>?)?['quote']
                as List<dynamic>?)
            ?.first as Map<String, dynamic>?;
        final closes = (quotes?['close'] as List<dynamic>?)
                ?.whereType<num>()
                .map((num n) => n.toDouble())
                .toList(growable: false) ??
            const <double>[];

        if (ySym == 'THB=X') usdThb = px;
        if (ySym == 'GC=F') xauUsd = px;

        liveBySymbol[ySym] = <String, dynamic>{
          'price': px,
          'changePct': chg,
          'closes': closes,
        };
      }
    }

    if (binRes != null && binRes.statusCode == 200) {
      final rows = jsonDecode(binRes.body) as List<dynamic>;
      for (final dynamic row in rows) {
        final r = row as Map<String, dynamic>;
        final pair = r['symbol'] as String? ?? '';
        final px = double.tryParse(r['lastPrice']?.toString() ?? '') ?? 0;
        final chg =
            double.tryParse(r['priceChangePercent']?.toString() ?? '') ?? 0;
        if (px > 0) {
          liveBySymbol[pair] = <String, dynamic>{
            'price': px,
            'changePct': chg,
            'closes': const <double>[],
          };
        }
      }
    }

    if (liveBySymbol.isEmpty) return null;

    final updated = seedCatalog.map((Map<String, dynamic> item) {
      final copy = Map<String, dynamic>.from(item);
      final sym = copy['symbol'] as String;
      final id = copy['id'] as String;
      final cat = copy['category'] as String;
      final unit = (copy['unit'] as num?)?.toInt() ?? 1;

      String lookupKey = sym;
      if (id == 'THGOLD:965') {
        copy['price'] =
            ((xauUsd / 31.1034768) * 15.244 * 0.965 * usdThb).roundToDouble();
        return copy;
      } else if (id == 'OANDA:XAUUSD') {
        lookupKey = 'GC=F';
      } else if (id == 'TVC:SILVER') {
        lookupKey = 'SI=F';
      } else if (id == 'NYMEX:CL1!') {
        lookupKey = 'CL=F';
      } else if (cat == 'TH_STOCK' || cat == 'TH_DR') {
        lookupKey = '$sym.BK';
      } else if (cat == 'FOREX') {
        lookupKey = sym == 'USD/THB'
            ? 'THB=X'
            : '${sym.replaceAll('/', '')}=X';
      } else if (cat == 'CRYPTO') {
        lookupKey = '${sym}USDT';
      }

      final live = liveBySymbol[lookupKey];
      if (live != null) {
        copy['price'] = (live['price'] as double) * unit;
        copy['changePct'] =
            double.parse((live['changePct'] as double).toStringAsFixed(2));
        final cls = live['closes'] as List<double>;
        if (cls.isNotEmpty) {
          copy['recentCloses'] =
              cls.map((double v) => v * unit).toList(growable: false);
        }
      }
      return copy;
    }).toList(growable: false);

    return RawUniverseRestPayload(
      items: updated,
      usdThbRate: usdThb,
      xauUsdSpot: xauUsd,
      isLiveRestData: true,
    );
  }

  Future<List<OhlcvCandle>> fetchAssetCandles({
    required String assetId,
    required String symbol,
    required String categoryWire,
    required String timeframe,
    required double fallbackPrice,
  }) async {
    try {
      final uri = Uri.base.resolve(
        '/api/ohlcv?id=${Uri.encodeComponent(assetId)}'
        '&symbol=${Uri.encodeComponent(symbol)}'
        '&category=${Uri.encodeComponent(categoryWire)}'
        '&tf=${Uri.encodeComponent(timeframe)}',
      );
      if (uri.scheme == 'http' || uri.scheme == 'https') {
        final res = await _client
            .get(uri)
            .timeout(const Duration(milliseconds: 5500));
        if (res.statusCode == 200) {
          final map = jsonDecode(res.body) as Map<String, dynamic>;
          final list = (map['candles'] as List<dynamic>? ?? const <dynamic>[])
              .map((dynamic c) =>
                  OhlcvCandle.fromIsolateMap((c as Map<dynamic, dynamic>).cast<String, dynamic>()))
              .toList(growable: false);
          if (list.length >= 8) return list;
        }
      }
    } catch (_) {
      // Fallback below
    }

    return generateSmoothCandles(
      seed: assetId.hashCode ^ timeframe.hashCode,
      endPrice: fallbackPrice,
      count: 48,
    );
  }

  Future<double?> fetchLiveQuote({
    required String assetId,
    required String symbol,
    required String categoryWire,
  }) async {
    try {
      final uri = Uri.base.resolve(
        '/api/quote?id=${Uri.encodeComponent(assetId)}'
        '&symbol=${Uri.encodeComponent(symbol)}'
        '&category=${Uri.encodeComponent(categoryWire)}',
      );
      if (uri.scheme == 'http' || uri.scheme == 'https') {
        final res = await _client
            .get(uri)
            .timeout(const Duration(milliseconds: 2800));
        if (res.statusCode == 200) {
          final map = jsonDecode(res.body) as Map<String, dynamic>;
          final px = (map['price'] as num?)?.toDouble();
          if (px != null && px > 0) return px;
        }
      }
    } catch (_) {
      // ignore transient network errors during live polling
    }
    return null;
  }

  Future<AssetLiveDetail> fetchAssetLiveDetail({
    required String assetId,
    required String symbol,
    required String categoryWire,
    required double fallbackPrice,
    required double fallbackChangePct,
    required double fallbackHigh52w,
    required double fallbackLow52w,
  }) async {
    try {
      final uri = Uri.base.resolve(
        '/api/asset-detail?id=${Uri.encodeComponent(assetId)}'
        '&symbol=${Uri.encodeComponent(symbol)}'
        '&category=${Uri.encodeComponent(categoryWire)}',
      );
      if (uri.scheme == 'http' || uri.scheme == 'https') {
        final res = await _client
            .get(uri)
            .timeout(const Duration(milliseconds: 5000));
        if (res.statusCode == 200) {
          final m = jsonDecode(res.body) as Map<String, dynamic>;
          final newsRaw = (m['news'] as List<dynamic>? ?? const <dynamic>[])
              .map((dynamic n) {
                final item = n as Map<String, dynamic>;
                return AssetNewsItem(
                  title: item['title'] as String? ?? '',
                  publisher: item['publisher'] as String? ?? 'Market Wire',
                  publishedTs: (item['publishedTs'] as num?)?.toInt() ?? 0,
                );
              })
              .where((AssetNewsItem n) => n.title.isNotEmpty)
              .toList(growable: false);

          return AssetLiveDetail(
            isLive: m['isLive'] as bool? ?? true,
            livePrice: ((m['livePrice'] as num?) ?? fallbackPrice).toDouble(),
            openPrice: ((m['openPrice'] as num?) ?? fallbackPrice).toDouble(),
            dayHigh: ((m['dayHigh'] as num?) ?? fallbackPrice).toDouble(),
            dayLow: ((m['dayLow'] as num?) ?? fallbackPrice).toDouble(),
            prevClose: ((m['prevClose'] as num?) ?? fallbackPrice).toDouble(),
            volume: ((m['volume'] as num?) ?? 0).toDouble(),
            changePct:
                ((m['changePct'] as num?) ?? fallbackChangePct).toDouble(),
            high52w: ((m['high52w'] as num?) ?? fallbackHigh52w).toDouble(),
            low52w: ((m['low52w'] as num?) ?? fallbackLow52w).toDouble(),
            news: newsRaw,
          );
        }
      }
    } catch (_) {
      // Fallback gracefully below
    }

    return AssetLiveDetail(
      isLive: false,
      livePrice: fallbackPrice,
      openPrice: fallbackPrice * 0.996,
      dayHigh: fallbackPrice * 1.008,
      dayLow: fallbackPrice * 0.991,
      prevClose: fallbackPrice / (1 + (fallbackChangePct / 100.0)),
      volume: 0,
      changePct: fallbackChangePct,
      high52w: fallbackHigh52w,
      low52w: fallbackLow52w,
      news: const <AssetNewsItem>[],
    );
  }

  static List<OhlcvCandle> generateSmoothCandles({
    required int seed,
    required double endPrice,
    int count = 48,
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    const stepMs = 86400000;
    final list = <OhlcvCandle>[];
    final spread = math.max(endPrice * 0.016, 1e-9);

    for (var i = 0; i < count; i++) {
      final t = i / (count - 1);
      final drift = (t - 1.0) * (endPrice * 0.045);
      final wave =
          math.sin((i * 0.42) + (seed % 11)) * (endPrice * 0.028) * (1.0 - t * 0.35);
      final close = math.max(endPrice * 0.25, endPrice + drift + wave);
      final open = i == 0
          ? close * 0.996
          : list[i - 1].close;
      final hi = math.max(open, close) + (spread * (0.4 + ((i + seed).abs() % 5) * 0.12));
      final lo = math.max(endPrice * 0.15, math.min(open, close) - (spread * 0.45));
      list.add(
        OhlcvCandle(
          timestampMs: now - ((count - 1 - i) * stepMs),
          open: open,
          high: hi,
          low: lo,
          close: close,
          volume: 10000 + (i * 220),
        ),
      );
    }
    return list;
  }

  /// Offline safety catalog covering ALL 7 categories so offline mode & widget tests
  /// render every category, logo key, and currency faithfully.
  static List<Map<String, dynamic>> buildOfflineUniverseCatalog() {
    Map<String, dynamic> item({
      required String id,
      required String symbol,
      required String name,
      required String thai,
      required String cat,
      required double price,
      required double chg,
      required double rsi,
      String currency = 'USD',
      int unit = 1,
      String? logoid,
      String? baseLogo,
      String? quoteLogo,
      double? pe,
      double? div,
      double? roe,
      double? cap,
    }) {
      return <String, dynamic>{
        'id': id,
        'symbol': symbol,
        'name': name,
        'thaiSubtitle': thai,
        'exchange': id.split(':').first,
        'category': cat,
        'currency': currency,
        'unit': unit,
        'price': price,
        'changePct': chg,
        'rsi14': rsi,
        'ema20': price * 0.988,
        'ema50': price * 0.965,
        'sma200': price * 0.915,
        'atr14': price * (cat == 'CRYPTO' ? 0.042 : cat == 'FOREX' ? 0.006 : 0.021),
        'high52w': price * 1.18,
        'low52w': price * 0.78,
        'logoid': logoid,
        'baseLogoid': baseLogo,
        'quoteLogoid': quoteLogo,
        'peRatio': pe,
        'divYield': div,
        'roe': roe,
        'marketCap': cap,
        'tvRecommend': rsi < 58 ? 0.42 : 0.1,
      };
    }

    return <Map<String, dynamic>>[
      // US Stocks
      item(id: 'NASDAQ:NVDA', symbol: 'NVDA', name: 'NVIDIA Corp.', thai: 'อินวิเดีย · ชิปประมวลผล AI อันดับ 1 โลก', cat: 'US_STOCK', price: 138.50, chg: 1.85, rsi: 46, logoid: 'nvidia', pe: 34.2, div: 0.03, roe: 91.5, cap: 3.38e12),
      item(id: 'NASDAQ:AAPL', symbol: 'AAPL', name: 'Apple Inc.', thai: 'แอปเปิล · iPhone, Mac & บริการดิจิทัล', cat: 'US_STOCK', price: 236.40, chg: 0.62, rsi: 51, logoid: 'apple', pe: 31.8, div: 0.44, roe: 138.0, cap: 3.55e12),
      item(id: 'NASDAQ:MSFT', symbol: 'MSFT', name: 'Microsoft Corp.', thai: 'ไมโครซอฟท์ · Cloud Azure & Copilot AI', cat: 'US_STOCK', price: 428.10, chg: -0.45, rsi: 43, logoid: 'microsoft', pe: 32.1, div: 0.78, roe: 35.4, cap: 3.18e12),
      item(id: 'NASDAQ:GOOGL', symbol: 'GOOGL', name: 'Alphabet Inc.', thai: 'กูเกิล · Search, YouTube & Gemini AI', cat: 'US_STOCK', price: 184.20, chg: 1.12, rsi: 44, logoid: 'alphabet', pe: 22.6, div: 0.45, roe: 31.2, cap: 2.26e12),
      item(id: 'NASDAQ:TSLA', symbol: 'TSLA', name: 'Tesla Inc.', thai: 'เทสลา · รถยนต์ไฟฟ้า EV & หุ่นยนต์อัจฉริยะ', cat: 'US_STOCK', price: 348.00, chg: 3.40, rsi: 72, logoid: 'tesla', pe: 88.0, roe: 12.5, cap: 1.11e12),
      // US ETFs
      item(id: 'NASDAQ:QQQ', symbol: 'QQQ', name: 'Invesco QQQ Trust', thai: 'กองทุนรวม 100 หุ้นเทคโนโลยีชั้นนำสหรัฐฯ', cat: 'US_ETF', price: 518.60, chg: 0.54, rsi: 47, logoid: 'invesco', div: 0.58, cap: 3.1e11),
      item(id: 'AMEX:VOO', symbol: 'VOO', name: 'Vanguard S&P 500 ETF', thai: 'กองทุนรวม 500 บริษัทยักษ์ใหญ่สหรัฐฯ', cat: 'US_ETF', price: 552.30, chg: 0.28, rsi: 49, logoid: 'vanguard', div: 1.26, cap: 5.8e11),
      item(id: 'AMEX:SCHD', symbol: 'SCHD', name: 'Schwab US Dividend Equity ETF', thai: 'กองทุนรวมหุ้นปันผลคุณภาพดีสหรัฐฯ', cat: 'US_ETF', price: 28.90, chg: 0.18, rsi: 45, logoid: 'charles-schwab', div: 3.62, cap: 6.5e10),
      // Thai SET Stocks
      item(id: 'SET:ADVANC', symbol: 'ADVANC', name: 'Advanced Info Service', thai: 'เอไอเอส (AIS) · เครือข่ายมือถือและดิจิทัลไทย', cat: 'TH_STOCK', currency: 'THB', price: 286.0, chg: 0.70, rsi: 48, logoid: 'advanced-info-service', pe: 24.5, div: 3.65, roe: 36.2, cap: 8.5e11),
      item(id: 'SET:PTT', symbol: 'PTT', name: 'PTT Public Company', thai: 'ปตท. · พลังงานและปิโตรเคมีแห่งชาติของไทย', cat: 'TH_STOCK', currency: 'THB', price: 31.75, chg: -0.78, rsi: 41, logoid: 'ptt', pe: 9.8, div: 6.30, roe: 9.4, cap: 9.06e11),
      item(id: 'SET:SCB', symbol: 'SCB', name: 'SCB X Public Company', thai: 'เอสซีบี เอกซ์ · กลุ่มธุรกิจการเงินไทยพาณิชย์ ปันผลสูง', cat: 'TH_STOCK', currency: 'THB', price: 118.5, chg: 0.42, rsi: 46, logoid: 'scb-x', pe: 9.1, div: 8.40, roe: 9.2, cap: 3.98e11),
      item(id: 'SET:KKP', symbol: 'KKP', name: 'Kiatnakin Phatra Bank', thai: 'ธนาคารเกียรตินาคินภัทร · ผู้พัฒนาแอป Dime!', cat: 'TH_STOCK', currency: 'THB', price: 52.25, chg: 0.96, rsi: 45, logoid: 'kiatnakin-phatra-bank', pe: 8.6, div: 6.70, roe: 8.8, cap: 4.42e10),
      // Thai DRs
      item(id: 'SET:NVDA80', symbol: 'NVDA80', name: 'NVIDIA DR (Krungthai)', thai: 'DR อ้างอิงหุ้น NVIDIA ซื้อขายเป็นเงินบาทง่าย ๆ', cat: 'TH_DR', currency: 'THB', price: 23.80, chg: 1.70, rsi: 45, logoid: 'nvidia', pe: 34.2),
      item(id: 'SET:AAPL80', symbol: 'AAPL80', name: 'Apple DR (Krungthai)', thai: 'DR อ้างอิงหุ้น Apple ซื้อขายเป็นเงินบาท', cat: 'TH_DR', currency: 'THB', price: 8.15, chg: 0.61, rsi: 49, logoid: 'apple', pe: 31.8),
      item(id: 'SET:NDX01', symbol: 'NDX01', name: 'Nasdaq-100 DR (Bualuang)', thai: 'DR อ้างอิงหุ้นเทคสหรัฐฯ Nasdaq-100 เทรดเป็นเงินบาท', cat: 'TH_DR', currency: 'THB', price: 18.40, chg: 0.55, rsi: 46, logoid: 'invesco'),
      // Gold & Commodities
      item(id: 'THGOLD:965', symbol: 'GOLD96.5', name: 'ทองคำแท่งไทย 96.5% (บาทละ)', thai: 'ราคาทองคำแท่งมาตรฐานไทย บาทละ (15.244 กรัม)', cat: 'GOLD', currency: 'THB', price: 46450.0, chg: 0.42, rsi: 54, logoid: 'metal/gold', baseLogo: 'metal/gold', quoteLogo: 'country/TH'),
      item(id: 'OANDA:XAUUSD', symbol: 'XAUUSD', name: 'ทองคำโลก 99.99% (Gold Spot)', thai: 'สินทรัพย์ปลอดภัยอันดับ 1 ของโลก ซื้อขาย 24 ชม.', cat: 'GOLD', price: 2915.0, chg: 0.45, rsi: 55, logoid: 'metal/gold'),
      item(id: 'TVC:SILVER', symbol: 'XAGUSD', name: 'แร่เงินโลก (Silver Spot)', thai: 'โลหะมีค่าและแร่สำคัญในแผงโซลาร์ & EV', cat: 'GOLD', price: 32.60, chg: -0.35, rsi: 44, logoid: 'metal/silver'),
      item(id: 'NYMEX:CL1!', symbol: 'WTI', name: 'น้ำมันดิบสหรัฐฯ (WTI Crude Oil)', thai: 'ดัชนีราคาน้ำมันดิบหลักของอเมริกา', cat: 'GOLD', price: 69.40, chg: -1.10, rsi: 40, logoid: 'crude-oil'),
      // Forex
      item(id: 'FX_IDC:USDTHB', symbol: 'USD/THB', name: 'ดอลลาร์สหรัฐ เทียบ บาทไทย', thai: '🇺🇸 เรทแลกเงิน 1 USD เป็นเงินบาทไทย', cat: 'FOREX', currency: 'THB', price: 33.85, chg: -0.24, rsi: 43, logoid: 'country/US', baseLogo: 'country/US', quoteLogo: 'country/TH'),
      item(id: 'FX_IDC:JPYTHB', symbol: 'JPY/THB', name: 'เยนญี่ปุ่น เทียบ บาทไทย (ต่อ 100 JPY)', thai: '🇯🇵 เรทแลกเงิน 100 JPY เป็นเงินบาทไทย', cat: 'FOREX', currency: 'THB', unit: 100, price: 22.45, chg: -0.38, rsi: 41, logoid: 'country/JP', baseLogo: 'country/JP', quoteLogo: 'country/TH'),
      item(id: 'FX_IDC:EURTHB', symbol: 'EUR/THB', name: 'ยูโรยุโรป เทียบ บาทไทย', thai: '🇪🇺 เรทแลกเงิน 1 EUR เป็นเงินบาทไทย', cat: 'FOREX', currency: 'THB', price: 35.80, chg: 0.12, rsi: 49, logoid: 'country/EU', baseLogo: 'country/EU', quoteLogo: 'country/TH'),
      item(id: 'OANDA:EURUSD', symbol: 'EUR/USD', name: 'ยูโรยุโรป เทียบ ดอลลาร์สหรัฐ', thai: '🇪🇺/🇺🇸 คู่เงินหลักตลาดโลก ซื้อขายตลอด 24 ชม.', cat: 'FOREX', price: 1.0575, chg: 0.18, rsi: 51, logoid: 'country/EU', baseLogo: 'country/EU', quoteLogo: 'country/US'),
      // Crypto (including micro-cap PEPE!)
      item(id: 'CRYPTO:BTC', symbol: 'BTC', name: 'Bitcoin', thai: 'บิตคอยน์ · ทองคำดิจิทัลอันดับ 1 ของโลก', cat: 'CRYPTO', price: 96400.0, chg: 1.45, rsi: 53, logoid: 'crypto/XTVCBTC', cap: 1.91e12),
      item(id: 'CRYPTO:ETH', symbol: 'ETH', name: 'Ethereum', thai: 'อีเธอเรียม · เครือข่าย Smart Contract อันดับ 1', cat: 'CRYPTO', price: 2780.0, chg: -0.85, rsi: 42, logoid: 'crypto/XTVCETH', cap: 3.35e11),
      item(id: 'CRYPTO:SOL', symbol: 'SOL', name: 'Solana', thai: 'โซลานา · บล็อกเชนความเร็วสูง ค่าธรรมเนียมต่ำ', cat: 'CRYPTO', price: 194.5, chg: 2.30, rsi: 47, logoid: 'crypto/XTVCSOL', cap: 9.4e10),
      item(id: 'CRYPTO:PEPE', symbol: 'PEPE', name: 'Pepe', thai: 'เปเป้ · เหรียญมีมยอดนิยม (ความผันผวนสูงมาก)', cat: 'CRYPTO', price: 0.00000942, chg: -2.10, rsi: 44, logoid: 'crypto/XTVCPEPE', cap: 3.9e9),
    ];
  }
}
