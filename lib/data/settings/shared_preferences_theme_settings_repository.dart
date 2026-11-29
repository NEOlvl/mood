import 'package:mood/domain/theme/app_theme_settings.dart';
import 'package:mood/domain/theme/theme_settings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SharedPreferencesThemeSettingsRepository
    implements ThemeSettingsRepository {
  static const _themeIdKey = 'theme.id';
  static const _themeModeKey = 'theme.mode';

  @override
  Future<AppThemeSettings> load() async {
    final preferences = await SharedPreferences.getInstance();
    final themeId = preferences.getString(_themeIdKey);
    final modeValue = preferences.getString(_themeModeKey);

    return AppThemeSettings(
      themeId: themeId ?? AppThemeSettings.initial.themeId,
      mode: modeValue == null
          ? AppThemeSettings.initial.mode
          : AppThemeModePreferenceMapper.fromStorageValue(modeValue),
    );
  }

  @override
  Future<void> save(AppThemeSettings settings) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_themeIdKey, settings.themeId);
    await preferences.setString(_themeModeKey, settings.mode.name);
  }
}
