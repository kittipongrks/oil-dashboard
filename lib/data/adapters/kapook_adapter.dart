import '../../core/error/app_exception.dart';
import '../../domain/entities/brand.dart';
import '../../domain/entities/fuel_price.dart';
import '../../domain/entities/fuel_type.dart';
import '../../domain/entities/history_query.dart';
import '../../domain/entities/price_history_point.dart';
import '../../domain/entities/provider_result.dart';
import '../datasources/kapook_api_client.dart';
import '../parsers/kapook_parser.dart';
import 'fuel_price_provider.dart';
import 'product_mapper.dart';

/// Adapter for the Kapook Gas Price page.
///
/// One request returns every brand section on the page. The page shows only
/// the latest update date and current prices, so history requests return an
/// empty list. No values are generated.
class KapookAdapter implements FuelPriceProvider {
  KapookAdapter(this._client);

  final KapookApiClient _client;

  @override
  List<Brand> get brands => Brand.values;

  @override
  Future<List<ProviderResult>> fetchLatest({
    required bool thai,
    required DateTime now,
  }) async {
    final html = await _client.fetchGasPricePage();
    final snapshot = KapookParser.parse(html);

    final effectiveDate =
        snapshot.priceDate ?? DateTime(now.year, now.month, now.day);

    final results = <ProviderResult>[];
    var total = 0;

    for (final brand in Brand.values) {
      final items = snapshot.itemsByBrand[brand] ?? const <KapookFuelItem>[];
      final prices = <FuelPrice>[];
      final seen = <FuelType>{};

      for (final item in items) {
        final fuelType = ProductMapper.map(item.product);
        if (fuelType == null || !seen.add(fuelType)) continue;
        prices.add(
          FuelPrice(
            brand: brand,
            fuelType: fuelType,
            productName: item.product,
            price: item.price,
            effectiveDate: effectiveDate,
            fetchedAt: now,
            sourceName: brand.sourceName,
            sourceUrl: brand.sourceUrl,
          ),
        );
      }

      total += prices.length;
      results.add(
        ProviderResult(
          brand: brand,
          prices: prices,
          lastUpdated: prices.isEmpty ? null : effectiveDate,
          fetchedAt: now,
        ),
      );
    }

    if (total == 0) {
      throw const ParseException(
        'Kapook page has no recognizable fuel prices.',
      );
    }
    return results;
  }

  @override
  Future<List<PriceHistoryPoint>> fetchHistory({
    required HistoryQuery query,
    required bool thai,
    required DateTime now,
  }) async {
    return const [];
  }
}
