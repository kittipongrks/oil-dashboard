import '../entities/history_query.dart';
import '../entities/price_history_point.dart';
import '../repositories/fuel_price_repository.dart';

/// Loads real historical price points for one brand and fuel type.
class GetPriceHistoryUseCase {
  const GetPriceHistoryUseCase(this._repository);

  final FuelPriceRepository _repository;

  Future<List<PriceHistoryPoint>> call({
    required HistoryQuery query,
    required bool thai,
  }) {
    return _repository.getHistory(query: query, thai: thai);
  }
}
