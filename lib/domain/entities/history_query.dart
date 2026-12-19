import 'brand.dart';
import 'fuel_type.dart';
import 'price_history_point.dart';

/// Input for a history request.
class HistoryQuery {
  const HistoryQuery({
    required this.brand,
    required this.fuelType,
    required this.period,
  });

  final Brand brand;
  final FuelType fuelType;
  final HistoryPeriod period;

  @override
  bool operator ==(Object other) {
    return other is HistoryQuery &&
        other.brand == brand &&
        other.fuelType == fuelType &&
        other.period == period;
  }

  @override
  int get hashCode => Object.hash(brand, fuelType, period);

  @override
  String toString() => 'HistoryQuery(${brand.id}, ${fuelType.id}, ${period.name})';
}
