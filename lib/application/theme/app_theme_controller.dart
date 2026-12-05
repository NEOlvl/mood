import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mood/data/settings/launcher_icon_service.dart';
import 'package:mood/data/settings/shared_preferences_theme_settings_repository.dart';
import 'package:mood/domain/theme/app_theme_settings.dart';
import 'package:mood/domain/theme/theme_settings_repository.dart';

final themeSettingsRepositoryProvider = Provider<ThemeSettingsRepository>((
  ref,
) {
  return SharedPreferencesThemeSettingsRepository();
});

final launcherIconServiceProvider = Provider<LauncherIconService>((ref) {
  return LauncherIconService();
});

final appThemeControllerProvider =
    NotifierProvider<AppThemeController, AppThemeSettings>(
      AppThemeController.new,
    );

class AppThemeController extends Notifier<AppThemeSettings> {
  String? _pendingIconId;

  @override
  AppThemeSettings build() {
    Future.microtask(_restore);
    // Switching the launcher alias that the app was started through makes
    // Android drop the running task on several launchers, so the user is
    // thrown out of settings. Defer the package-manager flip until the app
    // goes to the background: the process is then already suspended and the
    // swap is invisible.
    final lifecycle = AppLifecycleListener(
      onStateChange: (appState) {
        if (appState == AppLifecycleState.paused) {
          unawaited(_flushPendingIcon());
        }
      },
    );
    ref.onDispose(lifecycle.dispose);
    return AppThemeSettings.initial;
  }

  Future<void> _flushPendingIcon() async {
    final pending = _pendingIconId;
    if (pending == null) {
      return;
    }
    _pendingIconId = null;
    await ref.read(launcherIconServiceProvider).apply(pending);
  }

  Future<void> _restore() async {
    var stored = await ref.read(themeSettingsRepositoryProvider).load();
    // Powder-rose is withdrawn: its users land on the closest remaining
    // theme, the dark preference maps to blue-night, anything else to ice.
    if (stored.themeId == 'powder-rose') {
      stored = stored.copyWith(
        themeId: stored.mode == AppThemeModePreference.dark
            ? 'blue-night'
            : 'ice',
      );
    }
    if (stored != state) {
      state = stored;
    }
    // Retired powder slots fall back to the light artwork.
    final iconId = (stored.iconId == 'default' || stored.iconId == 'powder-alt')
        ? 'light'
        : stored.iconId;
    if (iconId != stored.iconId) {
      state = stored.copyWith(iconId: iconId);
      unawaited(ref.read(themeSettingsRepositoryProvider).save(state));
    }
    await ref.read(launcherIconServiceProvider).apply(iconId);
  }

  Future<void> setThemeId(String themeId) async {
    state = state.copyWith(themeId: themeId);
    await ref.read(themeSettingsRepositoryProvider).save(state);
  }


  Future<void> setIconId(String iconId) async {
    state = state.copyWith(iconId: iconId);
    await ref.read(themeSettingsRepositoryProvider).save(state);
    _pendingIconId = iconId;
  }

  Future<void> setMode(AppThemeModePreference mode) async {
    state = state.copyWith(mode: mode);
    await ref.read(themeSettingsRepositoryProvider).save(state);
  }
}
