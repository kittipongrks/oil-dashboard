import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fuel_tracker_thailand/core/constants/api_endpoints.dart';
import 'package:fuel_tracker_thailand/core/error/app_exception.dart';
import 'package:fuel_tracker_thailand/data/adapters/kapook_adapter.dart';
import 'package:fuel_tracker_thailand/data/datasources/kapook_api_client.dart';
import 'package:fuel_tracker_thailand/domain/entities/brand.dart';
import 'package:fuel_tracker_thailand/domain/entities/fuel_type.dart';
import 'package:fuel_tracker_thailand/domain/entities/history_query.dart';
import 'package:fuel_tracker_thailand/domain/entities/price_history_point.dart';

import '../helpers/fake_http_adapter.dart';
import '../helpers/fixtures.dart';

Dio _dioWith(FakeHttpClientAdapter adapter) {
  return Dio()..httpClientAdapter = adapter;
}

void main() {
  group('KapookAdapter (real page fixture through KapookApiClient)', () {
    test('downloads the page once and returns one result per brand', () async {
      final http = FakeHttpClientAdapter(
        (options) => htmlBody(readFixture('kapook_gasprice_th.html')),
      );
      final adapter = KapookAdapter(KapookApiClient(_dioWith(http)));
      final now = DateTime(2026, 12, 20, 9);

      final results = await adapter.fetchLatest(thai: true, now: now);

      expect(http.requests, hasLength(1));
      expect(
        http.requests.single.uri.toString(),
        ApiEndpoints.kapookGasPrice,
      );
      expect(http.requests.single.method, 'GET');

      expect(results, hasLength(Brand.values.length));
      expect(results.map((result) => result.brand), Brand.values);
      expect(results.every((result) => result.isAvailable), isTrue);
      expect(adapter.brands, Brand.values);

      final ptt = results.firstWhere((result) => result.brand == Brand.ptt);
      expect(ptt.prices, hasLength(11));
      expect(ptt.lastUpdated, DateTime(2026, 12, 19));
      expect(ptt.failure, isNull);

      final gasohol95 = ptt.prices.firstWhere(
        (price) => price.fuelType == FuelType.gasohol95,
      );
      expect(gasohol95.productName, 'แก๊สโซฮอล์ 95');
      expect(gasohol95.price, 38.19);
      expect(gasohol95.effectiveDate, DateTime(2026, 12, 19));
      expect(gasohol95.fetchedAt, now);
      expect(gasohol95.sourceName, 'Kapook Gas Price');
      expect(gasohol95.sourceUrl, 'https://gasprice.kapook.com/#brand-ptt');

      final premiumGasohol99 = ptt.prices.firstWhere(
        (price) => price.fuelType == FuelType.premiumGasohol99,
      );
      expect(premiumGasohol99.price, 49.05);

      final ngv = ptt.prices.firstWhere((price) => price.fuelType == FuelType.ngv);
      expect(ngv.price, 16.69);
      expect(ngv.productName, 'แก๊ส NGV');

      final shell = results.firstWhere((result) => result.brand == Brand.shell);
      expect(shell.prices, hasLength(7));
      final shellPremium = shell.prices.firstWhere(
        (price) => price.fuelType == FuelType.premiumDiesel,
      );
      expect(shellPremium.productName, 'เชลล์ วี-เพาเวอร์ ดีเซล');
      expect(shellPremium.price, 51.84);
      expect(shellPremium.sourceUrl, 'https://gasprice.kapook.com/#brand-shell');

      final bangchak = results.firstWhere(
        (result) => result.brand == Brand.bangchak,
      );
      expect(bangchak.prices, hasLength(8));
      final premium = bangchak.prices.firstWhere(
        (price) => price.fuelType == FuelType.premiumGasoline,
      );
      expect(premium.productName, 'ไฮ พรีเมียม 98 พลัส');
      expect(premium.price, 48.55);

      final irpc = results.firstWhere((result) => result.brand == Brand.irpc);
      expect(irpc.prices, hasLength(3));
    });

    test('history is empty and makes no request', () async {
      final http = FakeHttpClientAdapter(
        (options) => htmlBody(readFixture('kapook_gasprice_th.html')),
      );
      final adapter = KapookAdapter(KapookApiClient(_dioWith(http)));

      final points = await adapter.fetchHistory(
        query: const HistoryQuery(
          brand: Brand.ptt,
          fuelType: FuelType.gasohol95,
          period: HistoryPeriod.daily,
        ),
        thai: true,
        now: DateTime(2026, 12, 20, 9),
      );
      final monthly = await adapter.fetchHistory(
        query: const HistoryQuery(
          brand: Brand.bangchak,
          fuelType: FuelType.diesel,
          period: HistoryPeriod.monthly,
        ),
        thai: false,
        now: DateTime(2026, 12, 20, 9),
      );

      expect(points, isEmpty);
      expect(monthly, isEmpty);
      expect(http.requests, isEmpty);
    });

    test('uses the request day when the page has no date heading', () async {
      const html = '''
<html><body>
  <section id="brand-ptt"><ul>
    <li>
      <div class="min-w-0 flex-1"><p class="truncate">แก๊สโซฮอล์ 95</p></div>
      <div class="shrink-0 text-right"><p class="text-xl">38.19</p></div>
    </li>
  </ul></section>
</body></html>
''';
      final http = FakeHttpClientAdapter((options) => htmlBody(html));
      final adapter = KapookAdapter(KapookApiClient(_dioWith(http)));
      final now = DateTime(2026, 12, 20, 9, 30);

      final results = await adapter.fetchLatest(thai: true, now: now);

      expect(results, hasLength(Brand.values.length));
      final ptt = results.firstWhere((result) => result.brand == Brand.ptt);
      expect(ptt.prices.single.effectiveDate, DateTime(2026, 12, 20));
      expect(ptt.lastUpdated, DateTime(2026, 12, 20));

      final others = results.where((result) => result.brand != Brand.ptt);
      expect(others.every((result) => result.prices.isEmpty), isTrue);
      expect(others.every((result) => result.lastUpdated == null), isTrue);
    });

    test('throws ParseException when the page has no recognizable prices', () async {
      final http = FakeHttpClientAdapter(
        (options) => htmlBody(
          '<html><body><h2 class="text-lg">อัปเดตราคาน้ำมันล่าสุด 19 ธันวาคม 2569</h2></body></html>',
        ),
      );
      final adapter = KapookAdapter(KapookApiClient(_dioWith(http)));

      await expectLater(
        adapter.fetchLatest(thai: true, now: DateTime(2026, 12, 20)),
        throwsA(isA<ParseException>()),
      );
    });

    test('throws ParseException when Kapook returns an empty body', () async {
      final http = FakeHttpClientAdapter((options) => htmlBody(''));
      final adapter = KapookAdapter(KapookApiClient(_dioWith(http)));

      await expectLater(
        adapter.fetchLatest(thai: true, now: DateTime(2026, 12, 20)),
        throwsA(isA<ParseException>()),
      );
    });
  });
}
