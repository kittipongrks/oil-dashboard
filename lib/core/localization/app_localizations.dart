import 'package:material_ui/material_ui.dart';

import '../error/failure.dart';

/// Lightweight Thai / English localization.
///
/// All UI strings live in one strongly typed class so that a missing
/// translation is a compile-time error instead of a runtime lookup failure.
class AppLocalizations {
  const AppLocalizations(this.locale);

  final Locale locale;

  bool get isThai => locale.languageCode == 'th';

  static const List<Locale> supportedLocales = [Locale('th'), Locale('en')];

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static AppLocalizations of(BuildContext context) {
    final result = Localizations.of<AppLocalizations>(context, AppLocalizations);
    return result ?? const AppLocalizations(Locale('en'));
  }

  String _t(String th, String en) => isThai ? th : en;

  // App / navigation
  String get appName => 'Fuel Tracker Thailand';
  String get appTagline => _t('ราคาน้ำมันขายปลีกในประเทศไทย', 'Thailand retail fuel prices');
  String get navDashboard => _t('ภาพรวม', 'Dashboard');
  String get navCompare => _t('เปรียบเทียบ', 'Compare');
  String get navHistory => _t('ประวัติราคา', 'History');
  String get navSettings => _t('ตั้งค่า', 'Settings');

  // Common
  String get retry => _t('ลองอีกครั้ง', 'Retry');
  String get cancel => _t('ยกเลิก', 'Cancel');
  String get live => _t('ออนไลน์', 'Live');
  String get cached => _t('แคช', 'Cached');
  String get unavailable => _t('ไม่พร้อมใช้งาน', 'Unavailable');
  String get lastUpdated => _t('อัปเดตล่าสุด', 'Last updated');
  String get updatedAt => _t('อัปเดต', 'Updated');
  String get source => _t('แหล่งที่มา', 'Source');
  String get effectiveDate => _t('มีผล', 'Effective');
  String get pricePerLitre => _t('บาท / ลิตร', 'THB / litre');
  String get noChange => _t('ไม่เปลี่ยนแปลง', 'No change');
  String get notOffered => _t('ไม่มีจำหน่ายโดยแบรนด์นี้', 'Not offered by this brand');
  String get dataSources => _t('แหล่งข้อมูล', 'Data sources');

  // Errors
  String get errorTitle => _t('โหลดราคาไม่สำเร็จ', 'Cannot load prices');
  String get errorNetwork => _t(
    'ไม่มีการเชื่อมต่ออินเทอร์เน็ต ตรวจสอบเครือข่ายแล้วลองอีกครั้ง',
    'No internet connection. Check your network and try again.',
  );
  String get errorTimeout => _t(
    'แหล่งข้อมูลใช้เวลาตอบสนองนานเกินไป',
    'The data source took too long to respond.',
  );
  String get errorServer => _t(
    'แหล่งข้อมูลตอบกลับข้อผิดพลาด',
    'The data source returned an error.',
  );
  String get errorParse => _t(
    'อ่านข้อมูลจากแหล่งข้อมูลไม่ได้',
    'The data source response could not be read.',
  );
  String get errorCache => _t('ข้อผิดพลาดแคชในเครื่อง', 'Local cache error.');
  String get errorUnavailable => _t(
    'ไม่มีแหล่งข้อมูลที่พร้อมใช้งานขณะนี้',
    'No data source is available right now.',
  );
  String get errorUnknown => _t('เกิดข้อผิดพลาดบางอย่าง', 'Something went wrong.');

  String errorFor(FailureType type) {
    switch (type) {
      case FailureType.network:
        return errorNetwork;
      case FailureType.timeout:
        return errorTimeout;
      case FailureType.server:
        return errorServer;
      case FailureType.parse:
        return errorParse;
      case FailureType.cache:
        return errorCache;
      case FailureType.unavailable:
        return errorUnavailable;
      case FailureType.unknown:
        return errorUnknown;
    }
  }

