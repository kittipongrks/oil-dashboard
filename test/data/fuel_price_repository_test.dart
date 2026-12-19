import 'package:flutter_test/flutter_test.dart';
import 'package:fuel_tracker_thailand/core/error/app_exception.dart';
import 'package:fuel_tracker_thailand/core/error/failure.dart';
import 'package:fuel_tracker_thailand/data/adapters/fuel_price_provider.dart';
import 'package:fuel_tracker_thailand/data/repositories/fuel_price_repository_impl.dart';
import 'package:fuel_tracker_thailand/domain/entities/brand.dart';
import 'package:fuel_tracker_thailand/domain/entities/fuel_price.dart';
import 'package:fuel_tracker_thailand/domain/entities/fuel_type.dart';
import 'package:fuel_tracker_thailand/domain/entities/history_query.dart';
import 'package:fuel_tracker_thailand/domain/entities/price_history_point.dart';
import 'package:fuel_tracker_thailand/domain/entities/provider_result.dart';
import 'package:fuel_tracker_thailand/services/cache_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeProvider implements FuelPriceProvider {
  FakeProvider({
    required this.brands,
    this.results = const [],
    this.history = const [],
    this.error,
  });

  @override
  final List<Brand> brands;
  final List<ProviderResult> results;
  final List<PriceHistoryPoint> history;
  final Object? error;

  @override
  Future<List<ProviderResult>> fetchLatest({
    required bool thai,
    required DateTime now,
  }) async {
    if (error != null) throw error!;
    return results;
  }

  @override
  Future<List<PriceHistoryPoint>> fetchHistory({
    required HistoryQuery query,
    required bool thai,
    required DateTime now,
  }) async {
    if (error != null) throw error!;
    return history;
  }
}

