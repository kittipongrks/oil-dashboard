import 'package:flutter_test/flutter_test.dart';
import 'package:fuel_tracker_thailand/data/adapters/product_mapper.dart';
import 'package:fuel_tracker_thailand/domain/entities/fuel_type.dart';

void main() {
  group('ProductMapper — Kapook product names', () {
    test('maps standard Thai product names', () {
      expect(ProductMapper.map('แก๊สโซฮอล์ 95'), FuelType.gasohol95);
      expect(ProductMapper.map('แก๊สโซฮอล์ 91'), FuelType.gasohol91);
      expect(ProductMapper.map('แก๊สโซฮอล์ E20'), FuelType.e20);
      expect(ProductMapper.map('แก๊สโซฮอล์ E85'), FuelType.e85);
      expect(ProductMapper.map('แก๊สโซฮอล์ 95 พรีเมียม'), FuelType.premiumGasohol);
      expect(
        ProductMapper.map('แก๊สโซฮอล์ 99 พรีเมียม'),
        FuelType.premiumGasohol99,
      );
      expect(ProductMapper.map('เบนซิน 95'), FuelType.gasoline95);
      expect(ProductMapper.map('ดีเซลพรีเมียม'), FuelType.premiumDiesel);
      expect(ProductMapper.map('ดีเซล B7'), FuelType.diesel);
      expect(ProductMapper.map('ดีเซล B20'), FuelType.dieselB20);
      expect(ProductMapper.map('แก๊ส NGV'), FuelType.ngv);
    });

    test('maps Bangchak product names', () {
      expect(ProductMapper.map('แก๊สโซฮอล์ 95 S EVO'), FuelType.gasohol95);
      expect(ProductMapper.map('แก๊สโซฮอล์ E20 S EVO'), FuelType.e20);
      expect(ProductMapper.map('แก๊สโซฮอล์ E85 S EVO'), FuelType.e85);
      expect(ProductMapper.map('แก๊สโซฮอล์ 91 S EVO'), FuelType.gasohol91);
      expect(ProductMapper.map('ไฮ พรีเมียม 98 พลัส'), FuelType.premiumGasoline);
      expect(
        ProductMapper.map('ไฮ พรีเมียม ดีเซล พลัส'),
        FuelType.premiumDiesel,
      );
      expect(ProductMapper.map('ไฮดีเซล S'), FuelType.diesel);
    });

    test('maps Shell product names', () {
      expect(
        ProductMapper.map('เชลล์ ฟิวเซฟ แก๊สโซฮอล์ 95'),
        FuelType.gasohol95,
      );
      expect(
        ProductMapper.map('เชลล์ ฟิวเซฟ แก๊สโซฮอล์ E20'),
        FuelType.e20,
      );
      expect(
        ProductMapper.map('เชลล์ ฟิวเซฟ แก๊สโซฮอล์ 91'),
        FuelType.gasohol91,
      );
      expect(
        ProductMapper.map('เชลล์ วี-เพาเวอร์ แก๊สโซฮอล์ 95'),
        FuelType.premiumGasohol,
      );
      expect(
        ProductMapper.map('เชลล์ วี-เพาเวอร์ ดีเซล'),
        FuelType.premiumDiesel,
      );
      expect(ProductMapper.map('เชลล์ ฟิวเซฟ ดีเซล'), FuelType.diesel);
      expect(ProductMapper.map('เชลล์ ดีเซล B20'), FuelType.dieselB20);
    });

    test('is case and whitespace tolerant', () {
      expect(ProductMapper.map('  แก๊สโซฮอล์   e20 '), FuelType.e20);
      expect(ProductMapper.map('ดีเซล   b20'), FuelType.dieselB20);
    });

    test('returns null for unknown products', () {
      expect(ProductMapper.map('Unknown Fuel'), isNull);
      expect(ProductMapper.map(''), isNull);
    });
  });
}
