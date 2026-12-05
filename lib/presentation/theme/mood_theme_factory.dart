import 'package:material_ui/material_ui.dart';
import 'package:mood/presentation/theme/mood_theme_catalog.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';
import 'package:mood/presentation/theme/reader_theme_tokens.dart';

class MoodThemeFactory {
  const MoodThemeFactory._();

  static ThemeData resolve({
    required String themeId,
    required Brightness brightness,
  }) {
    final definition = MoodThemeCatalog.resolve(themeId);
    final tokens = brightness == Brightness.dark
        ? definition.dark ?? definition.light
        : definition.light;
    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: tokens.active,
          brightness: brightness,
        ).copyWith(
          primary: tokens.active,
          onPrimary: tokens.onAction,
          secondary: tokens.accent,
          onSecondary: tokens.textPrimary,
          tertiary: tokens.highlight,
          onTertiary: tokens.textPrimary,
          surface: tokens.surface,
          onSurface: tokens.textPrimary,
          outline: tokens.border,
          surfaceContainerHighest: tokens.canvas,
        );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: tokens.canvas,
      fontFamily: 'Inter',
      textTheme: _textTheme(tokens),
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      extensions: <ThemeExtension<dynamic>>[tokens, ReaderThemeTokens.light],
    );
  }

  static TextTheme _textTheme(MoodThemeTokens tokens) {
    return TextTheme(
      headlineSmall: TextStyle(
        fontFamily: 'Lora',
        fontSize: 24,
        fontWeight: FontWeight.w600,
        height: 1.2,
        color: tokens.textPrimary,
      ),
      titleLarge: TextStyle(
        fontFamily: 'Lora',
        fontSize: 21,
        fontWeight: FontWeight.w600,
        height: 1.2,
        color: tokens.textPrimary,
      ),
      titleMedium: TextStyle(
        fontFamily: 'Lora',
        fontSize: 17,
        fontWeight: FontWeight.w600,
        height: 1.25,
        color: tokens.textPrimary,
      ),
      bodyLarge: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        height: 1.5,
        color: tokens.textPrimary,
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.45,
        color: tokens.textPrimary,
      ),
      bodySmall: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 1.35,
        color: tokens.textSecondary,
      ),
      labelLarge: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.2,
        color: tokens.textPrimary,
      ),
    );
  }
}
