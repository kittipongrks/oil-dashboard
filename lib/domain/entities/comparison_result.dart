import 'fuel_price.dart';
import 'fuel_type.dart';
import 'provider_result.dart';

/// Ranked comparison for one fuel type.
class ComparisonResult {
  const ComparisonResult({
    required this.fuelType,
    required this.ranked,
    required this.unavailable,
  });

  final FuelType fuelType;

  /// Prices sorted from cheapest to most expensive.
  final List<FuelPrice> ranked;

  /// Providers that have no price for [fuelType].
  final List<ProviderResult> unavailable;

  double? get cheapestPrice => ranked.isEmpty ? null : ranked.first.price;

  double? get highestPrice => ranked.isEmpty ? null : ranked.last.price;

  /// Difference between [price] and the cheapest price, rounded to 2 decimals.
  double differenceFromCheapest(FuelPrice price) {
    final cheapest = cheapestPrice;
    if (cheapest == null) return 0;
    return ((price.price - cheapest) * 100).round() / 100;
  }
}
