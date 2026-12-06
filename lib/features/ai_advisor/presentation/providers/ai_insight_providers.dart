import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../../../core/isolate/ai_isolate_host.dart';
import '../../data/datasources/ohlcv_rest_datasource.dart';
import '../../data/repositories/ai_advisor_repository_impl.dart';
import '../../domain/entities/ai_engine_type.dart';
import '../../domain/entities/ai_market_insight.dart';
import '../../domain/entities/ohlcv_candle.dart';
import '../../domain/repositories/ai_advisor_repository.dart';
import '../../domain/usecases/generate_plain_insight.dart';

/// Top-level Market Engine Split: All vs Stock Market (Engine A) vs Forex & Gold (Engine B).
enum MarketScopeMode {
  all('ครบทุกตลาด', 'รวมหุ้น + ฟอเร็กซ์'),
  stockMarket('ตลาดหุ้น & กองทุน', 'Engine A · หุ้นสหรัฐฯ · ETF · หุ้นไทย · DR'),
  forexMarket('ตลาดฟอเร็กซ์ & ทองคำ', 'Engine B · คู่เงินโลก · เรทบาท · ทอง · คริปโต');

  const MarketScopeMode(this.labelThai, this.subtitleThai);
  final String labelThai;
  final String subtitleThai;
}

/// Quick smart filter pills displayed beneath category tabs.
enum SmartFilterTag {
  all('ทั้งหมด'),
  buyZone('โซนน่าสะสม 🟢'),
  holdZone('รอดูจังหวะ 🟡'),
  sellZone('ระวังราคาตึง 🔴'),
  topAi('คะแนน AI เด่น ✨'),
  highDividend('ปันผลสูง 💰'),
  watchlist('รายการโปรด ⭐');

  const SmartFilterTag(this.labelThai);
  final String labelThai;
}

final aiIsolateHostProvider = Provider<AiIsolateHost>((Ref ref) {
  final host = AiIsolateHost();
  ref.onDispose(host.dispose);
  return host;
});

final ohlcvRestDatasourceProvider = Provider<OhlcvRestDatasource>((Ref ref) {
  return OhlcvRestDatasource();
});

final aiAdvisorRepositoryProvider = Provider<AiAdvisorRepository>((Ref ref) {
  return AiAdvisorRepositoryImpl(
    restDatasource: ref.watch(ohlcvRestDatasourceProvider),
    isolateHost: ref.watch(aiIsolateHostProvider),
  );
});

final generatePlainInsightsUseCaseProvider =
    Provider<GeneratePlainInsightsUseCase>((Ref ref) {
  return GeneratePlainInsightsUseCase(ref.watch(aiAdvisorRepositoryProvider));
});

// --- Global App UX Preferences ---

/// Light (Dime! Cloud Mint) vs Dark (Midnight Forest Eye-Care) mode.
final themeModeProvider = StateProvider<ThemeMode>((Ref ref) {
  return ThemeMode.light;
});

/// `true` = convert & show prices in `฿ บาท`, `false` = show in `$ USD`.
final displayInThbProvider = StateProvider<bool>((Ref ref) {
  return false;
});

/// Leak-free Privacy Mode masking all portfolio & wealth balances.
final privacyModeProvider = StateProvider<bool>((Ref ref) {
  return false;
});

/// Dual-Market split selector (`all`, `stockMarket`, `forexMarket`).
final marketScopeModeProvider = StateProvider<MarketScopeMode>((Ref ref) {
  return MarketScopeMode.all;
});

/// Active category pill (`null` = ทั้งหมดครบทุกหมวด).
final selectedCategoryProvider = StateProvider<KairoAssetCategory?>((Ref ref) {
  return null;
});

/// Exact timestamp of the latest real-time market sync.
final lastSyncedAtProvider = StateProvider<DateTime?>((Ref ref) {
  return null;
});

/// Secondary smart filter tag.
final selectedSmartFilterProvider = StateProvider<SmartFilterTag>((Ref ref) {
  return SmartFilterTag.all;
});

/// Search query in Thai or English symbol/company name.
final dashboardSearchQueryProvider = StateProvider<String>((Ref ref) {
  return '';
});

/// User's favorite starred assets (`Watchlist`).
class WatchlistNotifier extends StateNotifier<Set<String>> {
  WatchlistNotifier()
      : super(<String>{
          'NASDAQ:NVDA',
          'NASDAQ:QQQ',
          'SET:ADVANC',
          'THGOLD:965',
          'FX_IDC:JPYTHB',
          'CRYPTO:BTC',
        });

  void toggle(String assetId) {
    final next = Set<String>.from(state);
    if (!next.remove(assetId)) {
      next.add(assetId);
    }
    state = next;
  }
}

final watchlistIdsProvider =
    StateNotifierProvider<WatchlistNotifier, Set<String>>((Ref ref) {
  return WatchlistNotifier();
});

/// AsyncNotifier holding the full analyzed multi-market universe with
/// real-time background polling every 15 seconds.
class UniverseNotifier extends AsyncNotifier<UniverseBundle> {
  Timer? _livePollTimer;

  @override
  Future<UniverseBundle> build() async {
    _livePollTimer?.cancel();
    _livePollTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => silentRefresh(),
    );
    ref.onDispose(() => _livePollTimer?.cancel());

