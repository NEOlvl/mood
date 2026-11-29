import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/app/router.dart';
import 'package:mood/application/theme/app_theme_controller.dart';
import 'package:mood/domain/theme/app_theme_settings.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/theme/mood_theme_factory.dart';

class MoodApp extends ConsumerWidget {
  const MoodApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeSettings = ref.watch(appThemeControllerProvider);
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'Mood',
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      theme: MoodThemeFactory.resolve(
        themeId: themeSettings.themeId,
        brightness: Brightness.light,
      ),
      themeMode: themeSettings.mode.toFlutterThemeMode(),
      localizationsDelegates: <LocalizationsDelegate<dynamic>>[
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
    );
  }
}
