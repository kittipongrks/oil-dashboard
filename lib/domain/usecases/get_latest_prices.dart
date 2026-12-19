import '../entities/price_board.dart';
import '../repositories/fuel_price_repository.dart';

/// Loads the latest price board.
class GetLatestPricesUseCase {
  const GetLatestPricesUseCase(this._repository);

  final FuelPriceRepository _repository;

  Future<PriceBoard> call({required bool thai, bool forceRefresh = false}) {
    return _repository.getLatestPrices(thai: thai, forceRefresh: forceRefresh);
  }
}
