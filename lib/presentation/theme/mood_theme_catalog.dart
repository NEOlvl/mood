import 'package:mood/presentation/theme/mood_theme_tokens.dart';

class MoodThemeDefinition {
  const MoodThemeDefinition({required this.id, required this.light, this.dark});

  final String id;
  final MoodThemeTokens light;
  final MoodThemeTokens? dark;
}

class MoodThemeCatalog {
  const MoodThemeCatalog._();

  static const fallbackThemeId = 'powder-rose';

  static final Map<String, MoodThemeDefinition> themes = {
    fallbackThemeId: MoodThemeDefinition(
      id: fallbackThemeId,
      light: MoodThemeTokens.powderRoseLight,
    ),
  };

  static MoodThemeDefinition resolve(String themeId) {
    return themes[themeId] ?? themes[fallbackThemeId]!;
  }
}
