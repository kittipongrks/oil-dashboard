import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fuel_tracker_thailand/app.dart';
import 'package:fuel_tracker_thailand/domain/entities/brand.dart';
import 'package:fuel_tracker_thailand/domain/entities/cache_info.dart';
import 'package:fuel_tracker_thailand/domain/entities/fuel_price.dart';
import 'package:fuel_tracker_thailand/domain/entities/fuel_type.dart';
import 'package:fuel_tracker_thailand/domain/entities/history_query.dart';
import 'package:fuel_tracker_thailand/domain/entities/price_board.dart';
import 'package:fuel_tracker_thailand/domain/entities/price_history_point.dart';
import 'package:fuel_tracker_thailand/domain/entities/provider_result.dart';
import 'package:fuel_tracker_thailand/domain/repositories/fuel_price_repository.dart';
import 'package:fuel_tracker_thailand/presentation/providers/app_providers.dart';
import 'package:fuel_tracker_thailand/services/cache_service.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeRepository implements FuelPriceRepository {
  _FakeRepository(this.board);

  final PriceBoard board;

  @override
  Future<PriceBoard> getLatestPrices({
    required bool thai,
    bool forceRefresh = false,
  }) async => board;

  @override
  Future<List<PriceHistoryPoint>> getHistory({
    required HistoryQuery query,
    required bool thai,
  }) async => const [];

  @override
  Future<CacheInfo> getCacheInfo() async {
    return const CacheInfo(hasCache: false, sizeBytes: 0);
  }

  @override
  Future<void> clearCache() async {}
}

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting();
  });

  testWidgets('app switches between English and Thai', (tester) async {
    SharedPreferences.setMockInitialValues({
      CacheService.settingsKey: jsonEncode({
        'localeCode': 'en',
        'favoriteBrands': ['ptt', 'bangchak'],
        'autoRefresh': false,
        'refreshIntervalMinutes': 0,
      }),
    });
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime(2026, 12, 18, 9);
    final board = PriceBoard(
      fetchedAt: now,
      providers: [
        ProviderResult(
          brand: Brand.ptt,
          fetchedAt: now,
          lastUpdated: DateTime(2026, 12, 12, 5),
          prices: [
            FuelPrice(
              brand: Brand.ptt,
              fuelType: FuelType.gasohol95,
              productName: 'Gasohol 95',
              price: 38.19,
              effectiveDate: DateTime(2026, 12, 12, 5),
              fetchedAt: now,
              sourceName: Brand.ptt.sourceName,
              sourceUrl: Brand.ptt.sourceUrl,
            ),
          ],
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        retry: (retryCount, error) => null,
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          fuelPriceRepositoryProvider.overrideWithValue(_FakeRepository(board)),
        ],
        child: const FuelTrackerApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Fuel Prices'), findsOneWidget);
    expect(find.text('฿38.19'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Language'), findsOneWidget);

    await tester.tap(find.text('ไทย'));
    await tester.pumpAndSettle();

    expect(find.text('ตั้งค่า'), findsWidgets);
    expect(find.text('ภาพรวม'), findsOneWidget);
    expect(find.text('ภาษา'), findsOneWidget);

    // The saved settings were persisted.
    final saved = CacheService(prefs).loadSettings();
    expect(saved?.localeCode, 'th');
  });
}
