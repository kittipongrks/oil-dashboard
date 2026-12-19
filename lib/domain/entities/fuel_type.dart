/// Normalized fuel categories shared by every brand.
enum FuelType {
  gasohol95(
    id: 'gasohol95',
    labelEn: 'Gasohol 95',
    labelTh: 'แก๊สโซฮอล์ 95',
    order: 1,
  ),
  gasohol91(
    id: 'gasohol91',
    labelEn: 'Gasohol 91',
    labelTh: 'แก๊สโซฮอล์ 91',
    order: 2,
  ),
  e20(id: 'e20', labelEn: 'E20', labelTh: 'E20', order: 3),
  e85(id: 'e85', labelEn: 'E85', labelTh: 'E85', order: 4),
  diesel(id: 'diesel', labelEn: 'Diesel', labelTh: 'ดีเซล', order: 5),
  dieselB20(
    id: 'diesel_b20',
    labelEn: 'Diesel B20',
    labelTh: 'ดีเซล B20',
    order: 6,
  ),
  premiumGasohol(
    id: 'premium_gasohol',
    labelEn: 'Premium Gasohol',
    labelTh: 'แก๊สโซฮอล์พรีเมียม',
    order: 7,
  ),
  premiumDiesel(
    id: 'premium_diesel',
    labelEn: 'Premium Diesel',
    labelTh: 'ดีเซลพรีเมียม',
    order: 8,
  ),
  premiumGasohol99(
    id: 'premium_gasohol_99',
    labelEn: 'Gasohol 99 Premium',
    labelTh: 'แก๊สโซฮอล์ 99 พรีเมียม',
    order: 9,
  ),
  gasoline95(
    id: 'gasoline95',
    labelEn: 'Gasoline 95',
    labelTh: 'เบนซิน 95',
    order: 10,
  ),
  premiumGasoline(
    id: 'premium_gasoline',
    labelEn: 'Premium Gasoline',
    labelTh: 'เบนซินพรีเมียม',
    order: 11,
  ),
  ngv(id: 'ngv', labelEn: 'NGV', labelTh: 'NGV', order: 12);

  const FuelType({
    required this.id,
    required this.labelEn,
    required this.labelTh,
    required this.order,
  });

  final String id;
  final String labelEn;
  final String labelTh;
  final int order;

  String label(bool thai) => thai ? labelTh : labelEn;

  static FuelType? fromId(String id) {
    for (final type in FuelType.values) {
      if (type.id == id) return type;
    }
    return null;
  }
}
