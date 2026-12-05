import 'package:material_ui/material_ui.dart' show Brightness;
import 'package:mood/presentation/theme/mood_theme_tokens.dart';

class MoodThemeDefinition {
  const MoodThemeDefinition({
    required this.id,
    required this.light,
    this.dark,
    this.forcedBrightness,
  });

  final String id;
  final MoodThemeTokens light;
  final MoodThemeTokens? dark;

  /// Explicit visual themes force their own brightness. When this is null the
  /// user's brightness preference/system setting remains in effect.
  final Brightness? forcedBrightness;
}

class MoodThemeCatalog {
  const MoodThemeCatalog._();

  static const fallbackThemeId = iceThemeId;
  static const iceThemeId = 'ice';
  static const blueNightThemeId = 'blue-night';

  static final Map<String, MoodThemeDefinition> themes = {
    iceThemeId: MoodThemeDefinition(
      id: iceThemeId,
      light: MoodThemeTokens.iceLight,
      forcedBrightness: Brightness.light,
    ),
    blueNightThemeId: MoodThemeDefinition(
      id: blueNightThemeId,
      light: MoodThemeTokens.blueNightDark,
      dark: MoodThemeTokens.blueNightDark,
      forcedBrightness: Brightness.dark,
    ),
  };

  static MoodThemeDefinition resolve(String themeId) {
    return themes[themeId] ?? themes[fallbackThemeId]!;
  }
}
