import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/error/failure.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../domain/entities/brand.dart';
import '../../domain/entities/fuel_price.dart';
import '../../domain/entities/fuel_type.dart';
import '../../domain/entities/price_board.dart';
import '../providers/app_providers.dart';
import '../widgets/app_card.dart';
import '../widgets/choice_pill.dart';
import '../widgets/state_views.dart';

/// Fuel cost calculator. The user enters a distance and fuel economy; the
/// cost is calculated with the current retail price from the price board.
class FuelCalculatorScreen extends ConsumerStatefulWidget {
  const FuelCalculatorScreen({super.key});

  @override
  ConsumerState<FuelCalculatorScreen> createState() =>
      _FuelCalculatorScreenState();
}

class _FuelCalculatorScreenState extends ConsumerState<FuelCalculatorScreen> {
  final _distanceController = TextEditingController();
  final _rateController = TextEditingController(text: '15');

  FuelType? _fuelType;
  Brand? _brand;

  @override
  void dispose() {
    _distanceController.dispose();
    _rateController.dispose();
    super.dispose();
  }

  Future<void> _onRefresh() async {
    try {
      await ref.read(priceBoardProvider.notifier).refresh();
    } catch (_) {
      // Keep the last good data on screen.
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final boardAsync = ref.watch(priceBoardProvider);

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 48,
        title: Text(l10n.calculatorTitle),
        actions: [
          IconButton(
            onPressed: _onRefresh,
            tooltip: l10n.refreshPrices,
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.refresh_rounded, size: 21),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: boardAsync.when(
          loading: () => const SkeletonList(),
          error: (error, stackTrace) => FullScreenState(
            child: StateMessage(
              icon: Icons.cloud_off_rounded,
              title: l10n.errorTitle,
              message: l10n.errorFor(Failure.fromException(error).type),
              actionLabel: l10n.retry,
              onAction: () => ref.invalidate(priceBoardProvider),
              color: AppColors.danger,
            ),
          ),
          data: (board) => _buildContent(context, board, l10n),
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    PriceBoard board,
    AppLocalizations l10n,
  ) {
    final textTheme = Theme.of(context).textTheme;
    final prices = board.allPrices;

    final fuelTypes =
        prices.map((price) => price.fuelType).toSet().toList()
          ..sort((a, b) => a.order.compareTo(b.order));
    final selectedType =
        _fuelType != null && fuelTypes.contains(_fuelType)
        ? _fuelType
        : (fuelTypes.isEmpty ? null : fuelTypes.first);

    final typePrices = selectedType == null
        ? <FuelPrice>[]
        : prices.where((price) => price.fuelType == selectedType).toList()
          ..sort((a, b) => a.price.compareTo(b.price));
    final brands = typePrices.map((price) => price.brand).toSet().toList();
    final selectedPrice = typePrices.isEmpty
        ? null
        : typePrices.firstWhere(
            (price) => price.brand == _brand,
            orElse: () => typePrices.first,
          );

    final distance = double.tryParse(_distanceController.text.trim());
    final rate = double.tryParse(_rateController.text.trim());
    final hasValidRate = rate != null && rate > 0;
    double? litres;
    double? total;
    if (selectedPrice != null &&
        distance != null &&
        distance > 0 &&
        hasValidRate) {
      litres = distance / rate;
      total = litres * selectedPrice.price;
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 108),
          children: [
            Text(
              l10n.calculatorSubtitle,
              style: textTheme.bodySmall?.copyWith(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            if (selectedType == null)
              SizedBox(
                height: 220,
                child: StateMessage(
                  icon: Icons.inbox_rounded,
                  title: l10n.noPricesTitle,
                  message: l10n.calculatorNoData,
                ),
              )
            else ...[
              AppCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label(l10n.calculatorFuelType, Icons.local_gas_station_rounded),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final type in fuelTypes)
                          ChoicePill(
                            label: type.label(l10n.isThai),
                            selected: type == selectedType,
                            onTap: () => setState(() {
                              _fuelType = type;
                              _brand = null;
                            }),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _label(l10n.calculatorBrand, Icons.storefront_rounded),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final brand in brands)
                          ChoicePill(
                            label: brand.displayName(l10n.isThai),
                            selected: brand == selectedPrice?.brand,
                            onTap: () => setState(() => _brand = brand),
                          ),
                      ],
                    ),
                    if (selectedPrice != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        l10n.calculatorPriceSource(
                          selectedPrice.brand.displayName(l10n.isThai),
                          Formatters.price(selectedPrice.price),
                        ),
                        style: textTheme.bodySmall?.copyWith(
                          fontSize: 11.5,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              AppCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _distanceController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      onChanged: (_) => setState(() {}),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                      decoration: _inputDecoration(
                        label: l10n.calculatorDistance,
                        suffix: l10n.calculatorDistanceUnit,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _rateController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      onChanged: (_) => setState(() {}),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                      decoration: _inputDecoration(
                        label: l10n.calculatorRate,
                        suffix: l10n.calculatorRateUnit,
                      ),
                    ),
                    if (!hasValidRate) ...[
                      const SizedBox(height: 8),
                      Text(
                        l10n.calculatorInvalidRate,
                        style: textTheme.bodySmall?.copyWith(
                          fontSize: 11.5,
                          color: AppColors.warning,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _resultCard(l10n, litres: litres, total: total),
            ],
          ],
        ),
      ),
    );
  }

  Widget _resultCard(
    AppLocalizations l10n, {
    required double? litres,
    required double? total,
  }) {
    final textTheme = Theme.of(context).textTheme;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      color: AppColors.surfaceAlt,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.receipt_long_rounded,
                size: 15,
                color: AppColors.primary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  l10n.calculatorTotal,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (total == null || litres == null)
            Text(
              l10n.calculatorHint,
              style: textTheme.bodyMedium?.copyWith(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            )
          else ...[
            Text(
              Formatters.price(total),
              maxLines: 1,
              style: textTheme.headlineSmall?.copyWith(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.4,
                color: AppColors.textPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.calculatorLitres,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                Text(
                  '${litres.toStringAsFixed(2)} ${l10n.litresUnit}',
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _label(String text, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.primary),
        const SizedBox(width: 7),
        Text(
          text,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  InputDecoration _inputDecoration({
    required String label,
    required String suffix,
  }) {
    return InputDecoration(
      labelText: label,
      suffixText: suffix,
      filled: true,
      fillColor: AppColors.surfaceAlt,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.surfaceHigh),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.primary),
      ),
    );
  }
}