    final useCase = ref.watch(generatePlainInsightsUseCaseProvider);
    final bundle = await useCase();
    Future<void>.microtask(() {
      ref.read(lastSyncedAtProvider.notifier).state = DateTime.now();
    });
    return bundle;
  }

  Future<void> refreshUniverse() async {
    state = const AsyncLoading<UniverseBundle>();
    state = await AsyncValue.guard(() async {
      final useCase = ref.read(generatePlainInsightsUseCaseProvider);
      final bundle = await useCase();
      ref.read(lastSyncedAtProvider.notifier).state = DateTime.now();
      return bundle;
    });
  }

  /// Silent background tick update keeping UI smooth at 60/120fps without spinners.
  Future<void> silentRefresh() async {
    try {
      final useCase = ref.read(generatePlainInsightsUseCaseProvider);
      final bundle = await useCase();
      state = AsyncData<UniverseBundle>(bundle);
      ref.read(lastSyncedAtProvider.notifier).state = DateTime.now();
    } catch (_) {
      // Keep existing data intact on transient network hiccup
    }
  }
}

final universeBundleProvider =
    AsyncNotifierProvider<UniverseNotifier, UniverseBundle>(
  UniverseNotifier.new,
);

/// Convenience provider exposing the flat list of all analyzed insights.
final allAiInsightsProvider =
    Provider<AsyncValue<List<AiMarketInsight>>>((Ref ref) {
  return ref
      .watch(universeBundleProvider)
      .whenData((UniverseBundle b) => b.insights);
});

/// Live USD/THB exchange rate used for consistent THB <-> USD display conversion.
final liveUsdThbRateProvider = Provider<double>((Ref ref) {
  return ref.watch(universeBundleProvider).valueOrNull?.usdThbRate ?? 33.85;
});

/// Query key for fetching historical candles on the Interactive AI Chart.
@immutable
class AssetChartQuery {
  const AssetChartQuery({
    required this.assetId,
    required this.timeframe,
  });

  final String assetId;
  final String timeframe;

  @override
  bool operator ==(Object other) =>
      other is AssetChartQuery &&
      other.assetId == assetId &&
      other.timeframe == timeframe;

  @override
  int get hashCode => Object.hash(assetId, timeframe);
}

final assetCandlesProvider =
    FutureProvider.family<List<OhlcvCandle>, AssetChartQuery>(
  (Ref ref, AssetChartQuery query) async {
    final repo = ref.watch(aiAdvisorRepositoryProvider);
    final bundle = await ref.watch(universeBundleProvider.future);
    final asset = bundle.insights.firstWhere(
      (AiMarketInsight a) => a.assetId == query.assetId,
      orElse: () => bundle.insights.first,
    );
    return repo.getAssetCandles(asset: asset, timeframe: query.timeframe);
  },
);

/// Real-time price tick snapshot streamed every 2 seconds from `/api/live-ticks`.
class LivePriceTick {
  const LivePriceTick({
    required this.price,
    required this.changePct,
    required this.direction, // 1 = up, -1 = down, 0 = flat
    required this.updatedAtMs,
  });

  final double price;
  final double changePct;
  final int direction;
  final int updatedAtMs;
}

class LivePriceTicksNotifier extends StateNotifier<Map<String, LivePriceTick>> {
  LivePriceTicksNotifier(this._ref) : super(const <String, LivePriceTick>{}) {
    _startPolling();
  }

  final Ref _ref;
  Timer? _timer;
  bool _inFlight = false;

  void _startPolling() {
    _fetchOnce();
    _timer = Timer.periodic(const Duration(seconds: 2), (_) => _fetchOnce());
  }

  Future<void> _fetchOnce() async {
    if (_inFlight) return;
    final uri = Uri.base.resolve('/api/live-ticks');
    if (uri.scheme != 'http' && uri.scheme != 'https') return;
    _inFlight = true;
    try {
      final res = await http.get(uri).timeout(const Duration(seconds: 4));
      if (!mounted) return;
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final rawTicks = data['ticks'] as Map<String, dynamic>? ?? const <String, dynamic>{};
        if (rawTicks.isEmpty) return;
        final nowMs = DateTime.now().millisecondsSinceEpoch;
        final next = Map<String, LivePriceTick>.from(state);
        var changed = false;
        rawTicks.forEach((String id, dynamic v) {
          if (v is! Map<String, dynamic>) return;
          final p = (v['p'] as num?)?.toDouble() ?? 0.0;
          final c = (v['c'] as num?)?.toDouble() ?? 0.0;
          if (p <= 0) return;
          final prev = state[id];
          final dir = prev == null
              ? 0
              : (p > prev.price ? 1 : (p < prev.price ? -1 : prev.direction));
          if (prev == null || prev.price != p || prev.changePct != c) {
            changed = true;
          }
          next[id] = LivePriceTick(
            price: p,
            changePct: c,
            direction: dir,
            updatedAtMs: nowMs,
          );
        });
        if (changed) {
          state = next;
          _ref.read(lastSyncedAtProvider.notifier).state = DateTime.now();
        }
      }
    } catch (_) {
      // Non-fatal: keep last known real prices
    } finally {
      _inFlight = false;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

final livePriceTicksProvider =
    StateNotifierProvider<LivePriceTicksNotifier, Map<String, LivePriceTick>>(
  (Ref ref) => LivePriceTicksNotifier(ref),
);

/// Fetches complete real-time OHLCV stats + news headlines for a dedicated asset page.
final assetLiveDetailProvider =
    FutureProvider.family<AssetLiveDetail, String>(
  (Ref ref, String assetId) async {
    final repo = ref.watch(aiAdvisorRepositoryProvider);
    final bundle = await ref.watch(universeBundleProvider.future);
    final asset = bundle.insights.firstWhere(
      (AiMarketInsight a) => a.assetId == assetId,
      orElse: () => bundle.insights.first,
    );
    return repo.getAssetLiveDetail(asset: asset);
  },
);
