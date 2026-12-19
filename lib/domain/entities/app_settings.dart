import 'brand.dart';

/// How often the dashboard refreshes prices while the app is open.
enum RefreshInterval {
  manual(minutes: 0),
  minutes15(minutes: 15),
  minutes30(minutes: 30),
  minutes60(minutes: 60);

  const RefreshInterval({required this.minutes});

  final int minutes;

  static RefreshInterval fromMinutes(int? minutes) {
    for (final value in RefreshInterval.values) {
      if (value.minutes == minutes) return value;
    }
    return RefreshInterval.minutes30;
  }
}

/// User preferences stored in SharedPreferences.
class AppSettings {
  const AppSettings({
    this.localeCode = 'th',
    this.favoriteBrands = defaultFavoriteBrands,
    this.autoRefresh = true,
    this.refreshInterval = RefreshInterval.minutes30,
  });

  /// Current settings format. Version 1 had no version field and used the old
  /// 3-source default favorites, so those stored favorites are replaced.
  static const int currentVersion = 2;

  /// The dashboard shows favorite brands only. By default every brand is a
  /// favorite, so all brands are visible.
  static const Set<Brand> defaultFavoriteBrands = {
    Brand.ptt,
    Brand.bangchak,
    Brand.shell,
    Brand.caltex,
    Brand.irpc,
    Brand.pt,
    Brand.pure,
    Brand.susco,
    Brand.suscoDealers,
  };

  final String localeCode;
  final Set<Brand> favoriteBrands;
  final bool autoRefresh;
  final RefreshInterval refreshInterval;

  bool get isThai => localeCode == 'th';

  /// Refresh period, or null when auto refresh is off or manual.
  Duration? get refreshDuration {
    if (!autoRefresh || refreshInterval.minutes <= 0) return null;
    return Duration(minutes: refreshInterval.minutes);
  }

  AppSettings copyWith({
    String? localeCode,
    Set<Brand>? favoriteBrands,
    bool? autoRefresh,
    RefreshInterval? refreshInterval,
  }) {
    return AppSettings(
      localeCode: localeCode ?? this.localeCode,
      favoriteBrands: favoriteBrands ?? this.favoriteBrands,
      autoRefresh: autoRefresh ?? this.autoRefresh,
      refreshInterval: refreshInterval ?? this.refreshInterval,
    );
  }

  Map<String, dynamic> toJson() => {
    'version': currentVersion,
    'localeCode': localeCode,
    'favoriteBrands': favoriteBrands.map((brand) => brand.id).toList(),
    'autoRefresh': autoRefresh,
    'refreshIntervalMinutes': refreshInterval.minutes,
  };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final version = (json['version'] as num?)?.toInt() ?? 1;
    final rawBrands = json['favoriteBrands'];
    final brands = <Brand>{};
    // Version 1 stored favorites from the old source list. Replace them with
    // the current default so every brand shows on the dashboard.
    if (version >= 2 && rawBrands is List) {
      for (final raw in rawBrands) {
        brands.add(Brand.fromId(raw.toString()));
      }
    }
    return AppSettings(
      localeCode: json['localeCode']?.toString() == 'en' ? 'en' : 'th',
      favoriteBrands: brands.isEmpty ? defaultFavoriteBrands : brands,
      autoRefresh: json['autoRefresh'] != false,
      refreshInterval: RefreshInterval.fromMinutes(
        (json['refreshIntervalMinutes'] as num?)?.toInt(),
      ),
    );
  }
}
