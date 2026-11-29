import 'package:mood/domain/theme/app_theme_settings.dart';

abstract interface class ThemeSettingsRepository {
  Future<AppThemeSettings> load();

  Future<void> save(AppThemeSettings settings);
}
