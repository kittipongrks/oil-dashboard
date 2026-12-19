import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../domain/entities/app_settings.dart';
import '../../domain/entities/brand.dart';
import '../../domain/entities/cache_info.dart';
import '../providers/app_providers.dart';
import '../widgets/app_card.dart';
import '../widgets/brand_badge.dart';
import '../widgets/choice_pill.dart';
import '../widgets/section_header.dart';

/// Settings: language, favorite brands, refresh preferences and cache.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  CacheInfo? _cacheInfo;

  @override
  void initState() {
    super.initState();
    _loadCacheInfo();
  }

  Future<void> _loadCacheInfo() async {
    final info = await ref.read(fuelPriceRepositoryProvider).getCacheInfo();
    if (!mounted) return;
    setState(() => _cacheInfo = info);
  }

  Future<void> _clearCache() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(l10n.clearCacheConfirmTitle),
          content: Text(l10n.clearCacheConfirmBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.danger,
                foregroundColor: const Color(0xFF690005),
              ),
              child: Text(l10n.clearCache),
            ),
          ],
        );
      },
    );
    if (confirmed != true) return;
    await ref.read(fuelPriceRepositoryProvider).clearCache();
    await _loadCacheInfo();
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l10n.cacheCleared)));
  }

  Future<void> _toggleFavorite(Brand brand) async {
    final l10n = AppLocalizations.of(context);
    final changed = await ref
        .read(settingsControllerProvider.notifier)
        .toggleFavorite(brand);
    if (!changed && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.keepOneFavorite)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final settings =
        ref.watch(settingsControllerProvider).value ??
        AppSettings(localeCode: defaultLocaleCode());
    final controller = ref.read(settingsControllerProvider.notifier);
    final cacheInfo = _cacheInfo;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: SafeArea(
        top: false,
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 108),
              children: [
                Text(
                  l10n.settingsSubtitle,
                  style: textTheme.bodySmall?.copyWith(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),

                // Language
                AppCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _cardTitle(l10n.language, Icons.translate_rounded),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: ChoicePill(
                              label: l10n.thai,
                              selected: settings.localeCode == 'th',
                              onTap: () => controller.setLocale('th'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ChoicePill(
                              label: l10n.english,
                              selected: settings.localeCode == 'en',
                              onTap: () => controller.setLocale('en'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Favorite brands
                AppCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _cardTitle(l10n.favoriteBrands, Icons.star_rounded),
                      const SizedBox(height: 4),
                      Text(
                        l10n.favoriteBrandsHint,
                        style: textTheme.bodySmall?.copyWith(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (final brand in Brand.values)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(
                            children: [
                              BrandBadge(brand: brand, thai: l10n.isThai),
                              const Spacer(),
                              Transform.scale(
                                scale: 0.85,
                                child: Switch(
                                  value: settings.favoriteBrands.contains(brand),
                                  onChanged: (_) => _toggleFavorite(brand),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Refresh preferences
                AppCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _cardTitle(l10n.refreshPreferences, Icons.autorenew_rounded),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.autoRefresh,
                                  style: textTheme.bodyLarge?.copyWith(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  l10n.autoRefreshHint,
                                  style: textTheme.bodySmall?.copyWith(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Transform.scale(
                            scale: 0.85,
                            child: Switch(
                              value: settings.autoRefresh,
                              onChanged: (value) =>
                                  controller.setAutoRefresh(value),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        l10n.refreshInterval,
                        style: textTheme.bodySmall?.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final interval in RefreshInterval.values)
                            ChoicePill(
                              label: _intervalLabel(interval, l10n),
                              selected: settings.refreshInterval == interval,
                              enabled: settings.autoRefresh,
                              onTap: () =>
                                  controller.setRefreshInterval(interval),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // Cache
                AppCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _cardTitle(l10n.cacheSection, Icons.storage_rounded),
                      const SizedBox(height: 10),
                      if (cacheInfo == null || !cacheInfo.hasCache)
                        Text(
                          l10n.cacheEmpty,
                          style: textTheme.bodySmall?.copyWith(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        )
                      else ...[
                        _infoRow(
                          l10n.cacheSavedAt,
                          cacheInfo.savedAt == null
                              ? '—'
                              : Formatters.dateTime(
                                  cacheInfo.savedAt!,
                                  l10n.isThai,
                                ),
                        ),
                        const SizedBox(height: 6),
                        _infoRow(
                          l10n.cacheSize,
                          Formatters.bytes(cacheInfo.sizeBytes),
                        ),
                      ],
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: (cacheInfo?.hasCache ?? false)
                            ? _clearCache
                            : null,
                        icon: const Icon(Icons.delete_outline_rounded, size: 18),
                        label: Text(l10n.clearCache),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.danger,
                          side: BorderSide(
                            color: AppColors.danger.withValues(alpha: 0.4),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // About
                AppCard(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _cardTitle(l10n.aboutSection, Icons.info_outline_rounded),
                      const SizedBox(height: 10),
                      Text(
                        l10n.aboutBody,
                        style: textTheme.bodySmall?.copyWith(
                          fontSize: 12,
                          height: 1.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const SectionHeader(title: 'API'),
                      for (final brand in Brand.values)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                brand.sourceName,
                                style: textTheme.bodySmall?.copyWith(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                brand.sourceUrl,
                                style: textTheme.bodySmall?.copyWith(
                                  fontSize: 11,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 4),
                      _infoRow(l10n.version, '1.0.0'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _cardTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _infoRow(String label, String value) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  String _intervalLabel(RefreshInterval interval, AppLocalizations l10n) {
    switch (interval) {
      case RefreshInterval.manual:
        return l10n.intervalManual;
      case RefreshInterval.minutes15:
        return l10n.interval15;
      case RefreshInterval.minutes30:
        return l10n.interval30;
      case RefreshInterval.minutes60:
        return l10n.interval60;
    }
  }
}
