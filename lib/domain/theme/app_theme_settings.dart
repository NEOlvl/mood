import 'package:material_ui/material_ui.dart' show ThemeMode;

enum AppThemeModePreference { system, light, dark }

extension AppThemeModePreferenceMapper on AppThemeModePreference {
  ThemeMode toFlutterThemeMode() {
    return switch (this) {
      AppThemeModePreference.system => ThemeMode.system,
      AppThemeModePreference.light => ThemeMode.light,
      AppThemeModePreference.dark => ThemeMode.dark,
    };
  }

  static AppThemeModePreference fromStorageValue(String value) {
    return AppThemeModePreference.values.firstWhere(
      (mode) => mode.name == value,
      orElse: () => AppThemeModePreference.system,
    );
  }
}

class AppThemeSettings {
  const AppThemeSettings({
    required this.themeId,
    required this.mode,
    this.iconId = 'light',
  });

  static const initial = AppThemeSettings(
    themeId: 'ice',
    mode: AppThemeModePreference.light,
  );

  final String themeId;
  final AppThemeModePreference mode;

  /// Selected launcher-icon identity. Persisted here and applied to the
  /// Android activity-aliases by LauncherIconService.
  final String iconId;

  AppThemeSettings copyWith({
    String? themeId,
    AppThemeModePreference? mode,
    String? iconId,
  }) {
    return AppThemeSettings(
      themeId: themeId ?? this.themeId,
      mode: mode ?? this.mode,
      iconId: iconId ?? this.iconId,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is AppThemeSettings &&
            other.themeId == themeId &&
            other.mode == mode &&
            other.iconId == iconId;
  }

  @override
  int get hashCode => Object.hash(themeId, mode, iconId);
}
