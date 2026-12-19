import 'brand.dart';
import 'fuel_type.dart';

/// Unified retail fuel price returned by every provider adapter.
class FuelPrice {
  const FuelPrice({
    required this.brand,
    required this.fuelType,
    required this.productName,
    required this.price,
    this.previousPrice,
    required this.effectiveDate,
    required this.fetchedAt,
    required this.sourceName,
    required this.sourceUrl,
  });

  final Brand brand;
  final FuelType fuelType;

  /// Product name exactly as published by the provider.
  final String productName;

  /// Price in Thai baht per litre.
  final double price;

  /// Previous price when the provider publishes it (Bangchak).
  final double? previousPrice;

  /// Date and time when this price takes effect, from the provider.
  final DateTime effectiveDate;

  /// Date and time when the app received this price.
  final DateTime fetchedAt;

  final String sourceName;
  final String sourceUrl;

  /// Price change compared with [previousPrice], rounded to two decimals.
  double? get change {
    final previous = previousPrice;
    if (previous == null) return null;
    return ((price - previous) * 100).round() / 100;
  }

  Map<String, dynamic> toJson() => {
    'brand': brand.id,
    'fuelType': fuelType.id,
    'productName': productName,
    'price': price,
    'previousPrice': previousPrice,
    'effectiveDate': effectiveDate.toIso8601String(),
    'fetchedAt': fetchedAt.toIso8601String(),
    'sourceName': sourceName,
    'sourceUrl': sourceUrl,
  };

  factory FuelPrice.fromJson(Map<String, dynamic> json) {
    final fuelType = FuelType.fromId(json['fuelType']?.toString() ?? '');
    if (fuelType == null) {
      throw FormatException('Unknown fuel type: ${json['fuelType']}');
    }
    return FuelPrice(
      brand: Brand.fromId(json['brand']?.toString() ?? ''),
      fuelType: fuelType,
      productName: json['productName']?.toString() ?? '',
      price: (json['price'] as num).toDouble(),
      previousPrice: (json['previousPrice'] as num?)?.toDouble(),
      effectiveDate: DateTime.parse(json['effectiveDate'].toString()),
      fetchedAt: DateTime.parse(json['fetchedAt'].toString()),
      sourceName: json['sourceName']?.toString() ?? '',
      sourceUrl: json['sourceUrl']?.toString() ?? '',
    );
  }
}
