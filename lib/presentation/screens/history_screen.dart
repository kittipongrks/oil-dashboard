import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/error/failure.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../domain/entities/brand.dart';
import '../../domain/entities/fuel_type.dart';
import '../../domain/entities/history_query.dart';
import '../../domain/entities/price_history_point.dart';
import '../providers/app_providers.dart';
import '../widgets/app_card.dart';
import '../widgets/brand_style.dart';
import '../widgets/choice_pill.dart';
import '../widgets/price_history_chart.dart';
import '../widgets/state_views.dart';

/// Price history with real provider data and daily / monthly views.
class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  Brand _brand = Brand.ptt;
  FuelType _fuelType = FuelType.gasohol95;
  HistoryPeriod _period = HistoryPeriod.daily;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final query = HistoryQuery(
      brand: _brand,
      fuelType: _fuelType,
      period: _period,
    );
    final historyAsync = ref.watch(historyProvider(query));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.historyTitle)),
      body: SafeArea(
        top: false,
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              children: [
                Text(
                  l10n.historySubtitle,
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                AppCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label(l10n.brandLabel),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final brand in Brand.values)
                            ChoicePill(
                              label: brand.displayName(l10n.isThai),
                              selected: _brand == brand,
                              onTap: () => setState(() => _brand = brand),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _label(l10n.fuelTypeLabel),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final type in FuelType.values)
                            ChoicePill(
                              label: type.label(l10n.isThai),
                              selected: _fuelType == type,
                              onTap: () => setState(() => _fuelType = type),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: ChoicePill(
                              label: l10n.daily,
                              selected: _period == HistoryPeriod.daily,
                              onTap: () => setState(
                                () => _period = HistoryPeriod.daily,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ChoicePill(
                              label: l10n.monthly,
                              selected: _period == HistoryPeriod.monthly,
                              onTap: () => setState(
                                () => _period = HistoryPeriod.monthly,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                InfoBanner(message: l10n.noteKapook),
                const SizedBox(height: 12),
                historyAsync.when(
                  loading: () => const SizedBox(
                    height: 280,
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (error, stackTrace) => StateMessage(
                    icon: Icons.error_outline_rounded,
                    title: l10n.historyError,
                    message: l10n.errorFor(Failure.fromException(error).type),
                    actionLabel: l10n.retry,
                    onAction: () => ref.invalidate(historyProvider(query)),
                    color: AppColors.danger,
                  ),
                  data: (points) {
                    if (points.isEmpty) {
                      return StateMessage(
                        icon: Icons.query_stats_rounded,
                        title: l10n.noHistoryTitle,
                        message: l10n.noHistoryBody,
                      );
                    }
                    return _HistoryContent(
                      points: points,
                      thai: l10n.isThai,
                      brand: _brand,
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}

class _HistoryContent extends StatelessWidget {
  const _HistoryContent({
    required this.points,
    required this.thai,
    required this.brand,
  });

  final List<PriceHistoryPoint> points;
  final bool thai;
  final Brand brand;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final prices = points.map((point) => point.price).toList();
    final minPrice = prices.reduce(math.min);
    final maxPrice = prices.reduce(math.max);
    final average = prices.reduce((a, b) => a + b) / prices.length;
    final color = brandColor(brand);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppCard(
          padding: const EdgeInsets.fromLTRB(12, 18, 18, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 6, bottom: 8),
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
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${brand.displayName(thai)} · ${points.first.fuelType.label(thai)}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Text(
                      l10n.pricePerLitre,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              PriceHistoryChart(points: points, thai: thai, color: color),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _StatTile(
                label: l10n.minPrice,
                value: Formatters.price(minPrice),
                color: AppColors.accent,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatTile(
                label: l10n.avgPrice,
                value: Formatters.price(average),
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatTile(
                label: l10n.maxPrice,
                value: Formatters.price(maxPrice),
                color: AppColors.warning,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            const Icon(
              Icons.verified_rounded,
              size: 14,
              color: AppColors.textMuted,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                '${l10n.source}: ${brand.sourceName} · ${l10n.dataPoints}: ${points.length}',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      radius: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
