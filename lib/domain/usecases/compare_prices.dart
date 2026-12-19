import '../entities/comparison_result.dart';
import '../entities/fuel_type.dart';
import '../entities/price_board.dart';

/// Pure use case that ranks brands for one fuel type.
class ComparePricesUseCase {
  const ComparePricesUseCase();

  ComparisonResult call({
    required PriceBoard board,
    required FuelType fuelType,
  }) {
    final ranked = board.allPrices
        .where((price) => price.fuelType == fuelType)
        .toList()
      ..sort((a, b) {
        final byPrice = a.price.compareTo(b.price);
        if (byPrice != 0) return byPrice;
        return a.brand.index.compareTo(b.brand.index);
      });

    final brandsWithPrice = ranked.map((price) => price.brand).toSet();
    final unavailable = board.providers
        .where((provider) => !brandsWithPrice.contains(provider.brand))
        .toList();

    return ComparisonResult(
      fuelType: fuelType,
      ranked: ranked,
      unavailable: unavailable,
    );
  }
}