FuelPrice _price({
  required Brand brand,
  FuelType fuelType = FuelType.gasohol95,
  required double price,
  required DateTime effectiveDate,
  DateTime? fetchedAt,
}) {
  return FuelPrice(
    brand: brand,
    fuelType: fuelType,
    productName: '${brand.id} ${fuelType.id}',
    price: price,
    effectiveDate: effectiveDate,
    fetchedAt: fetchedAt ?? effectiveDate,
    sourceName: brand.sourceName,
    sourceUrl: brand.sourceUrl,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late CacheService cache;
  final now = DateTime(2026, 12, 19, 9);
  final effective = DateTime(2026, 12, 19);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    cache = CacheService(prefs);
  });

  group('FuelPriceRepositoryImpl.getLatestPrices', () {
    test('merges sources, records failures and saves the board to cache', () async {
      final repository = FuelPriceRepositoryImpl(
        providers: [
          FakeProvider(
            brands: [Brand.ptt, Brand.bangchak],
            results: [
              ProviderResult(
                brand: Brand.ptt,
                fetchedAt: now,
                lastUpdated: effective,
                prices: [
                  _price(
                    brand: Brand.ptt,
                    price: 38.19,
                    effectiveDate: effective,
                  ),
                ],
              ),
              ProviderResult(
                brand: Brand.bangchak,
                fetchedAt: now,
                prices: const [],
              ),
            ],
          ),
          FakeProvider(
            brands: [Brand.shell],
            error: const NetworkException('offline'),
          ),
        ],
        cache: cache,
        clock: () => now,
      );

      final board = await repository.getLatestPrices(thai: false);

      expect(board.hasData, isTrue);
      expect(board.fromCache, isFalse);
      expect(board.providers, hasLength(3));
      expect(board.availableProviders.map((p) => p.brand), [Brand.ptt]);
      expect(board.lastUpdated, effective);
      expect(board.fetchedAt, now);

      final shell = board.providers.firstWhere(
        (p) => p.brand == Brand.shell,
      );
      expect(shell.isAvailable, isFalse);
      expect(shell.failure, isNotNull);
      expect(shell.failure!.type, FailureType.network);

      // Latest-price cache is saved for offline fallback.
      final saved = cache.loadBoard();
      expect(saved, isNotNull);
      expect(saved!.allPrices.single.price, 38.19);
      expect(cache.getCacheInfo().hasCache, isTrue);
      expect(cache.getCacheInfo().savedAt, now);
    });

    test('falls back to the cached board when every source fails', () async {
      final online = FuelPriceRepositoryImpl(
        providers: [
          FakeProvider(
            brands: [Brand.ptt],
            results: [
              ProviderResult(
                brand: Brand.ptt,
                fetchedAt: now,
                lastUpdated: effective,
                prices: [
                  _price(
                    brand: Brand.ptt,
                    price: 38.19,
                    effectiveDate: effective,
                  ),
                ],
              ),
            ],
          ),
        ],
        cache: cache,
        clock: () => now,
      );
      await online.getLatestPrices(thai: false);

      final offline = FuelPriceRepositoryImpl(
        providers: [
          FakeProvider(
            brands: Brand.values,
            error: const RequestTimeoutException('timeout'),
          ),
        ],
        cache: cache,
        clock: () => DateTime(2026, 12, 19, 10),
      );

      final board = await offline.getLatestPrices(
        thai: false,
        forceRefresh: true,
      );

      expect(board.fromCache, isTrue);
      expect(board.hasData, isTrue);
      expect(board.allPrices.single.price, 38.19);
      expect(board.allPrices.single.brand, Brand.ptt);
      expect(board.providers.every((p) => p.fromCache), isTrue);
    });

    test('throws when every source fails and no cache exists', () async {
      final repository = FuelPriceRepositoryImpl(
        providers: [
          FakeProvider(
            brands: Brand.values,
            error: const NetworkException('offline'),
          ),
        ],
        cache: cache,
        clock: () => now,
      );

      await expectLater(
        repository.getLatestPrices(thai: false),
        throwsA(isA<AllProvidersUnavailableException>()),
      );
    });
  });

  group('FuelPriceRepositoryImpl history and cache', () {
    test('routes history requests to a source that covers the brand', () async {
      final point = PriceHistoryPoint(
        date: DateTime(2026, 12, 19),
        price: 38.19,
        brand: Brand.ptt,
        fuelType: FuelType.gasohol95,
        period: HistoryPeriod.daily,
        productName: 'แก๊สโซฮอล์ 95',
      );
      final repository = FuelPriceRepositoryImpl(
        providers: [
          FakeProvider(brands: [Brand.ptt], history: [point]),
        ],
        cache: cache,
        clock: () => now,
      );

      final result = await repository.getHistory(
        query: const HistoryQuery(
          brand: Brand.ptt,
          fuelType: FuelType.gasohol95,
          period: HistoryPeriod.daily,
        ),
        thai: false,
      );

      expect(result, [point]);

      await expectLater(
        repository.getHistory(
          query: const HistoryQuery(
            brand: Brand.shell,
            fuelType: FuelType.gasohol95,
            period: HistoryPeriod.daily,
          ),
          thai: false,
        ),
        throwsA(isA<AppException>()),
      );
    });

    test('clearCache removes the saved board', () async {
      final repository = FuelPriceRepositoryImpl(
        providers: [
          FakeProvider(
            brands: [Brand.ptt],
            results: [
              ProviderResult(
                brand: Brand.ptt,
                fetchedAt: now,
                prices: [
                  _price(
                    brand: Brand.ptt,
                    price: 38.19,
                    effectiveDate: effective,
                  ),
                ],
              ),
            ],
          ),
        ],
        cache: cache,
        clock: () => now,
      );
      await repository.getLatestPrices(thai: false);
      expect((await repository.getCacheInfo()).hasCache, isTrue);

      await repository.clearCache();

      expect((await repository.getCacheInfo()).hasCache, isFalse);
      expect(cache.loadBoard(), isNull);
    });
  });
}
