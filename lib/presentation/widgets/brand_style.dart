import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../domain/entities/brand.dart';

/// Visual color for each fuel brand.
Color brandColor(Brand brand) {
  switch (brand) {
    case Brand.ptt:
      return AppColors.ptt;
    case Brand.bangchak:
      return AppColors.bangchak;
    case Brand.shell:
      return AppColors.shell;
    case Brand.caltex:
      return AppColors.caltex;
    case Brand.irpc:
      return AppColors.irpc;
    case Brand.pt:
      return AppColors.pt;
    case Brand.pure:
      return AppColors.pure;
    case Brand.susco:
      return AppColors.susco;
    case Brand.suscoDealers:
      return AppColors.suscoDealers;
  }
}
