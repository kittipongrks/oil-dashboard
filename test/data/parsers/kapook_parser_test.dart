import 'package:flutter_test/flutter_test.dart';
import 'package:fuel_tracker_thailand/core/error/app_exception.dart';
import 'package:fuel_tracker_thailand/data/parsers/kapook_parser.dart';
import 'package:fuel_tracker_thailand/domain/entities/brand.dart';

import '../../helpers/fixtures.dart';

void main() {
  group('KapookParser — real page fixture (captured 2026-12-19)', () {
    late KapookSnapshot snapshot;

    setUpAll(() {
      snapshot = KapookParser.parse(readFixture('kapook_gasprice_th.html'));
    });

    test('parses the update date and converts the Buddhist year', () {
      expect(snapshot.priceDate, DateTime(2026, 12, 19));
    });

    test('parses all nine brand sections', () {
      expect(snapshot.itemsByBrand.keys, containsAll(Brand.values));
      expect(snapshot.itemsByBrand, hasLength(Brand.values.length));
    });

    test('parses PTT rows including premium fuels and NGV', () {
      final ptt = snapshot.itemsByBrand[Brand.ptt]!;
      expect(ptt, hasLength(11));
      expect(ptt.first.product, 'แก๊สโซฮอล์ 95');
      expect(ptt.first.price, 38.19);

      final prices = {for (final item in ptt) item.product: item.price};
      expect(prices['แก๊สโซฮอล์ E20'], 29.60);
      expect(prices['แก๊สโซฮอล์ 95 พรีเมียม'], 47.05);
      expect(prices['แก๊สโซฮอล์ 99 พรีเมียม'], 49.05);
      expect(prices['เบนซิน 95'], 47.68);
      expect(prices['ดีเซลพรีเมียม'], 49.05);
      expect(prices['ดีเซล B7'], 38.64);
      expect(prices['ดีเซล B20'], 32.20);
      expect(prices['แก๊ส NGV'], 16.69);
    });

    test('parses Bangchak section from #brand-bcp', () {
      final bcp = snapshot.itemsByBrand[Brand.bangchak]!;
      expect(bcp, hasLength(8));
      final prices = {for (final item in bcp) item.product: item.price};
      expect(prices['แก๊สโซฮอล์ 95 S EVO'], 38.19);
      expect(prices['ไฮ พรีเมียม 98 พลัส'], 48.55);
      expect(prices['ไฮ พรีเมียม ดีเซล พลัส'], 49.05);
      expect(prices['ไฮดีเซล S'], 38.64);
      expect(prices['ดีเซล B20'], 32.20);
    });

    test('parses Shell section with brand-prefixed product names', () {
      final shell = snapshot.itemsByBrand[Brand.shell]!;
      expect(shell, hasLength(7));
      final prices = {for (final item in shell) item.product: item.price};
      expect(prices['เชลล์ ฟิวเซฟ แก๊สโซฮอล์ 95'], 38.19);
      expect(prices['เชลล์ วี-เพาเวอร์ แก๊สโซฮอล์ 95'], 51.84);
      expect(prices['เชลล์ วี-เพาเวอร์ ดีเซล'], 51.84);
      expect(prices['เชลล์ ฟิวเซฟ ดีเซล'], 38.64);
      expect(prices['เชลล์ ดีเซล B20'], 32.20);
    });

    test('parses smaller brand sections', () {
      expect(snapshot.itemsByBrand[Brand.caltex], hasLength(7));
      expect(snapshot.itemsByBrand[Brand.irpc], hasLength(3));
      expect(snapshot.itemsByBrand[Brand.pt], hasLength(6));
      expect(snapshot.itemsByBrand[Brand.pure], hasLength(5));
      expect(snapshot.itemsByBrand[Brand.susco], hasLength(6));
      expect(snapshot.itemsByBrand[Brand.suscoDealers], hasLength(6));

      final irpc = {
        for (final item in snapshot.itemsByBrand[Brand.irpc]!)
          item.product: item.price,
      };
      expect(irpc['ดีเซล B7'], 38.69);
    });
  });

  group('KapookParser.parseThaiDate', () {
    test('parses Thai full and short month names', () {
      expect(
        KapookParser.parseThaiDate('อัปเดตราคาน้ำมันล่าสุด 19 ธันวาคม 2569'),
        DateTime(2026, 12, 19),
      );
      expect(
        KapookParser.parseThaiDate('1 ม.ค. 2570'),
        DateTime(2027, 1, 1),
      );
      expect(
        KapookParser.parseThaiDate('15 กุมภาพันธ์ 2568'),
        DateTime(2025, 2, 15),
      );
    });

    test('accepts a Gregorian year', () {
      expect(
        KapookParser.parseThaiDate('19 ธันวาคม 2026'),
        DateTime(2026, 12, 19),
      );
    });

    test('returns null for missing or invalid dates', () {
      expect(KapookParser.parseThaiDate(''), isNull);
      expect(KapookParser.parseThaiDate('อัปเดตราคาน้ำมันล่าสุด'), isNull);
      expect(KapookParser.parseThaiDate('19 Foo 2569'), isNull);
      expect(KapookParser.parseThaiDate('32 ธันวาคม 2569'), isNull);
    });
  });

  group('KapookParser — edge cases', () {
    test('skips missing brand sections and missing dates', () {
      const html = '''
<html><body>
  <h2 class="text-lg">อัปเดตราคาน้ำมันล่าสุด 19 ธันวาคม 2569</h2>
  <section id="brand-ptt"><ul>
    <li>
      <div class="min-w-0 flex-1"><p class="truncate">แก๊สโซฮอล์ 95</p></div>
      <div class="shrink-0 text-right"><p class="text-xl">38.19</p></div>
    </li>
    <li>
      <div class="min-w-0 flex-1"><p class="truncate">ไม่ระบุราคา</p></div>
      <div class="shrink-0 text-right"><p class="text-xl">-</p></div>
    </li>
  </ul></section>
</body></html>
''';
      final snapshot = KapookParser.parse(html);
      expect(snapshot.itemsByBrand.keys, [Brand.ptt]);
      expect(snapshot.itemsByBrand[Brand.ptt], hasLength(1));
    });

    test('returns a null date when the page has no date heading', () {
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
      final snapshot = KapookParser.parse(html);
      expect(snapshot.priceDate, isNull);
      expect(snapshot.itemsByBrand[Brand.ptt], hasLength(1));
    });

    test('throws ParseException on an empty page', () {
      expect(
        () => KapookParser.parse('   '),
        throwsA(isA<ParseException>()),
      );
    });
  });
}
