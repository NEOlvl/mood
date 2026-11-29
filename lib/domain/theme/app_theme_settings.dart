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
  const AppThemeSettings({required this.themeId, required this.mode});

  static const initial = AppThemeSettings(
    themeId: 'powder-rose',
    mode: AppThemeModePreference.system,
  );

  final String themeId;
  final AppThemeModePreference mode;

  AppThemeSettings copyWith({String? themeId, AppThemeModePreference? mode}) {
    return AppThemeSettings(
      themeId: themeId ?? this.themeId,
      mode: mode ?? this.mode,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is AppThemeSettings &&
            other.themeId == themeId &&
            other.mode == mode;
  }

  @override
  int get hashCode => Object.hash(themeId, mode);
}
