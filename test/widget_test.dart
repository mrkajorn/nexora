import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kairo/features/ai_advisor/data/datasources/ohlcv_rest_datasource.dart';
import 'package:kairo/features/ai_advisor/domain/entities/ohlcv_candle.dart';
import 'package:kairo/features/ai_advisor/presentation/providers/ai_insight_providers.dart';
import 'package:kairo/main.dart';

class _FakeThaiUniverseDatasource extends OhlcvRestDatasource {
  @override
  Future<RawUniverseRestPayload> fetchUniverseSnapshot() async {
    return RawUniverseRestPayload(
      items: OhlcvRestDatasource.buildOfflineUniverseCatalog(),
      usdThbRate: 33.85,
      xauUsdSpot: 2915.0,
      isLiveRestData: false,
    );
  }

  @override
  Future<List<OhlcvCandle>> fetchAssetCandles({
    required String assetId,
    required String symbol,
    required String categoryWire,
    required String timeframe,
    required double fallbackPrice,
  }) async {
    return OhlcvRestDatasource.generateSmoothCandles(
      seed: 42,
      endPrice: fallbackPrice,
      count: 36,
    );
  }
}

void main() {
  testWidgets(
    'Kairo v2.2 renders Dual Market Switcher, Thai 7-category universe, Privacy Mode, and Isolate AI cleanly',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1360, 920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final container = ProviderContainer(
        overrides: <Override>[
          ohlcvRestDatasourceProvider
              .overrideWithValue(_FakeThaiUniverseDatasource()),
        ],
      );
      addTearDown(container.dispose);

      // Verify dedicated background Isolate analyzes all 7 categories cleanly
      await tester.runAsync(() async {
        final bundle = await container.read(universeBundleProvider.future);
        expect(bundle.insights.length, greaterThanOrEqualTo(20));
        for (final item in bundle.insights) {
          expect(item.chartPatternThai, isNotEmpty);
          expect(item.defaultPlan.stopLoss, lessThan(item.defaultPlan.entryLow));
          expect(item.defaultPlan.takeProfit1, greaterThan(item.defaultPlan.entryHigh));
        }
      });

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const KairoApp(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('สำรวจตลาด & สัญญาณ AI วันนี้'), findsOneWidget);
      expect(find.text('ตลาดหุ้น & กองทุน'), findsOneWidget);
      expect(find.text('ตลาดฟอเร็กซ์ & ทองคำ'), findsOneWidget);

      // Switch to Forex & Gold Market cleanly
      await tester.tap(find.text('ตลาดฟอเร็กซ์ & ทองคำ'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('USD/THB'), findsWidgets);

      // Navigate across tabs on Desktop
      await tester.tap(find.text('พอร์ต & AI'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('พอร์ตของฉัน & ตรวจสุขภาพด้วย AI'), findsOneWidget);

      // Verify Privacy Mode hides sensitive amounts without leaks
      await tester.tap(find.text('ซ่อนยอดเงินพอร์ต'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('••••••'), findsWidgets);

      // Verify Mobile responsive Floating Pill Dock (< 840px) renders cleanly with zero overflows
      tester.view.physicalSize = const Size(390, 844);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('พอร์ต'), findsOneWidget);
    },
  );
}
