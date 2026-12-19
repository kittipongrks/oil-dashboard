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
import '../widgets/fuel_comparison_card.dart';
import '../widgets/provider_status_card.dart';
import '../widgets/section_header.dart';
import '../widgets/state_views.dart';
import '../widgets/status_pill.dart';

/// Dashboard: summary, fuel filter and one comparison chart per fuel type.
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
        title: Text(l10n.dashboardTitle),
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
    for (final price in visiblePrices) {
      if (selectedFuel != null && price.fuelType != selectedFuel) continue;
      byFuel.putIfAbsent(price.fuelType, () => []).add(price);
    }
    final fuelTypes = byFuel.keys.toList()
      ..sort((a, b) => a.order.compareTo(b.order));

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            _summaryCard(board, availableTypes, l10n),
            if (board.fromCache) ...[
              const SizedBox(height: 12),
              InfoBanner(
                message: l10n.staleBanner,
                icon: Icons.cloud_off_rounded,
                color: AppColors.warning,
              ),
            ],
            if (favorites.length < Brand.values.length) ...[
              const SizedBox(height: 12),
              InfoBanner(
                message: l10n.favoritesOnlyHint,
                icon: Icons.star_rounded,
                color: AppColors.warning,
              ),
            ],
            const SizedBox(height: 16),
            if (availableTypes.length > 1) ...[
              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    ChoicePill(
                      label: l10n.allFuels,
                      selected: selectedFuel == null,
                      onTap: () => setState(() => _selectedFuel = null),
                    ),
                    const SizedBox(width: 8),
                    for (final type in availableTypes) ...[
                      ChoicePill(
                        label: type.label(l10n.isThai),
                        selected: selectedFuel == type,
                        onTap: () => setState(() => _selectedFuel = type),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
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
              for (final type in fuelTypes)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: FuelComparisonCard(
                    key: ValueKey('fuel-${type.id}'),
                    fuelType: type,
                    prices: byFuel[type]!,
                    thai: l10n.isThai,
                  ),
                ),
            const SizedBox(height: 6),
            SectionHeader(title: l10n.providerStatus),
            for (final result in board.providers)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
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
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.schedule_rounded,
                size: 16,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 6),
              Text(
                l10n.lastUpdated,
                style: textTheme.bodySmall?.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
              ),
              const Spacer(),
              StatusPill(
                status: board.fromCache
                    ? ProviderStatusView.cached
                    : ProviderStatusView.live,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            Formatters.dateTime(
              board.lastUpdated ?? board.fetchedAt,
              l10n.isThai,
            ),
            style: textTheme.headlineSmall?.copyWith(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.surfaceAlt.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _stat(l10n.fuelsTracked, '${availableTypes.length}'),
                ),
                Container(width: 1, height: 32, color: AppColors.surfaceHigh),
                Expanded(
                  child: _stat(
                    l10n.providersOnline,
                    '${board.availableProviders.length}/${board.providers.length}',
                  ),
                ),
                Container(width: 1, height: 32, color: AppColors.surfaceHigh),
                Expanded(child: _stat(l10n.pricePerLitre, '฿ / L')),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, String value) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        children: [
          Text(
            value,
            style: textTheme.titleMedium?.copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
