import '../../domain/entities/fuel_type.dart';

/// Maps Kapook product names to the unified [FuelType].
///
/// Keys are normalized (trimmed, lower-cased, single spaces). Every name below
/// was observed on the live page (captured 2026-12-19). Brand prefixes such as
/// "เชลล์ ฟิวเซฟ" are part of the name on the page.
class ProductMapper {
  ProductMapper._();

  static const Map<String, FuelType> _byName = {
    // Standard names used by PTT, Caltex, IRPC, PT, Pure, Susco and
    // Susco Dealers.
    'แก๊สโซฮอล์ 95': FuelType.gasohol95,
    'แก๊สโซฮอล์ e20': FuelType.e20,
    'แก๊สโซฮอล์ e85': FuelType.e85,
    'แก๊สโซฮอล์ 91': FuelType.gasohol91,
    'แก๊สโซฮอล์ 95 พรีเมียม': FuelType.premiumGasohol,
    'แก๊สโซฮอล์ 99 พรีเมียม': FuelType.premiumGasohol99,
    'เบนซิน 95': FuelType.gasoline95,
    'ดีเซลพรีเมียม': FuelType.premiumDiesel,
    'ดีเซล b7': FuelType.diesel,
    'ดีเซล b20': FuelType.dieselB20,
    'แก๊ส ngv': FuelType.ngv,
    // Bangchak.
    'แก๊สโซฮอล์ 95 s evo': FuelType.gasohol95,
    'แก๊สโซฮอล์ e20 s evo': FuelType.e20,
    'แก๊สโซฮอล์ e85 s evo': FuelType.e85,
    'แก๊สโซฮอล์ 91 s evo': FuelType.gasohol91,
    'ไฮ พรีเมียม 98 พลัส': FuelType.premiumGasoline,
    'ไฮ พรีเมียม ดีเซล พลัส': FuelType.premiumDiesel,
    'ไฮดีเซล s': FuelType.diesel,
    // Shell.
    'เชลล์ ฟิวเซฟ แก๊สโซฮอล์ 95': FuelType.gasohol95,
    'เชลล์ ฟิวเซฟ แก๊สโซฮอล์ e20': FuelType.e20,
    'เชลล์ ฟิวเซฟ แก๊สโซฮอล์ 91': FuelType.gasohol91,
    'เชลล์ วี-เพาเวอร์ แก๊สโซฮอล์ 95': FuelType.premiumGasohol,
    'เชลล์ วี-เพาเวอร์ ดีเซล': FuelType.premiumDiesel,
    'เชลล์ ฟิวเซฟ ดีเซล': FuelType.diesel,
    'เชลล์ ดีเซล b20': FuelType.dieselB20,
  };

  static FuelType? map(String rawName) => _byName[_normalize(rawName)];

  static String _normalize(String value) {
    return value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  }
}
