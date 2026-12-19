import 'package:flutter_test/flutter_test.dart';
import 'package:fuel_tracker_thailand/domain/entities/app_settings.dart';
import 'package:fuel_tracker_thailand/domain/entities/brand.dart';

void main() {
  group('AppSettings favorite brands', () {
    test('defaults to every brand so the dashboard shows all nine', () {
      const settings = AppSettings();

      expect(settings.favoriteBrands, Brand.values.toSet());
      expect(settings.favoriteBrands, hasLength(9));
      expect(AppSettings.defaultFavoriteBrands, Brand.values.toSet());
    });

    test('keeps saved favorites from the current version', () {
      final saved = AppSettings.fromJson({
        'version': AppSettings.currentVersion,
        'localeCode': 'en',
        'favoriteBrands': ['ptt', 'shell'],
        'autoRefresh': false,
        'refreshIntervalMinutes': 15,
      });

      expect(saved.favoriteBrands, {Brand.ptt, Brand.shell});
      expect(saved.localeCode, 'en');
      expect(saved.autoRefresh, isFalse);
      expect(saved.refreshInterval, RefreshInterval.minutes15);
    });

    test('replaces the old default favorites from version 1 data', () {
      final saved = AppSettings.fromJson({
        'localeCode': 'th',
        'favoriteBrands': ['ptt', 'bangchak', 'eppo'],
        'autoRefresh': true,
        'refreshIntervalMinutes': 30,
      });

      expect(saved.favoriteBrands, Brand.values.toSet());
    });

    test('round-trips through JSON with the current version', () {
      const original = AppSettings(
        localeCode: 'en',
        favoriteBrands: {Brand.caltex, Brand.pure},
      );
      final json = original.toJson();
      final restored = AppSettings.fromJson(json);

      expect(json['version'], AppSettings.currentVersion);
      expect(restored.localeCode, 'en');
      expect(restored.favoriteBrands, {Brand.caltex, Brand.pure});
    });
  });
}
