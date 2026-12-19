// ignore_for_file: avoid_print
//
// Live check of the Kapook Gas Price page using the app's own client and
// adapter. Run with:
//
//   dart run tool/live_api_check.dart
//
// This script is a developer tool. It is not part of the app bundle.
import 'package:fuel_tracker_thailand/core/network/dio_factory.dart';
import 'package:fuel_tracker_thailand/data/adapters/kapook_adapter.dart';
import 'package:fuel_tracker_thailand/data/datasources/kapook_api_client.dart';
import 'package:fuel_tracker_thailand/domain/entities/brand.dart';
import 'package:fuel_tracker_thailand/domain/entities/fuel_type.dart';
import 'package:fuel_tracker_thailand/domain/entities/history_query.dart';
import 'package:fuel_tracker_thailand/domain/entities/price_history_point.dart';

Future<void> main() async {
  final now = DateTime.now();
  final adapter = KapookAdapter(KapookApiClient(DioFactory.create()));

  try {
    final results = await adapter.fetchLatest(thai: true, now: now);
    print('Brands: ${results.length}');
    for (final result in results) {
      final brand = result.brand;
      print('=== ${brand.nameEn} (#brand-${brand.kapookSection}) ===');
      if (result.failure != null) {
        print('  Failed: ${result.failure!.message}');
      }
      print(
        '  Prices: ${result.prices.length}'
        '${result.lastUpdated == null ? '' : '  effective ${result.lastUpdated!.toIso8601String()}'}',
      );
      for (final price in result.prices) {
        print(
          '  ${price.fuelType.id.padRight(20)} '
          '${price.price.toStringAsFixed(2).padLeft(6)} THB/L  '
          '(${price.productName})',
        );
      }
    }
  } catch (error) {
    print('Latest prices failed: $error');
  }

  try {
    final points = await adapter.fetchHistory(
      query: const HistoryQuery(
        brand: Brand.ptt,
        fuelType: FuelType.gasohol95,
        period: HistoryPeriod.daily,
      ),
      thai: true,
      now: now,
    );
    print('History (daily, gasohol95): ${points.length} points');
  } catch (error) {
    print('History failed: $error');
  }
}
