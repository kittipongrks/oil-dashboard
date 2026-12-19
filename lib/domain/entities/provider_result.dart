import '../../core/error/failure.dart';
import 'brand.dart';
import 'fuel_price.dart';

/// Result of loading prices from one provider.
class ProviderResult {
  const ProviderResult({
    required this.brand,
    required this.prices,
    this.lastUpdated,
    required this.fetchedAt,
    this.failure,
    this.fromCache = false,
  });

  final Brand brand;
  final List<FuelPrice> prices;

  /// Latest effective date among [prices], or null when there are no prices.
  final DateTime? lastUpdated;
  final DateTime fetchedAt;

  /// Error from the latest attempt, when the provider failed.
  final Failure? failure;
  final bool fromCache;

  bool get isAvailable => prices.isNotEmpty;

  ProviderResult copyWith({
    List<FuelPrice>? prices,
    DateTime? lastUpdated,
    DateTime? fetchedAt,
    Failure? failure,
    bool? fromCache,
  }) {
    return ProviderResult(
      brand: brand,
      prices: prices ?? this.prices,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      fetchedAt: fetchedAt ?? this.fetchedAt,
      failure: failure ?? this.failure,
      fromCache: fromCache ?? this.fromCache,
    );
  }

  Map<String, dynamic> toJson() => {
    'brand': brand.id,
    'prices': prices.map((price) => price.toJson()).toList(),
    'lastUpdated': lastUpdated?.toIso8601String(),
    'fetchedAt': fetchedAt.toIso8601String(),
    'failure': failure?.toJson(),
    'fromCache': fromCache,
  };

  factory ProviderResult.fromJson(Map<String, dynamic> json) {
    final rawPrices = json['prices'];
    final prices = <FuelPrice>[];
    if (rawPrices is List) {
      for (final raw in rawPrices) {
        if (raw is Map) {
          prices.add(FuelPrice.fromJson(Map<String, dynamic>.from(raw)));
        }
      }
    }
    final rawFailure = json['failure'];
    return ProviderResult(
      brand: Brand.fromId(json['brand']?.toString() ?? ''),
      prices: prices,
      lastUpdated: json['lastUpdated'] == null
          ? null
          : DateTime.tryParse(json['lastUpdated'].toString()),
      fetchedAt:
          DateTime.tryParse(json['fetchedAt']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      failure: rawFailure is Map
          ? Failure.fromJson(Map<String, dynamic>.from(rawFailure))
          : null,
      fromCache: json['fromCache'] == true,
    );
  }
}
