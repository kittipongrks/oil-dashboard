/// Fuel brands listed on the Kapook Gas Price page.
///
/// Every brand is loaded from the same source (Kapook Gas Price). The
/// [kapookSection] is the HTML section id on that page (`#brand-<section>`).
enum Brand {
  ptt(
    id: 'ptt',
    kapookSection: 'ptt',
    nameEn: 'PTT',
    nameTh: 'ปตท.',
    shortName: 'PTT',
  ),
  bangchak(
    id: 'bangchak',
    kapookSection: 'bcp',
    nameEn: 'Bangchak',
    nameTh: 'บางจาก',
    shortName: 'BCP',
  ),
  shell(
    id: 'shell',
    kapookSection: 'shell',
    nameEn: 'Shell',
    nameTh: 'เชลล์',
    shortName: 'SHELL',
  ),
  caltex(
    id: 'caltex',
    kapookSection: 'caltex',
    nameEn: 'Caltex',
    nameTh: 'คาลเท็กซ์',
    shortName: 'CALTEX',
  ),
  irpc(
    id: 'irpc',
    kapookSection: 'irpc',
    nameEn: 'IRPC',
    nameTh: 'ไออาร์พีซี',
    shortName: 'IRPC',
  ),
  pt(
    id: 'pt',
    kapookSection: 'pt',
    nameEn: 'PT',
    nameTh: 'พีที',
    shortName: 'PT',
  ),
  pure(
    id: 'pure',
    kapookSection: 'pure',
    nameEn: 'Pure',
    nameTh: 'เพียว',
    shortName: 'PURE',
  ),
  susco(
    id: 'susco',
    kapookSection: 'susco',
    nameEn: 'Susco',
    nameTh: 'ซัสโก้',
    shortName: 'SUSCO',
  ),
  suscoDealers(
    id: 'suscodealers',
    kapookSection: 'suscodealers',
    nameEn: 'Susco Dealers',
    nameTh: 'ซัสโก้ ดีลเลอร์',
    shortName: 'SUSCO-D',
  );

  const Brand({
    required this.id,
    required this.kapookSection,
    required this.nameEn,
    required this.nameTh,
    required this.shortName,
  });

  final String id;
  final String kapookSection;
  final String nameEn;
  final String nameTh;
  final String shortName;

  String get sourceName => 'Kapook Gas Price';

  String get sourceUrl => 'https://gasprice.kapook.com/#brand-$kapookSection';

  String displayName(bool thai) => thai ? nameTh : nameEn;

  static Brand fromId(String id) {
    return Brand.values.firstWhere(
      (brand) => brand.id == id,
      orElse: () => Brand.ptt,
    );
  }
}
