import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/error/failure.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../domain/entities/app_settings.dart';
import '../../domain/entities/brand.dart';
import '../../domain/entities/fuel_price.dart';
import '../../domain/entities/fuel_type.dart';
import '../../domain/entities/price_board.dart';
import '../providers/app_providers.dart';
import '../widgets/app_card.dart';
import '../widgets/choice_pill.dart';
import '../widgets/fuel_price_list_card.dart';
import '../widgets/provider_status_card.dart';
import '../widgets/section_header.dart';
import '../widgets/state_views.dart';
import '../widgets/status_pill.dart';

/// Dashboard: compact market overview, fuel filters and one provider price
/// list per fuel type.
class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  FuelType? _selectedFuel;
  Timer? _autoRefreshTimer;
  Duration? _scheduledDuration;

  @override
  void initState() {
    super.initState();
    _syncAutoRefresh(
      ref.read(settingsControllerProvider).value?.refreshDuration,
    );
  }

  @override
  void dispose() {
    _autoRefreshTimer?.cancel();
    super.dispose();
  }

  void _syncAutoRefresh(Duration? duration) {
    if (_scheduledDuration == duration) return;
    _scheduledDuration = duration;
    _autoRefreshTimer?.cancel();
    _autoRefreshTimer = null;
    if (duration != null) {
      _autoRefreshTimer = Timer.periodic(duration, (_) => _silentRefresh());
    }
  }

  Future<void> _silentRefresh() async {
    try {
      await ref.read(priceBoardProvider.notifier).refresh();
    } catch (_) {
      // Keep the last good data on screen.
    }
  }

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

    ref.listen<AsyncValue<AppSettings>>(settingsControllerProvider, (
      previous,
      next,
    ) {
      _syncAutoRefresh(next.value?.refreshDuration);
    });

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 48,
        title: Text(l10n.dashboardTitle),
        leadingWidth: 48,
        titleSpacing: 8,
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
    final favorites = settings.favoriteBrands;
    final visiblePrices = board.allPrices
        .where((price) => favorites.contains(price.brand))
        .toList();
    final availableTypes =
        visiblePrices.map((price) => price.fuelType).toSet().toList()
          ..sort((a, b) => a.order.compareTo(b.order));
    final selectedFuel =
        _selectedFuel != null && availableTypes.contains(_selectedFuel)
        ? _selectedFuel
        : null;

    final byFuel = <FuelType, List<FuelPrice>>{};
    final allByFuel = <FuelType, List<FuelPrice>>{};
    for (final price in visiblePrices) {
      if (selectedFuel != null && price.fuelType != selectedFuel) continue;
      byFuel.putIfAbsent(price.fuelType, () => []).add(price);
    }
    for (final price in board.allPrices) {
      if (selectedFuel != null && price.fuelType != selectedFuel) continue;
      allByFuel.putIfAbsent(price.fuelType, () => []).add(price);
    }
    final fuelTypes = byFuel.keys.toList()
      ..sort((a, b) => a.order.compareTo(b.order));

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 108),
          children: [
            _summaryCard(board, availableTypes, l10n),
            if (board.fromCache) ...[
              const SizedBox(height: 10),
              InfoBanner(
                message: l10n.staleBanner,
                icon: Icons.cloud_off_rounded,
                color: AppColors.warning,
              ),
            ],
            if (favorites.length < Brand.values.length) ...[
              const SizedBox(height: 10),
              InfoBanner(
                message: l10n.favoritesOnlyHint,
                icon: Icons.star_rounded,
                color: AppColors.warning,
              ),
            ],
            const SizedBox(height: 12),
            if (availableTypes.length > 1) ...[
              SizedBox(
                height: 34,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: availableTypes.length + 1,
                  separatorBuilder: (context, index) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return ChoicePill(
                        label: l10n.allFuels,
                        selected: selectedFuel == null,
                        onTap: () => setState(() => _selectedFuel = null),
                      );
                    }
                    final type = availableTypes[index - 1];
                    return ChoicePill(
                      label: type.label(l10n.isThai),
                      selected: selectedFuel == type,
                      onTap: () => setState(() => _selectedFuel = type),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (fuelTypes.isEmpty)
              SizedBox(
                height: 260,
                child: StateMessage(
                  icon: Icons.inbox_rounded,
                  title: l10n.noPricesTitle,
                  message: l10n.noPricesBody,
                ),
              )
            else
              for (var i = 0; i < fuelTypes.length; i++)
                Padding(
                  padding: EdgeInsets.only(
                    bottom: i == fuelTypes.length - 1 ? 8 : 10,
                  ),
                  child: FuelPriceListCard(
                    key: ValueKey('fuel-${fuelTypes[i].id}'),
                    fuelType: fuelTypes[i],
                    prices: byFuel[fuelTypes[i]]!,
                    allPrices: allByFuel[fuelTypes[i]] ?? const [],
                    thai: l10n.isThai,
                  ),
                ),
            const SizedBox(height: 8),
            SectionHeader(title: l10n.providerStatus),
            for (final result in board.providers)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: ProviderStatusCard(result: result, thai: l10n.isThai),
              ),
            const SizedBox(height: 8),
            Text(
              l10n.dataSourceNote,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _summaryCard(
    PriceBoard board,
    List<FuelType> availableTypes,
    AppLocalizations l10n,
  ) {
    final textTheme = Theme.of(context).textTheme;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.schedule_rounded,
                size: 14,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  l10n.lastUpdated,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              StatusPill(
                status: board.fromCache
                    ? ProviderStatusView.cached
                    : ProviderStatusView.live,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            Formatters.dateTime(
              board.lastUpdated ?? board.fetchedAt,
              l10n.isThai,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleMedium?.copyWith(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.1,
              color: AppColors.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _statChip(
                  icon: Icons.local_gas_station_rounded,
                  value: '${availableTypes.length}',
                  label: l10n.fuelsTracked,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _statChip(
                  icon: Icons.storefront_rounded,
                  value:
                      '${board.availableProviders.length}/${board.providers.length}',
                  label: l10n.providersOnline,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statChip({
    required IconData icon,
    required String value,
    required String label,
  }) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, size: 15, color: AppColors.primary),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  style: textTheme.titleSmall?.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 10.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
