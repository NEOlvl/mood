import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/app/router.dart';
import 'package:mood/application/import/book_import_providers.dart';
import 'package:mood/application/theme/app_theme_controller.dart';
import 'package:mood/domain/theme/app_theme_settings.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/bootstrap/mood_launch_splash.dart';
import 'package:mood/presentation/theme/mood_theme_catalog.dart';
import 'package:mood/presentation/theme/mood_theme_factory.dart';

class MoodApp extends ConsumerWidget {
  const MoodApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeSettings = ref.watch(appThemeControllerProvider);
    final themeDefinition = MoodThemeCatalog.resolve(themeSettings.themeId);
    final effectiveThemeMode = switch (themeDefinition.forcedBrightness) {
      Brightness.light => ThemeMode.light,
      Brightness.dark => ThemeMode.dark,
      null => themeSettings.mode.toFlutterThemeMode(),
    };
    final router = ref.watch(appRouterProvider);

    ref.listen(incomingBookUriProvider, (previous, next) {
      next.whenData((uri) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          router.push('/add?uri=${Uri.encodeQueryComponent(uri.toString())}');
        });
      });
    });

    return MaterialApp.router(
      title: 'Mood',
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      builder: (context, child) =>
          MoodLaunchSplashOverlay(child: child ?? const SizedBox.shrink()),
      theme: MoodThemeFactory.resolve(
        themeId: themeSettings.themeId,
        brightness: Brightness.light,
      ),
      darkTheme: MoodThemeFactory.resolve(
        themeId: themeSettings.themeId,
        brightness: themeDefinition.dark == null
            ? Brightness.light
            : Brightness.dark,
      ),
      themeMode: effectiveThemeMode,
      localizationsDelegates: <LocalizationsDelegate<dynamic>>[
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
    );
  }
}
