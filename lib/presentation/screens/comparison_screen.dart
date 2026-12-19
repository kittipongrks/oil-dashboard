import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/error/failure.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../domain/entities/app_settings.dart';
import '../../domain/entities/fuel_price.dart';
import '../../domain/entities/fuel_type.dart';
import '../../domain/entities/price_board.dart';
import '../../domain/entities/provider_result.dart';
import '../providers/app_providers.dart';
import '../widgets/app_card.dart';
import '../widgets/brand_badge.dart';
import '../widgets/brand_style.dart';
import '../widgets/choice_pill.dart';
import '../widgets/section_header.dart';
import '../widgets/state_views.dart';
import '../widgets/status_pill.dart';

/// Compares brands for one fuel type, cheapest first.
class ComparisonScreen extends ConsumerStatefulWidget {
  const ComparisonScreen({super.key});

  @override
  ConsumerState<ComparisonScreen> createState() => _ComparisonScreenState();
}

class _ComparisonScreenState extends ConsumerState<ComparisonScreen> {
  FuelType? _selectedFuel;

  Future<void> _onRefresh() async {
    try {
      await ref.read(priceBoardProvider.notifier).refresh();
    } catch (_) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.refreshFailed)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final boardAsync = ref.watch(priceBoardProvider);
    final settings =
        ref.watch(settingsControllerProvider).value ??
        AppSettings(localeCode: defaultLocaleCode());

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.compareTitle),
        actions: [
          IconButton(
            onPressed: _onRefresh,
            tooltip: l10n.refreshPrices,
            icon: const Icon(Icons.refresh_rounded, size: 22),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _onRefresh,
          color: AppColors.primary,
          backgroundColor: AppColors.surfaceAlt,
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
            data: (board) => _buildContent(context, board, settings, l10n),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    PriceBoard board,
    AppSettings settings,
    AppLocalizations l10n,
  ) {
    if (!board.hasData) {
      return FullScreenState(
        child: StateMessage(
          icon: Icons.insights_rounded,
          title: l10n.noBoardDataTitle,
          message: l10n.noBoardDataBody,
          actionLabel: l10n.retry,
          onAction: () => ref.invalidate(priceBoardProvider),
        ),
      );
    }

    final types = board.availableFuelTypes;
    final selected = _selectedFuel != null && types.contains(_selectedFuel)
        ? _selectedFuel!
        : types.first;
    final result = ref.watch(comparePricesUseCaseProvider)(
      board: board,
      fuelType: selected,
    );
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            Text(
              l10n.compareSubtitle,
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
                  Text(
                    l10n.selectFuel,
                    style: textTheme.bodySmall?.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final type in types)
                        ChoicePill(
                          label: type.label(l10n.isThai),
                          selected: selected == type,
                          onTap: () => setState(() => _selectedFuel = type),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (result.ranked.isEmpty)
              SizedBox(
                height: 220,
                child: StateMessage(
                  icon: Icons.inbox_rounded,
                  title: l10n.noPricesTitle,
                  message: l10n.noDataForFuel,
                ),
              )
            else
              for (var i = 0; i < result.ranked.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _ComparisonRow(
                    rank: i + 1,
                    price: result.ranked[i],
                    difference: result.differenceFromCheapest(result.ranked[i]),
                    isCheapest: i == 0,
                    isFavorite: settings.favoriteBrands.contains(
                      result.ranked[i].brand,
                    ),
                    thai: l10n.isThai,
                  ),
                ),
            if (result.unavailable.isNotEmpty) ...[
              const SizedBox(height: 6),
              SectionHeader(title: l10n.unavailableProviders),
              for (final provider in result.unavailable)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _UnavailableRow(provider: provider, thai: l10n.isThai),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ComparisonRow extends StatelessWidget {
  const _ComparisonRow({
    required this.rank,
    required this.price,
    required this.difference,
    required this.isCheapest,
    required this.isFavorite,
    required this.thai,
  });

  final int rank;
  final FuelPrice price;
  final double difference;
  final bool isCheapest;
  final bool isFavorite;
  final bool thai;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final color = brandColor(price.brand);
    return AppCard(
      padding: const EdgeInsets.all(16),
      borderColor: isCheapest
          ? AppColors.accent.withValues(alpha: 0.45)
          : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isCheapest
                  ? AppColors.accent.withValues(alpha: 0.16)
                  : AppColors.surfaceAlt,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$rank',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: isCheapest ? AppColors.accent : AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    BrandBadge(brand: price.brand, thai: thai, compact: true),
                    if (isFavorite) ...[
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.star_rounded,
                        size: 14,
                        color: AppColors.warning,
                      ),
                    ],
                    if (isCheapest) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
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
                const SizedBox(height: 8),
                Text(
                  price.productName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${l10n.effectiveDate} ${Formatters.dateTime(price.effectiveDate, thai)}',
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${l10n.source}: ${price.sourceName}',
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                Formatters.price(price.price),
                style: textTheme.titleLarge?.copyWith(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2,
                  color: isCheapest ? AppColors.accent : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                isCheapest
                    ? l10n.cheapest
                    : '${Formatters.signedPrice(difference)} ${l10n.vsCheapest}',
                style: textTheme.bodySmall?.copyWith(
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  color: isCheapest ? AppColors.accent : AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _UnavailableRow extends StatelessWidget {
  const _UnavailableRow({required this.provider, required this.thai});

  final ProviderResult provider;
  final bool thai;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final reason = provider.failure != null
        ? l10n.errorFor(provider.failure!.type)
        : l10n.notOffered;
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BrandBadge(brand: provider.brand, thai: thai),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              reason,
              style: const TextStyle(
                fontSize: 12,
                height: 1.4,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          const StatusPill(status: ProviderStatusView.unavailable),
        ],
      ),
    );
  }
}
