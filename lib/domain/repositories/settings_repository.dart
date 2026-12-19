import '../entities/app_settings.dart';

/// Contract for reading and writing user settings.
abstract interface class SettingsRepository {
  /// Returns stored settings, or null when nothing has been saved yet.
  Future<AppSettings?> load();

  Future<void> save(AppSettings settings);

  Future<void> reset();
}
