import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mood/data/settings/shared_preferences_theme_settings_repository.dart';
import 'package:mood/domain/theme/app_theme_settings.dart';
import 'package:mood/domain/theme/theme_settings_repository.dart';

final themeSettingsRepositoryProvider = Provider<ThemeSettingsRepository>((
  ref,
) {
  return SharedPreferencesThemeSettingsRepository();
});

final appThemeControllerProvider =
    NotifierProvider<AppThemeController, AppThemeSettings>(
      AppThemeController.new,
    );

class AppThemeController extends Notifier<AppThemeSettings> {
  @override
  AppThemeSettings build() {
    Future.microtask(_restore);
    return AppThemeSettings.initial;
  }

  Future<void> _restore() async {
    final stored = await ref.read(themeSettingsRepositoryProvider).load();
    if (stored != state) {
      state = stored;
    }
  }

  Future<void> setThemeId(String themeId) async {
    state = state.copyWith(themeId: themeId);
    await ref.read(themeSettingsRepositoryProvider).save(state);
  }

  Future<void> setMode(AppThemeModePreference mode) async {
    state = state.copyWith(mode: mode);
    await ref.read(themeSettingsRepositoryProvider).save(state);
  }
}
