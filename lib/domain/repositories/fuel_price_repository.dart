import '../entities/cache_info.dart';
import '../entities/history_query.dart';
import '../entities/price_board.dart';
import '../entities/price_history_point.dart';

/// Contract for loading fuel prices and history.
abstract interface class FuelPriceRepository {
  /// Loads the latest prices from every provider.
  ///
  /// When every provider fails, the repository falls back to the local cache.
  /// If there is no cache, it throws `AllProvidersUnavailableException`.
  Future<PriceBoard> getLatestPrices({
    required bool thai,
    bool forceRefresh = false,
  });

  /// Loads real historical points for one brand and fuel type.
  Future<List<PriceHistoryPoint>> getHistory({
    required HistoryQuery query,
    required bool thai,
  });

  Future<CacheInfo> getCacheInfo();

  Future<void> clearCache();
}
