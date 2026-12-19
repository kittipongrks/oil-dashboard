import '../../domain/entities/app_settings.dart';
import '../../domain/repositories/settings_repository.dart';
import '../../services/cache_service.dart';

/// Stores user settings in SharedPreferences through [CacheService].
class SettingsRepositoryImpl implements SettingsRepository {
  SettingsRepositoryImpl(this._cache);

  final CacheService _cache;

  @override
  Future<AppSettings?> load() async => _cache.loadSettings();

  @override
  Future<void> save(AppSettings settings) => _cache.saveSettings(settings);

  @override
  Future<void> reset() => _cache.clearSettings();
}
