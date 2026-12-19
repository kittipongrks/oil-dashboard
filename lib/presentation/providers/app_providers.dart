import 'dart:ui' show PlatformDispatcher;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/network/dio_factory.dart';
import '../../data/adapters/kapook_adapter.dart';
import '../../data/datasources/kapook_api_client.dart';
import '../../data/repositories/fuel_price_repository_impl.dart';
import '../../data/repositories/settings_repository_impl.dart';
import '../../domain/entities/app_settings.dart';
import '../../domain/entities/brand.dart';
import '../../domain/entities/history_query.dart';
import '../../domain/entities/price_board.dart';
import '../../domain/entities/price_history_point.dart';
import '../../domain/repositories/fuel_price_repository.dart';
import '../../domain/repositories/settings_repository.dart';
import '../../domain/usecases/compare_prices.dart';
import '../../domain/usecases/get_latest_prices.dart';
import '../../domain/usecases/get_price_history.dart';
import '../../services/cache_service.dart';

/// Returns `th` for Thai devices and `en` otherwise.
String defaultLocaleCode() =>
    PlatformDispatcher.instance.locale.languageCode == 'th' ? 'th' : 'en';

// -----------------------------------------------------------------------------
// Dependency injection
// -----------------------------------------------------------------------------

/// Overridden in `main()` with the real SharedPreferences instance.
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError(
    'sharedPreferencesProvider must be overridden in main().',
  );
});

final cacheServiceProvider = Provider<CacheService>((ref) {
  return CacheService(ref.watch(sharedPreferencesProvider));
});

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepositoryImpl(ref.watch(cacheServiceProvider));
});

final kapookApiClientProvider = Provider<KapookApiClient>((ref) {
  return KapookApiClient(DioFactory.create());
});

final fuelPriceRepositoryProvider = Provider<FuelPriceRepository>((ref) {
  return FuelPriceRepositoryImpl(
    providers: [KapookAdapter(ref.watch(kapookApiClientProvider))],
    cache: ref.watch(cacheServiceProvider),
  );
});

final getLatestPricesUseCaseProvider = Provider<GetLatestPricesUseCase>((ref) {
  return GetLatestPricesUseCase(ref.watch(fuelPriceRepositoryProvider));
});

final getPriceHistoryUseCaseProvider = Provider<GetPriceHistoryUseCase>((ref) {
  return GetPriceHistoryUseCase(ref.watch(fuelPriceRepositoryProvider));
});

final comparePricesUseCaseProvider = Provider<ComparePricesUseCase>((ref) {
  return const ComparePricesUseCase();
});

// -----------------------------------------------------------------------------
// Settings
// -----------------------------------------------------------------------------

class SettingsController extends AsyncNotifier<AppSettings> {
  @override
  Future<AppSettings> build() async {
    final stored = await ref.watch(settingsRepositoryProvider).load();
    return stored ?? AppSettings(localeCode: defaultLocaleCode());
  }

  Future<void> _update(AppSettings Function(AppSettings current) transform) async {
    final current = state.value ?? AppSettings(localeCode: defaultLocaleCode());
    final next = transform(current);
    state = AsyncData(next);
    await ref.read(settingsRepositoryProvider).save(next);
  }

  Future<void> setLocale(String localeCode) {
    return _update((settings) => settings.copyWith(localeCode: localeCode));
  }

  Future<void> setAutoRefresh(bool value) {
    return _update((settings) => settings.copyWith(autoRefresh: value));
  }

  Future<void> setRefreshInterval(RefreshInterval interval) {
    return _update((settings) => settings.copyWith(refreshInterval: interval));
  }

  /// Adds or removes a favorite brand. Returns false when the last favorite
  /// brand would be removed.
  Future<bool> toggleFavorite(Brand brand) async {
    final current = state.value ?? AppSettings(localeCode: defaultLocaleCode());
    final next = Set<Brand>.from(current.favoriteBrands);
    if (next.contains(brand)) {
      if (next.length <= 1) return false;
      next.remove(brand);
    } else {
      next.add(brand);
    }
    await _update((settings) => settings.copyWith(favoriteBrands: next));
    return true;
  }
}

final settingsControllerProvider =
    AsyncNotifierProvider<SettingsController, AppSettings>(
      SettingsController.new,
    );

// -----------------------------------------------------------------------------
// Latest prices
// -----------------------------------------------------------------------------

class PriceBoardController extends AsyncNotifier<PriceBoard> {
  @override
  Future<PriceBoard> build() async {
    final settings = await ref.watch(settingsControllerProvider.future);
    final useCase = ref.watch(getLatestPricesUseCaseProvider);
    return useCase(thai: settings.isThai, forceRefresh: false);
  }

  /// Forces a live refresh. When data is already shown and the refresh fails
  /// completely, the error is rethrown so the UI can show a message while the
  /// last good data stays on screen.
  Future<void> refresh() async {
    final settings = await ref.read(settingsControllerProvider.future);
    final useCase = ref.read(getLatestPricesUseCaseProvider);
    try {
      final board = await useCase(thai: settings.isThai, forceRefresh: true);
      state = AsyncData(board);
    } catch (error, stackTrace) {
      if (state.hasValue) rethrow;
      state = AsyncError<PriceBoard>(error, stackTrace);
    }
  }
}

final priceBoardProvider = AsyncNotifierProvider<PriceBoardController, PriceBoard>(
  PriceBoardController.new,
);

// -----------------------------------------------------------------------------
// Price history
// -----------------------------------------------------------------------------

final historyProvider =
    FutureProvider.family<List<PriceHistoryPoint>, HistoryQuery>((
      ref,
      query,
    ) async {
      final settings = await ref.watch(settingsControllerProvider.future);
      final useCase = ref.watch(getPriceHistoryUseCaseProvider);
      return useCase(query: query, thai: settings.isThai);
    });
