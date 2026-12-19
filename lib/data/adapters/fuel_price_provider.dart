import '../../domain/entities/brand.dart';
import '../../domain/entities/history_query.dart';
import '../../domain/entities/price_history_point.dart';
import '../../domain/entities/provider_result.dart';

/// Adapter contract implemented by every price source.
///
/// One source can cover several brands (Kapook lists all brands on one page).
/// Adding a new source means adding one adapter and registering it in the
/// dependency injection graph. Existing code stays unchanged.
abstract interface class FuelPriceProvider {
  /// Brands covered by this source.
  List<Brand> get brands;

  /// Loads the latest retail prices for every covered brand, one result per
  /// brand.
  Future<List<ProviderResult>> fetchLatest({
    required bool thai,
    required DateTime now,
  });

  /// Loads real historical points. Returns an empty list when the source does
  /// not publish history for the requested period.
  Future<List<PriceHistoryPoint>> fetchHistory({
    required HistoryQuery query,
    required bool thai,
    required DateTime now,
  });
}
