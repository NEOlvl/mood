import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Brightness;
import 'package:mood/presentation/theme/mood_theme_catalog.dart';
import 'package:mood/presentation/theme/mood_theme_factory.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';
import 'package:mood/presentation/theme/reader_theme_tokens.dart';

void main() {
  test(
    'library and reader tokens are exposed through ThemeData extensions',
    () {
      final theme = MoodThemeFactory.resolve(
        themeId: MoodThemeCatalog.fallbackThemeId,
        brightness: Brightness.light,
      );

      expect(theme.extension<MoodThemeTokens>(), isNotNull);
      expect(theme.extension<ReaderThemeTokens>(), isNotNull);
      expect(
        theme.scaffoldBackgroundColor,
        MoodThemeTokens.powderRoseLight.canvas,
      );
    },
  );

  test('unknown theme identifiers fall back to the v1 theme', () {
    final resolved = MoodThemeCatalog.resolve('unknown-theme');

    expect(resolved.id, MoodThemeCatalog.fallbackThemeId);
    expect(resolved.light, MoodThemeTokens.powderRoseLight);
  });

  test('reader themes are resolved by kind', () {
    expect(
      ReaderThemeTokens.forKind(ReaderThemeKind.light),
      ReaderThemeTokens.light,
    );
    expect(
      ReaderThemeTokens.forKind(ReaderThemeKind.sepia),
      ReaderThemeTokens.sepia,
    );
    expect(
      ReaderThemeTokens.forKind(ReaderThemeKind.dark),
      ReaderThemeTokens.dark,
    );
  });
}