  // Dashboard
  String get dashboardTitle => _t('ราคาน้ำมันวันนี้', 'Fuel Prices');
  String get dashboardSubtitle => _t(
    'ราคาขายปลีกจาก Kapook Gas Price',
    'Retail prices from Kapook Gas Price',
  );
  String get allFuels => _t('ทั้งหมด', 'All');
  String get noPricesTitle => _t('ไม่มีข้อมูลราคา', 'No prices available');
  String get noPricesBody => _t(
    'ไม่มีข้อมูลราคาส่งกลับมา ลองดึงข้อมูลใหม่อีกครั้ง',
    'No price data was returned. Pull down to try again.',
  );
  String get staleBanner => _t(
    'แสดงราคาที่บันทึกไว้ การอัปเดตล่าสุดไม่สำเร็จ',
    'Showing saved prices. Live update failed.',
  );
  String get providerStatus => _t('สถานะแบรนด์', 'Brand status');
  String get favoritesOnlyHint => _t(
    'แสดงเฉพาะแบรนด์โปรด',
    'Showing favorite brands only',
  );
  String get refreshPrices => _t('รีเฟรชราคา', 'Refresh prices');
  String get fuelsTracked => _t('ชนิดน้ำมัน', 'Fuel types');
  String get providersOnline => _t('แบรนด์ที่มีราคา', 'Brands with prices');
  String brandsCount(int count) => _t('$count แบรนด์', '$count brands');
  String get refreshFailed => _t(
    'รีเฟรชไม่สำเร็จ แสดงข้อมูลล่าสุดที่มี',
    'Refresh failed. Showing the latest available data.',
  );

  // Comparison
  String get compareTitle => _t('เปรียบเทียบแบรนด์', 'Brand Comparison');
  String get compareSubtitle => _t(
    'เรียงจากราคาถูกที่สุดไปแพงที่สุด',
    'Sorted from cheapest to most expensive',
  );
  String get selectFuel => _t('เลือกชนิดน้ำมัน', 'Select fuel type');
  String get cheapest => _t('ถูกที่สุด', 'Cheapest');
  String get vsCheapest => _t('ต่างจากถูกสุด', 'vs cheapest');
  String get noDataForFuel => _t(
    'ไม่มีแบรนด์ที่มีข้อมูลสำหรับชนิดน้ำมันนี้',
    'No brand has data for this fuel type.',
  );
  String get unavailableProviders => _t(
    'แบรนด์ที่ไม่มีข้อมูล',
    'Unavailable brands',
  );
  String get referencePrice => _t(
    'ราคาอ้างอิงภาครัฐ (กทม.)',
    'Government reference (Bangkok)',
  );
  String get favorite => _t('แบรนด์โปรด', 'Favorite');
  String get noBoardDataTitle => _t('ยังไม่มีข้อมูลราคา', 'No price data yet');
  String get noBoardDataBody => _t(
    'ดึงข้อมูลราคาเพื่อเริ่มเปรียบเทียบแบรนด์',
    'Load prices to start comparing brands.',
  );

  // History
  String get historyTitle => _t('ประวัติราคา', 'Price History');
  String get historySubtitle => _t(
    'ข้อมูลจริงจาก Kapook Gas Price',
    'Real data from Kapook Gas Price',
  );
  String get brandLabel => _t('แบรนด์', 'Brand');
  String get fuelTypeLabel => _t('ชนิดน้ำมัน', 'Fuel type');
  String get daily => _t('รายวัน', 'Daily');
  String get monthly => _t('รายเดือน', 'Monthly');
  String get noHistoryTitle => _t('ไม่มีข้อมูลประวัติ', 'No history available');
  String get noHistoryBody => _t(
    'Kapook แสดงเฉพาะราคาล่าสุด จึงไม่มีข้อมูลย้อนหลังให้แสดง',
    'Kapook shows the latest prices only, so there is no past data to show.',
  );
  String get historyError => _t('โหลดประวัติไม่สำเร็จ', 'Cannot load history');
  String get avgPrice => _t('เฉลี่ย', 'Average');
  String get minPrice => _t('ต่ำสุด', 'Lowest');
  String get maxPrice => _t('สูงสุด', 'Highest');
  String get dataPoints => _t('จุดข้อมูล', 'Data points');
  String get snapshotLabel => _t('ข้อมูลล่าสุด', 'Snapshot');
  String get noteKapook => _t(
    'Kapook แสดงเฉพาะราคาล่าสุดพร้อมวันที่อัปเดต ไม่มีข้อมูลย้อนหลัง กราฟประวัติจึงว่าง',
    'Kapook shows the latest prices and update date only. It has no past data, so the history chart is empty.',
  );

