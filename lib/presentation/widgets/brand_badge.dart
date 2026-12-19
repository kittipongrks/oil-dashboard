import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../domain/entities/brand.dart';
import 'brand_style.dart';

/// Compact brand label: colored dot and brand name, Rain-style minimal.
class BrandBadge extends StatelessWidget {
  const BrandBadge({
    super.key,
    required this.brand,
    this.thai = false,
    this.compact = false,
  });

  final Brand brand;
  final bool thai;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final color = brandColor(brand);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: compact ? 8 : 9,
          height: compact ? 8 : 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          brand.displayName(thai),
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: compact ? 12 : 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
