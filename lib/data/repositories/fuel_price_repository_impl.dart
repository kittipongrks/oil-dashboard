import '../../core/error/app_exception.dart';
import '../../core/error/failure.dart';
import '../../domain/entities/cache_info.dart';
import '../../domain/entities/history_query.dart';
import '../../domain/entities/price_board.dart';
import '../../domain/entities/price_history_point.dart';
import '../../domain/entities/provider_result.dart';
import '../../domain/repositories/fuel_price_repository.dart';
import '../../services/cache_service.dart';
import '../adapters/fuel_price_provider.dart';

/// Loads prices from every registered source, normalizes the results into one
/// result per brand and keeps a small latest-price cache in SharedPreferences.
class FuelPriceRepositoryImpl implements FuelPriceRepository {
  FuelPriceRepositoryImpl({
    required this.providers,
    required this.cache,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final List<FuelPriceProvider> providers;
  final CacheService cache;
  final DateTime Function() _clock;

  @override
  Future<PriceBoard> getLatestPrices({
    required bool thai,
    bool forceRefresh = false,
  }) async {
    final now = _clock();
    final groups = await Future.wait(
      providers.map((provider) => _loadProvider(provider, thai, now)),
    );
    final results = <ProviderResult>[for (final group in groups) ...group];
    final board = PriceBoard(providers: results, fetchedAt: now);

    if (board.hasData) {
      await cache.saveBoard(board);
      return board;
    }

    // Every source failed. Fall back to the last saved board, if any.
    final cached = cache.loadBoard();
    if (cached != null && cached.hasData) {
      return cached.asCached();
    }
    throw const AllProvidersUnavailableException(
      'All sources failed and no cached prices are available.',
    );
  }

  Future<List<ProviderResult>> _loadProvider(
    FuelPriceProvider provider,
    bool thai,
    DateTime now,
  ) async {
    try {
      return await provider.fetchLatest(thai: thai, now: now);
    } catch (error) {
      final failure = Failure.fromException(error);
      return [
        for (final brand in provider.brands)
          ProviderResult(
            brand: brand,
            prices: const [],
            fetchedAt: now,
            failure: failure,
          ),
      ];
    }
  }

  @override
  Future<List<PriceHistoryPoint>> getHistory({
    required HistoryQuery query,
    required bool thai,
  }) async {
    for (final provider in providers) {
      if (provider.brands.contains(query.brand)) {
        return provider.fetchHistory(
          query: query,
          thai: thai,
          now: _clock(),
        );
      }
    }
    throw AppException('No price source registered for ${query.brand.id}.');
  }

  @override
  Future<CacheInfo> getCacheInfo() async => cache.getCacheInfo();

  @override
  Future<void> clearCache() => cache.clearBoard();
}
