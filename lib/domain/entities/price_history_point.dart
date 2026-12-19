import 'brand.dart';
import 'fuel_type.dart';

/// One real historical price point from a provider.
class PriceHistoryPoint {
  const PriceHistoryPoint({
    required this.date,
    required this.price,
    required this.brand,
    required this.fuelType,
    required this.period,
    required this.productName,
  });

  final DateTime date;
  final double price;
  final Brand brand;
  final FuelType fuelType;
  final HistoryPeriod period;
  final String productName;
}

/// History granularity supported by the history screen.
enum HistoryPeriod { daily, monthly }
