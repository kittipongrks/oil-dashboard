import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../domain/entities/provider_result.dart';
import 'app_card.dart';
import 'brand_badge.dart';
import 'status_pill.dart';

/// Shows the state, source and last update time of one brand.
class ProviderStatusCard extends StatelessWidget {
  const ProviderStatusCard({
    super.key,
    required this.result,
    required this.thai,
  });

  final ProviderResult result;
  final bool thai;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final ProviderStatusView status;
    if (!result.isAvailable) {
      status = ProviderStatusView.unavailable;
    } else if (result.fromCache) {
      status = ProviderStatusView.cached;
    } else {
      status = ProviderStatusView.live;
    }

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              BrandBadge(brand: result.brand, thai: thai),
              const Spacer(),
              StatusPill(status: status),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            result.brand.sourceName,
            style: textTheme.bodyMedium?.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
          if (result.lastUpdated != null) ...[
            const SizedBox(height: 2),
            Text(
              '${l10n.lastUpdated}: ${Formatters.dateTime(result.lastUpdated!, thai)}',
              style: textTheme.bodySmall?.copyWith(
                fontSize: 12,
                color: AppColors.textMuted,
              ),
            ),
          ],
          if (result.failure != null) ...[
            const SizedBox(height: 4),
            Text(
              l10n.errorFor(result.failure!.type),
              style: textTheme.bodySmall?.copyWith(
                fontSize: 12,
                color: AppColors.danger,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
          const SizedBox(height: 4),
          Text(
            result.brand.sourceUrl,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall?.copyWith(
              fontSize: 11,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
