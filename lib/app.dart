import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/localization/app_localizations.dart';
import 'core/theme/app_theme.dart';
import 'presentation/providers/app_providers.dart';
import 'presentation/router/app_router.dart';

class FuelTrackerApp extends ConsumerWidget {
  const FuelTrackerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsControllerProvider).value;
    final localeCode = settings?.localeCode ?? defaultLocaleCode();
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'Fuel Tracker Thailand',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      locale: Locale(localeCode),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      routerConfig: router,
    );
  }
}
