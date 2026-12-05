import 'package:flutter_test/flutter_test.dart';
import 'package:mood/data/settings/shared_preferences_theme_settings_repository.dart';
import 'package:mood/domain/theme/app_theme_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('theme settings repository round-trips settings', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final repository = SharedPreferencesThemeSettingsRepository();
    const settings = AppThemeSettings(
      themeId: 'powder-rose',
      mode: AppThemeModePreference.light,
      iconId: 'light',
    );

    await repository.save(settings);

    expect(await repository.load(), settings);
  });

  test('retired theme ids migrate to their replacements', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'theme.id': 'graphite-dark',
    });
    final repository = SharedPreferencesThemeSettingsRepository();

    expect((await repository.load()).themeId, 'blue-night');

    SharedPreferences.setMockInitialValues(<String, Object>{
      'theme.id': 'paper-light',
    });
    expect((await repository.load()).themeId, 'ice');
  });
}
