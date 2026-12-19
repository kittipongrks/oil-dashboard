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
import 'package:fuel_tracker_thailand/presentation/screens/dashboard_screen.dart';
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
        prices: [_price(Brand.ptt, 38.19, previous: 38.00)],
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

  testWidgets('dashboard shows prices, movement, cheapest and unavailable', (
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
    expect(find.text('Cheapest'), findsOneWidget);
    expect(find.text('+0.19 THB/L'), findsOneWidget);
    expect(find.text('View all providers (2)'), findsOneWidget);

    // Cheapest brand is listed before the more expensive one.
    final bangchakY = tester.getTopLeft(find.text('Bangchak').first).dy;
    final pttY = tester.getTopLeft(find.text('PTT').first).dy;
    expect(bangchakY, lessThan(pttY));

    // Brand status cards are below the fold in the lazy list.
    await tester.drag(find.byType(RefreshIndicator), const Offset(0, -700));
    await tester.pumpAndSettle();

    expect(find.text('Brand status'), findsOneWidget);
    expect(find.text('Live'), findsWidgets);
    expect(find.text('Unavailable'), findsOneWidget);
    expect(find.textContaining('Kapook Gas Price'), findsWidgets);
  });

  testWidgets('view all providers opens the full brand sheet', (tester) async {
    final prefs = await _preferences();
    await tester.pumpWidget(
      _wrap(
        child: const DashboardScreen(),
        repository: FakeFuelPriceRepository(board: _board()),
        preferences: prefs,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('View all providers (2)'));
    await tester.pumpAndSettle();

    expect(find.text('Gasohol 95 · All providers'), findsOneWidget);
    expect(find.text('Not offered by this brand'), findsWidgets);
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
}
