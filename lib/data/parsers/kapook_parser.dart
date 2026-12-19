import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;

import '../../core/error/app_exception.dart';
import '../../domain/entities/brand.dart';

/// One fuel price row from the Kapook Gas Price page.
class KapookFuelItem {
  const KapookFuelItem({required this.product, required this.price});

  /// Product name exactly as published on the page (Thai).
  final String product;

  /// Price in Thai baht per litre.
  final double price;
}

/// Parsed content of the Kapook Gas Price page.
class KapookSnapshot {
  const KapookSnapshot({required this.priceDate, required this.itemsByBrand});

  /// Update date shown on the page, or null when the date is missing.
  final DateTime? priceDate;

  /// Fuel rows for each brand that has at least one valid row.
  final Map<Brand, List<KapookFuelItem>> itemsByBrand;
}

/// Parses the Kapook Gas Price HTML page.
///
/// Verified page shape (captured 2026-12-19):
/// ```html
/// <h2 class="text-lg ...">อัปเดตราคาน้ำมันล่าสุด <!-- -->19 ธันวาคม 2569</h2>
/// <section id="brand-ptt" ...>
///   <ul>
///     <li>
///       <div class="min-w-0 flex-1">
///         <p class="truncate text-sm ...">แก๊สโซฮอล์ 95</p>
///       </div>
///       <div class="shrink-0 text-right">
///         <p class="text-xl font-bold ...">38.19</p>
///       </div>
///     </li>
///   </ul>
/// </section>
/// ```
///
/// The date on the page uses the Buddhist era (`2569` = `2026`), so years
/// above 2400 are converted to the Gregorian calendar.
class KapookParser {
  KapookParser._();

  static const String datePrefix = 'อัปเดตราคาน้ำมันล่าสุด';

  static const Map<String, int> _thaiMonths = {
    'มกราคม': 1,
    'ม.ค.': 1,
    'กุมภาพันธ์': 2,
    'ก.พ.': 2,
    'มีนาคม': 3,
    'มี.ค.': 3,
    'เมษายน': 4,
    'เม.ย.': 4,
    'พฤษภาคม': 5,
    'พ.ค.': 5,
    'มิถุนายน': 6,
    'มิ.ย.': 6,
    'กรกฎาคม': 7,
    'ก.ค.': 7,
    'สิงหาคม': 8,
    'ส.ค.': 8,
    'กันยายน': 9,
    'ก.ย.': 9,
    'ตุลาคม': 10,
    'ต.ค.': 10,
    'พฤศจิกายน': 11,
    'พ.ย.': 11,
    'ธันวาคม': 12,
    'ธ.ค.': 12,
  };

  static KapookSnapshot parse(String html) {
    if (html.trim().isEmpty) {
      throw const ParseException('Kapook page is empty.');
    }

    final Document document;
    try {
      document = html_parser.parse(html);
    } catch (error) {
      throw ParseException('Kapook page is not valid HTML.', cause: error);
    }

    final priceDate = _parsePageDate(document);
    final itemsByBrand = <Brand, List<KapookFuelItem>>{};

    for (final brand in Brand.values) {
      final section = document.querySelector('#brand-${brand.kapookSection}');
      if (section == null) continue;

      final items = <KapookFuelItem>[];
      for (final element in section.querySelectorAll('ul > li')) {
        final name = element
            .querySelector('.min-w-0.flex-1 > p.truncate')
            ?.text
            .trim();
        final priceText = element
            .querySelector('.shrink-0.text-right > p.text-xl')
            ?.text
            .trim();
        if (name == null || name.isEmpty || priceText == null) continue;

        final price = double.tryParse(
          priceText.replaceAll(',', '').replaceAll('฿', '').trim(),
        );
        if (price == null || price <= 0) continue;

        items.add(KapookFuelItem(product: name, price: price));
      }
      if (items.isNotEmpty) itemsByBrand[brand] = items;
    }

    return KapookSnapshot(priceDate: priceDate, itemsByBrand: itemsByBrand);
  }

  /// Parses the update date shown on the page.
  ///
  /// Accepts Thai full and short month names, for example
  /// `อัปเดตราคาน้ำมันล่าสุด 19 ธันวาคม 2569`.
  static DateTime? parseThaiDate(String raw) {
    final text = raw
        .replaceAll(datePrefix, ' ')
        .replaceAll('\u00a0', ' ')
        .trim();
    if (text.isEmpty) return null;

    final match = RegExp(
      r'(\d{1,2})\s+([\u0E00-\u0E7F.]+)\s+(\d{4})',
    ).firstMatch(text);
    if (match == null) return null;

    final day = int.parse(match.group(1)!);
    final rawMonth = match.group(2)!;
    final month = _thaiMonths[rawMonth] ?? _thaiMonths['$rawMonth.'];
    if (month == null) return null;

    var year = int.parse(match.group(3)!);
    if (year > 2400) year -= 543;
    if (year < 1900 || day < 1 || day > 31) return null;

    final date = DateTime(year, month, day);
    if (date.year != year || date.month != month || date.day != day) {
      return null;
    }
    return date;
  }

  static DateTime? _parsePageDate(Document document) {
    for (final heading in document.querySelectorAll('h2.text-lg')) {
      final parsed = parseThaiDate(heading.text);
      if (parsed != null) return parsed;
    }
    return null;
  }
}
