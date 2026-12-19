import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_colors.dart';

enum ProviderStatusView { live, cached, unavailable }

/// Small status label for a brand result.
class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.status});

  final ProviderStatusView status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final Color color;
    final String label;
    switch (status) {
      case ProviderStatusView.live:
        color = AppColors.accent;
        label = l10n.live;
      case ProviderStatusView.cached:
        color = AppColors.warning;
        label = l10n.cached;
      case ProviderStatusView.unavailable:
        color = AppColors.danger;
        label = l10n.unavailable;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
