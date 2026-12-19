import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fuel_tracker_thailand/core/error/app_exception.dart';
import 'package:fuel_tracker_thailand/core/error/failure.dart';
import 'package:fuel_tracker_thailand/core/localization/app_localizations.dart';
import 'package:fuel_tracker_thailand/core/theme/app_theme.dart';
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
import 'package:fuel_tracker_thailand/presentation/screens/comparison_screen.dart';
import 'package:fuel_tracker_thailand/presentation/screens/dashboard_screen.dart';
import 'package:fuel_tracker_thailand/presentation/screens/history_screen.dart';
import 'package:fuel_tracker_thailand/services/cache_service.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeFuelPriceRepository implements FuelPriceRepository {
  FakeFuelPriceRepository({
    this.board,
    this.error,
    this.history = const [],
  });

  PriceBoard? board;
  Object? error;
  List<PriceHistoryPoint> history;

  @override
  Future<PriceBoard> getLatestPrices({
    required bool thai,
    bool forceRefresh = false,
  }) async {
    if (error != null) throw error!;
    return board!;
  }

  @override
  Future<List<PriceHistoryPoint>> getHistory({
    required HistoryQuery query,
    required bool thai,
  }) async {
    if (error != null) throw error!;
    return history;
  }

  @override
  Future<CacheInfo> getCacheInfo() async {
    return const CacheInfo(hasCache: false, sizeBytes: 0);
  }

  @override
  Future<void> clearCache() async {}
}

FuelPrice _price(Brand brand, double value, {double? previous}) {
  return FuelPrice(
    brand: brand,
    fuelType: FuelType.gasohol95,
    productName: '${brand.id} gasohol 95',
    price: value,
    previousPrice: previous,
    effectiveDate: DateTime(2026, 12, 12, 5),
    fetchedAt: DateTime(2026, 12, 18, 9),
    sourceName: brand.sourceName,
    sourceUrl: brand.sourceUrl,
  );
}

PriceBoard _board() {
  final now = DateTime(2026, 12, 18, 9);
  return PriceBoard(
    fetchedAt: now,
    providers: [
      ProviderResult(
        brand: Brand.ptt,
        fetchedAt: now,
        lastUpdated: DateTime(2026, 12, 12, 5),
        prices: [_price(Brand.ptt, 38.19)],
      ),
      ProviderResult(
        brand: Brand.bangchak,
        fetchedAt: now,
        lastUpdated: DateTime(2026, 12, 11, 20, 30),
        prices: [_price(Brand.bangchak, 37.50, previous: 37.50)],
      ),
      ProviderResult(
        brand: Brand.shell,
        fetchedAt: now,
        prices: const [],
        failure: const Failure(type: FailureType.network, message: 'offline'),
      ),
    ],
  );
}

Future<SharedPreferences> _preferences() async {
  SharedPreferences.setMockInitialValues({
    CacheService.settingsKey: jsonEncode({
      'localeCode': 'en',
      'favoriteBrands': ['ptt', 'bangchak', 'shell'],
      'autoRefresh': false,
      'refreshIntervalMinutes': 0,
    }),
  });
  return SharedPreferences.getInstance();
}

