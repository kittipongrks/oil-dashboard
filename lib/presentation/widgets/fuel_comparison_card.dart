import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../domain/entities/fuel_price.dart';
import '../../domain/entities/fuel_type.dart';
import 'app_card.dart';
import 'brand_style.dart';

/// Compare chart card for one fuel type.
///
/// Shows one horizontal bar per brand, sorted from cheapest to most expensive.
/// The cheapest brand is highlighted. Tap a row to see the product name,
/// effective date and source.
class FuelComparisonCard extends StatefulWidget {
  const FuelComparisonCard({
    super.key,
    required this.fuelType,
    required this.prices,
    required this.thai,
  });

  final FuelType fuelType;
  final List<FuelPrice> prices;
  final bool thai;

  @override
  State<FuelComparisonCard> createState() => _FuelComparisonCardState();
}

class _FuelComparisonCardState extends State<FuelComparisonCard> {
  String? _expandedBrandId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    if (widget.prices.isEmpty) return const SizedBox.shrink();

    final sorted = [...widget.prices]
      ..sort((a, b) {
        final byPrice = a.price.compareTo(b.price);
        if (byPrice != 0) return byPrice;
        return a.brand.index.compareTo(b.brand.index);
      });
    final cheapest = sorted.first.price;
    final highest = sorted.last.price;
    final range = highest - cheapest;
    final lower = cheapest - (range > 0 ? range * 0.75 : 1.0);

    return AppCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.fuelType.label(widget.thai),
                      style: textTheme.titleMedium?.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (range > 0) ...[
                      const SizedBox(height: 2),
                      Text(
                        '${Formatters.price(cheapest)} – ${Formatters.price(highest)}',
                        style: textTheme.bodySmall?.copyWith(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  l10n.brandsCount(sorted.length),
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < sorted.length; i++)
            _PriceBarRow(
              price: sorted[i],
              thai: widget.thai,
              isCheapest: i == 0,
              fraction: ((sorted[i].price - lower) / (highest - lower)).clamp(
                0.06,
                1.0,
              ),
              expanded: _expandedBrandId == sorted[i].brand.id,
              onTap: () => setState(() {
                _expandedBrandId = _expandedBrandId == sorted[i].brand.id
                    ? null
                    : sorted[i].brand.id;
              }),
            ),
        ],
      ),
    );
  }
}

class _PriceBarRow extends StatelessWidget {
  const _PriceBarRow({
    required this.price,
    required this.thai,
    required this.isCheapest,
    required this.fraction,
    required this.expanded,
    required this.onTap,
  });

  final FuelPrice price;
  final bool thai;
  final bool isCheapest;
  final double fraction;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final color = brandColor(price.brand);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              children: [
                SizedBox(
                  width: 88,
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          price.brand.displayName(thai),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            fontSize: 12.5,
                            fontWeight: isCheapest
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: isCheapest
                                ? AppColors.accent
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    height: 10,
                    alignment: Alignment.centerLeft,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceAlt,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: FractionallySizedBox(
                      widthFactor: fraction,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: isCheapest ? 1 : 0.8),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      Formatters.price(price.price),
                      style: textTheme.bodyMedium?.copyWith(
                        fontSize: 13,
                        fontWeight: isCheapest
                            ? FontWeight.w700
                            : FontWeight.w600,
                        color: isCheapest
                            ? AppColors.accent
                            : AppColors.textPrimary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (isCheapest)
                      const Padding(
                        padding: EdgeInsets.only(left: 3),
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
            padding: const EdgeInsets.fromLTRB(14, 0, 4, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  price.productName,
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${l10n.effectiveDate} ${Formatters.dateTime(price.effectiveDate, thai)}'
                  ' · ${l10n.source}: ${price.sourceName}',
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 11,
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
