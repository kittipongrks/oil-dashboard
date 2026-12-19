import 'package:flutter_test/flutter_test.dart';
import 'package:fuel_tracker_thailand/core/error/failure.dart';
import 'package:fuel_tracker_thailand/domain/entities/brand.dart';
import 'package:fuel_tracker_thailand/domain/entities/fuel_price.dart';
import 'package:fuel_tracker_thailand/domain/entities/fuel_type.dart';
import 'package:fuel_tracker_thailand/domain/entities/price_board.dart';
import 'package:fuel_tracker_thailand/domain/entities/provider_result.dart';
import 'package:fuel_tracker_thailand/domain/usecases/compare_prices.dart';

FuelPrice _price(Brand brand, FuelType type, double value) {
  return FuelPrice(
    brand: brand,
    fuelType: type,
    productName: '${brand.id} ${type.id}',
    price: value,
    effectiveDate: DateTime(2026, 12, 19),
    fetchedAt: DateTime(2026, 12, 19, 9),
    sourceName: brand.sourceName,
    sourceUrl: brand.sourceUrl,
  );
}

void main() {
  const useCase = ComparePricesUseCase();
  final now = DateTime(2026, 12, 19, 9);

  PriceBoard board() {
    return PriceBoard(
      fetchedAt: now,
      providers: [
        ProviderResult(
          brand: Brand.ptt,
          fetchedAt: now,
          prices: [
            _price(Brand.ptt, FuelType.gasohol95, 38.19),
            _price(Brand.ptt, FuelType.diesel, 38.64),
          ],
        ),
        ProviderResult(
          brand: Brand.bangchak,
          fetchedAt: now,
          prices: [
            _price(Brand.bangchak, FuelType.gasohol95, 37.50),
          ],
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

  test('ranks prices from cheapest to most expensive', () {
    final result = useCase(board: board(), fuelType: FuelType.gasohol95);

    expect(result.ranked.map((price) => price.brand), [
      Brand.bangchak,
      Brand.ptt,
    ]);
    expect(result.cheapestPrice, 37.50);
    expect(result.highestPrice, 38.19);
  });

  test('computes the difference from the cheapest price', () {
    final result = useCase(board: board(), fuelType: FuelType.gasohol95);
    final ptt = result.ranked.firstWhere((price) => price.brand == Brand.ptt);

    expect(result.differenceFromCheapest(result.ranked.first), 0);
    expect(result.differenceFromCheapest(ptt), 0.69);
  });

  test('lists brands without data for the selected fuel', () {
    final result = useCase(board: board(), fuelType: FuelType.gasohol95);

    expect(result.unavailable.map((provider) => provider.brand), [Brand.shell]);
    expect(result.unavailable.single.failure, isNotNull);
  });

  test('only includes prices for the selected fuel type', () {
    final result = useCase(board: board(), fuelType: FuelType.diesel);

    expect(result.ranked, hasLength(1));
    expect(result.ranked.single.brand, Brand.ptt);
    expect(result.unavailable.map((provider) => provider.brand), [
      Brand.bangchak,
      Brand.shell,
    ]);
  });

  test('sorts equal prices by brand order', () {
    final tied = PriceBoard(
      fetchedAt: now,
      providers: [
        ProviderResult(
          brand: Brand.ptt,
          fetchedAt: now,
          prices: [_price(Brand.ptt, FuelType.gasohol95, 38.19)],
        ),
        ProviderResult(
          brand: Brand.bangchak,
          fetchedAt: now,
          prices: [_price(Brand.bangchak, FuelType.gasohol95, 38.19)],
        ),
      ],
    );

    final result = useCase(board: tied, fuelType: FuelType.gasohol95);

    expect(result.ranked.map((price) => price.brand), [
      Brand.ptt,
      Brand.bangchak,
    ]);
  });
}