Widget _wrap({
  required Widget child,
  required FakeFuelPriceRepository repository,
  required SharedPreferences preferences,
}) {
  return ProviderScope(
    retry: (retryCount, error) => null,
    overrides: [
      sharedPreferencesProvider.overrideWithValue(preferences),
      fuelPriceRepositoryProvider.overrideWithValue(repository),
    ],
    child: MaterialApp(
      theme: AppTheme.dark(),
      locale: const Locale('en'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: child,
    ),
  );
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('dashboard shows prices, sources and unavailable providers', (
    tester,
  ) async {
    final prefs = await _preferences();
    await tester.pumpWidget(
      _wrap(
        child: const DashboardScreen(),
        repository: FakeFuelPriceRepository(board: _board()),
        preferences: prefs,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Fuel Prices'), findsOneWidget);
    expect(find.text('Gasohol 95'), findsWidgets);
    expect(find.text('฿38.19'), findsOneWidget);
    expect(find.text('฿37.50'), findsOneWidget);
    expect(find.text('PTT'), findsWidgets);
    expect(find.text('Bangchak'), findsWidgets);

    // Brand status cards are below the fold in the lazy list.
    await tester.drag(find.byType(RefreshIndicator), const Offset(0, -700));
    await tester.pumpAndSettle();

    expect(find.text('Brand status'), findsOneWidget);
    expect(find.text('Live'), findsNWidgets(2));
    expect(find.text('Unavailable'), findsOneWidget);
    expect(find.textContaining('Kapook Gas Price'), findsWidgets);
  });

  testWidgets('dashboard shows an error state and retries', (tester) async {
    final prefs = await _preferences();
    final repository = FakeFuelPriceRepository(
      error: const AllProvidersUnavailableException('offline'),
    );
    await tester.pumpWidget(
      _wrap(
        child: const DashboardScreen(),
        repository: repository,
        preferences: prefs,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Cannot load prices'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);

    repository.error = null;
    repository.board = _board();
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('฿38.19'), findsOneWidget);
    expect(find.text('Cannot load prices'), findsNothing);
  });

  testWidgets('comparison sorts brands cheapest first and lists unavailable', (
    tester,
  ) async {
    final prefs = await _preferences();
    await tester.pumpWidget(
      _wrap(
        child: const ComparisonScreen(),
        repository: FakeFuelPriceRepository(board: _board()),
        preferences: prefs,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Brand Comparison'), findsOneWidget);
    expect(find.text('Cheapest'), findsWidgets);
    expect(find.text('+0.69 vs cheapest'), findsOneWidget);

    final bangchakY = tester.getTopLeft(find.text('Bangchak').first).dy;
    final pttY = tester.getTopLeft(find.text('PTT').first).dy;
    expect(bangchakY, lessThan(pttY));

    expect(find.text('Unavailable brands'), findsOneWidget);
    expect(find.textContaining('No internet connection'), findsOneWidget);
  });

  testWidgets('comparison marks a provider that does not sell the fuel', (
    tester,
  ) async {
    final prefs = await _preferences();
    final now = DateTime(2026, 12, 18, 9);
    final board = PriceBoard(
      fetchedAt: now,
      providers: [
        ProviderResult(
          brand: Brand.ptt,
          fetchedAt: now,
          prices: [_price(Brand.ptt, 38.19)],
        ),
        ProviderResult(
          brand: Brand.shell,
          fetchedAt: now,
          prices: [
            FuelPrice(
              brand: Brand.shell,
              fuelType: FuelType.gasoline95,
              productName: 'เบนซิน 95',
              price: 47.68,
              effectiveDate: DateTime(2026, 12, 19),
              fetchedAt: now,
              sourceName: Brand.shell.sourceName,
              sourceUrl: Brand.shell.sourceUrl,
            ),
          ],
        ),
      ],
    );
    await tester.pumpWidget(
      _wrap(
        child: const ComparisonScreen(),
        repository: FakeFuelPriceRepository(board: board),
        preferences: prefs,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Not offered by this brand'), findsOneWidget);
  });

  testWidgets('history shows chart statistics for real points', (tester) async {
    final prefs = await _preferences();
    final repository = FakeFuelPriceRepository(
      board: _board(),
      history: [
        PriceHistoryPoint(
          date: DateTime(2026, 12, 1),
          price: 38.00,
          brand: Brand.ptt,
          fuelType: FuelType.gasohol95,
          period: HistoryPeriod.daily,
          productName: 'Gasohol 95',
        ),
        PriceHistoryPoint(
          date: DateTime(2026, 12, 5),
          price: 38.40,
          brand: Brand.ptt,
          fuelType: FuelType.gasohol95,
          period: HistoryPeriod.daily,
          productName: 'Gasohol 95',
        ),
        PriceHistoryPoint(
          date: DateTime(2026, 12, 12),
          price: 38.19,
          brand: Brand.ptt,
          fuelType: FuelType.gasohol95,
          period: HistoryPeriod.daily,
          productName: 'Gasohol 95',
        ),
      ],
    );
    await tester.pumpWidget(
      _wrap(
        child: const HistoryScreen(),
        repository: repository,
        preferences: prefs,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Price History'), findsOneWidget);
    expect(find.text('Lowest'), findsOneWidget);
    expect(find.text('Average'), findsOneWidget);
    expect(find.text('Highest'), findsOneWidget);
    expect(find.text('฿38.00'), findsOneWidget);
    expect(find.text('฿38.40'), findsOneWidget);
    expect(find.textContaining('Data points: 3'), findsOneWidget);
  });

  testWidgets('history shows an empty state when the provider has no data', (
    tester,
  ) async {
    final prefs = await _preferences();
    await tester.pumpWidget(
      _wrap(
        child: const HistoryScreen(),
        repository: FakeFuelPriceRepository(board: _board(), history: const []),
        preferences: prefs,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No history available'), findsOneWidget);
    expect(
      find.text('Kapook shows the latest prices only, so there is no past data to show.'),
      findsOneWidget,
    );
  });
}
