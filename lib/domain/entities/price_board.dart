import 'fuel_price.dart';
import 'fuel_type.dart';
import 'provider_result.dart';

/// Aggregated latest prices from every provider.
class PriceBoard {
  const PriceBoard({
    required this.providers,
    required this.fetchedAt,
    this.fromCache = false,
  });

  final List<ProviderResult> providers;
  final DateTime fetchedAt;

  /// True when this board was loaded from the local cache after a failed
  /// live refresh.
  final bool fromCache;

  List<FuelPrice> get allPrices => [
    for (final provider in providers) ...provider.prices,
  ];

  bool get hasData => allPrices.isNotEmpty;

  List<ProviderResult> get availableProviders =>
      providers.where((provider) => provider.isAvailable).toList();

  List<ProviderResult> get unavailableProviders =>
      providers.where((provider) => !provider.isAvailable).toList();

  /// Latest effective date across all prices.
  DateTime? get lastUpdated {
    DateTime? latest;
    for (final price in allPrices) {
      if (latest == null || price.effectiveDate.isAfter(latest)) {
        latest = price.effectiveDate;
      }
    }
    return latest;
  }

  /// Fuel types that have at least one price, in display order.
  List<FuelType> get availableFuelTypes {
    final types = allPrices.map((price) => price.fuelType).toSet().toList()
      ..sort((a, b) => a.order.compareTo(b.order));
    return types;
  }

  PriceBoard asCached() {
    return PriceBoard(
      providers: [
        for (final provider in providers) provider.copyWith(fromCache: true),
      ],
      fetchedAt: fetchedAt,
      fromCache: true,
    );
  }

  Map<String, dynamic> toJson() => {
    'providers': providers.map((provider) => provider.toJson()).toList(),
    'fetchedAt': fetchedAt.toIso8601String(),
    'fromCache': fromCache,
  };

  factory PriceBoard.fromJson(Map<String, dynamic> json) {
    final rawProviders = json['providers'];
    final providers = <ProviderResult>[];
    if (rawProviders is List) {
      for (final raw in rawProviders) {
        if (raw is Map) {
          providers.add(ProviderResult.fromJson(Map<String, dynamic>.from(raw)));
        }
      }
    }
    return PriceBoard(
      providers: providers,
      fetchedAt:
          DateTime.tryParse(json['fetchedAt']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      fromCache: json['fromCache'] == true,
    );
  }
}