  // Settings
  String get settingsTitle => _t('ตั้งค่า', 'Settings');
  String get settingsSubtitle => _t(
    'ปรับแต่งการแสดงผล การรีเฟรช และแคช',
    'Customize display, refresh and cache',
  );
  String get language => _t('ภาษา', 'Language');
  String get thai => 'ไทย';
  String get english => 'English';
  String get favoriteBrands => _t('แบรนด์โปรด', 'Favorite brands');
  String get favoriteBrandsHint => _t(
    'หน้าภาพรวมจะแสดงเฉพาะแบรนด์โปรด',
    'The dashboard shows favorite brands only.',
  );
  String get refreshPreferences => _t('การรีเฟรช', 'Refresh preferences');
  String get autoRefresh => _t('รีเฟรชอัตโนมัติ', 'Auto refresh');
  String get autoRefreshHint => _t(
    'อัปเดตราคาเป็นระยะขณะเปิดแอป',
    'Refresh prices while the app is open.',
  );
  String get refreshInterval => _t('ช่วงเวลารีเฟรช', 'Refresh interval');
  String get interval15 => _t('ทุก 15 นาที', 'Every 15 minutes');
  String get interval30 => _t('ทุก 30 นาที', 'Every 30 minutes');
  String get interval60 => _t('ทุก 60 นาที', 'Every 60 minutes');
  String get intervalManual => _t('ด้วยตนเองเท่านั้น', 'Manual only');
  String get cacheSection => _t('แคชในเครื่อง', 'Local cache');
  String get cacheSavedAt => _t('บันทึกเมื่อ', 'Saved at');
  String get cacheSize => _t('ขนาด', 'Size');
  String get cacheEmpty => _t('ไม่มีแคชราคา', 'No cached prices');
  String get clearCache => _t('ล้างแคช', 'Clear cache');
  String get cacheCleared => _t('ล้างแคชแล้ว', 'Cache cleared');
  String get clearCacheConfirmTitle =>
      _t('ล้างราคาที่บันทึกไว้?', 'Clear saved prices?');
  String get clearCacheConfirmBody => _t(
    'ราคาที่แคชไว้ในเครื่องนี้จะถูกลบ การตั้งค่าจะยังคงอยู่',
    'Cached prices on this device will be removed. Your settings stay the same.',
  );
  String get aboutSection => _t('เกี่ยวกับข้อมูล', 'About data');
  String get aboutBody => _t(
    'แอปนี้ไม่ใช้ฐานข้อมูล ราคามาจากหน้า Kapook Gas Price (gasprice.kapook.com) และแคชไว้ในเครื่องด้วย SharedPreferences',
    'No database is used. Prices come from the Kapook Gas Price page (gasprice.kapook.com) and are cached on this device with SharedPreferences.',
  );
  String get version => _t('เวอร์ชัน', 'Version');
  String get keepOneFavorite => _t(
    'ต้องมีแบรนด์โปรดอย่างน้อยหนึ่งแบรนด์',
    'Keep at least one favorite brand.',
  );
  String get dataSourceNote => _t(
    'ข้อมูลจาก Kapook Gas Price (gasprice.kapook.com)',
    'Data from Kapook Gas Price (gasprice.kapook.com)',
  );
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      locale.languageCode == 'th' || locale.languageCode == 'en';

  @override
  Future<AppLocalizations> load(Locale locale) async =>
      AppLocalizations(locale);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
