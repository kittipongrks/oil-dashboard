import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../domain/entities/brand.dart';
import '../../domain/entities/fuel_price.dart';
import '../../domain/entities/fuel_type.dart';
import 'app_card.dart';
import 'brand_style.dart';

/// Compact provider price list for one fuel type.
///
/// Shows up to four brands sorted from cheapest to most expensive. The
/// cheapest brand is highlighted. Tap a row for product details, or open the
/// full provider list.
class FuelPriceListCard extends StatefulWidget {
  const FuelPriceListCard({
    super.key,
    required this.fuelType,
    required this.prices,
    required this.allPrices,
    required this.thai,
  });

  final FuelType fuelType;

  /// Prices from favorite brands (shown in the card).
  final List<FuelPrice> prices;

  /// Prices from every brand for this fuel type (shown in the full list).
  final List<FuelPrice> allPrices;

  final bool thai;

  @override
  State<FuelPriceListCard> createState() => _FuelPriceListCardState();
}

class _FuelPriceListCardState extends State<FuelPriceListCard> {
  static const int _collapsedCount = 4;

  String? _expandedBrandId;

  List<FuelPrice> _sorted(List<FuelPrice> prices) {
    return [...prices]..sort((a, b) {
      final byPrice = a.price.compareTo(b.price);
      if (byPrice != 0) return byPrice;
      return a.brand.index.compareTo(b.brand.index);
    });
  }

  void _showAll() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (context) => _AllProvidersSheet(
        fuelType: widget.fuelType,
        prices: widget.allPrices,
        thai: widget.thai,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    if (widget.prices.isEmpty) return const SizedBox.shrink();

    final sorted = _sorted(widget.prices);
    final cheapest = sorted.first.price;
    final highest = sorted.last.price;
    final shown = sorted.take(_collapsedCount).toList();
    final totalProviders = widget.allPrices.length;

    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.fuelType.label(widget.thai),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleMedium?.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (highest > cheapest) ...[
                  const SizedBox(width: 8),
                  Text(
                    '${Formatters.price(cheapest)} – ${Formatters.price(highest)}',
                    style: textTheme.bodySmall?.copyWith(
                      fontSize: 11.5,
                      color: AppColors.textMuted,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 6),
          for (final price in shown)
            _ProviderPriceRow(
              price: price,
              thai: widget.thai,
              isCheapest: price.price == cheapest,
              expanded: _expandedBrandId == price.brand.id,
              onTap: () => setState(() {
                _expandedBrandId = _expandedBrandId == price.brand.id
                    ? null
                    : price.brand.id;
              }),
            ),
          if (widget.allPrices.isNotEmpty)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _showAll,
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 34),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  foregroundColor: AppColors.primary,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l10n.viewAllProviders(totalProviders),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(Icons.chevron_right_rounded, size: 16),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Square brand mark: two letters of the brand name on a tinted background.
class _BrandLogo extends StatelessWidget {
  const _BrandLogo({required this.brand});

  final Brand brand;

  static const double size = 30;

  @override
  Widget build(BuildContext context) {
    final color = brandColor(brand);
    final initials = brand.nameEn.length >= 2
        ? brand.nameEn.substring(0, 2).toUpperCase()
        : brand.nameEn.toUpperCase();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        initials,
        style: TextStyle(
          color: color,
          fontSize: size * 0.36,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

class _ProviderPriceRow extends StatelessWidget {
  const _ProviderPriceRow({
    required this.price,
    required this.thai,
    required this.isCheapest,
    required this.expanded,
    required this.onTap,
  });

  final FuelPrice price;
  final bool thai;
  final bool isCheapest;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final change = price.change;
    final priceColor = isCheapest ? AppColors.accent : AppColors.textPrimary;
    final changeColor = change == null || change == 0
        ? AppColors.textMuted
        : change > 0
        ? AppColors.danger
        : AppColors.accent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            decoration: BoxDecoration(
              color: isCheapest
                  ? AppColors.accent.withValues(alpha: 0.07)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                _BrandLogo(brand: price.brand),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              price.brand.displayName(thai),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodyMedium?.copyWith(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          if (isCheapest) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.accent.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                l10n.cheapest,
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.accent,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (change != null) ...[
                        const SizedBox(height: 1),
                        Text(
                          change == 0
                              ? l10n.noChange
                              : '${Formatters.signedPrice(change)} ${l10n.perLitreShort}',
                          style: textTheme.bodySmall?.copyWith(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: changeColor,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      Formatters.price(price.price),
                      style: textTheme.bodyMedium?.copyWith(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: priceColor,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (isCheapest)
                      const Padding(
                        padding: EdgeInsets.only(top: 1),
                        child: Icon(
                          Icons.star_rounded,
                          size: 13,
                          color: AppColors.accent,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (expanded)
          Padding(
            padding: const EdgeInsets.fromLTRB(46, 2, 6, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  price.productName,
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${l10n.effectiveDate} ${Formatters.dateTime(price.effectiveDate, thai)}'
                  ' · ${l10n.source}: ${price.sourceName}',
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 10.5,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _AllProvidersSheet extends StatelessWidget {
  const _AllProvidersSheet({
    required this.fuelType,
    required this.prices,
    required this.thai,
  });

  final FuelType fuelType;
  final List<FuelPrice> prices;
  final bool thai;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final byBrand = {for (final price in prices) price.brand: price};
    final brands = Brand.values.toList()
      ..sort((a, b) {
        final pa = byBrand[a];
        final pb = byBrand[b];
        if (pa != null && pb != null) {
          final byPrice = pa.price.compareTo(pb.price);
          if (byPrice != 0) return byPrice;
          return a.index.compareTo(b.index);
        }
        if (pa != null) return -1;
        if (pb != null) return 1;
        return a.index.compareTo(b.index);
      });
    final priced = prices.length;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.72;

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceHigh,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${fuelType.label(thai)} · ${l10n.allProviders}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium?.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    l10n.brandsCount(priced),
                    style: textTheme.bodySmall?.copyWith(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.only(bottom: 4),
                  children: [
                    for (final brand in brands)
                      _SheetBrandRow(
                        brand: brand,
                        price: byBrand[brand],
                        thai: thai,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SheetBrandRow extends StatelessWidget {
  const _SheetBrandRow({
    required this.brand,
    required this.price,
    required this.thai,
  });

  final Brand brand;
  final FuelPrice? price;
  final bool thai;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          _BrandLogo(brand: brand),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              brand.displayName(thai),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodyMedium?.copyWith(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: price == null
                    ? AppColors.textMuted
                    : AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            price == null ? l10n.notOffered : Formatters.price(price!.price),
            style: textTheme.bodyMedium?.copyWith(
              fontSize: price == null ? 11 : 14,
              fontWeight: FontWeight.w700,
              color: price == null ? AppColors.textMuted : AppColors.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
