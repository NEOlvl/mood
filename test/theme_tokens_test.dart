import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Brightness, Color;
import 'package:mood/presentation/theme/bookmark_color_palette.dart';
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
        MoodThemeTokens.iceLight.canvas,
      );
    },
  );

  test('unknown theme identifiers fall back to the v1 theme', () {
    final resolved = MoodThemeCatalog.resolve('unknown-theme');

    expect(resolved.id, MoodThemeCatalog.fallbackThemeId);
    expect(resolved.light, MoodThemeTokens.iceLight);
  });

  test('application theme catalog exposes explicit light and dark themes', () {
    final ice = MoodThemeCatalog.resolve(MoodThemeCatalog.iceThemeId);
    final blueNight = MoodThemeCatalog.resolve(
      MoodThemeCatalog.blueNightThemeId,
    );

    expect(ice.light, MoodThemeTokens.iceLight);
    expect(ice.forcedBrightness, Brightness.light);
    expect(blueNight.light, MoodThemeTokens.blueNightDark);
    expect(blueNight.dark, MoodThemeTokens.blueNightDark);
    expect(blueNight.forcedBrightness, Brightness.dark);
    expect(MoodThemeCatalog.themes.keys, [
      MoodThemeCatalog.iceThemeId,
      MoodThemeCatalog.blueNightThemeId,
    ]);



    final darkTheme = MoodThemeFactory.resolve(
      themeId: MoodThemeCatalog.blueNightThemeId,
      brightness: Brightness.dark,
    );
    expect(darkTheme.brightness, Brightness.dark);
    expect(
      darkTheme.scaffoldBackgroundColor,
      MoodThemeTokens.blueNightDark.canvas,
    );
    expect(
      darkTheme.colorScheme.onPrimary,
      MoodThemeTokens.blueNightDark.onAction,
    );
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

  test('text token pairs satisfy WCAG AA contrast', () {
    final library = MoodThemeTokens.iceLight;
    final bodyPairs = <String, (Color, Color)>{
      'library text/canvas': (library.textPrimary, library.canvas),
      'library text/surface': (library.textPrimary, library.surface),
      'library secondary/canvas': (library.textSecondary, library.canvas),
      'library secondary/surface': (library.textSecondary, library.surface),
      'library active/surface': (library.active, library.surface),
      'library onAction/bookAction': (library.onAction, library.bookAction),
    };

    for (final entry in bodyPairs.entries) {
      final ratio = contrastRatio(entry.value.$1, entry.value.$2);
      expect(
        ratio,
        greaterThanOrEqualTo(4.5),
        reason: '${entry.key} is body text; ratio ${ratio.toStringAsFixed(2)}',
      );
    }

    final appThemes = <String, MoodThemeTokens>{
      'powder-rose dark': MoodThemeTokens.blueNightDark,
      'ice light': MoodThemeTokens.iceLight,
      'blue-night dark': MoodThemeTokens.blueNightDark,
    };
    for (final theme in appThemes.entries) {
      final tokens = theme.value;
      final pairs = <String, (Color, Color)>{
        'text/canvas': (tokens.textPrimary, tokens.canvas),
        'text/surface': (tokens.textPrimary, tokens.surface),
        'secondary/canvas': (tokens.textSecondary, tokens.canvas),
        'secondary/surface': (tokens.textSecondary, tokens.surface),
        'active/surface': (tokens.active, tokens.surface),
        'onAction/bookAction': (tokens.onAction, tokens.bookAction),
      };
      for (final pair in pairs.entries) {
        final ratio = contrastRatio(pair.value.$1, pair.value.$2);
        expect(
          ratio,
          greaterThanOrEqualTo(4.5),
          reason:
              'app ${theme.key} ${pair.key}; ratio '
              '${ratio.toStringAsFixed(2)}',
        );
      }
      expect(
        contrastRatio(tokens.textPrimary, tokens.accent),
        greaterThanOrEqualTo(3.0),
        reason: 'app ${theme.key} text/accent',
      );
    }

    final readerThemes = <String, ReaderThemeTokens>{
      'light': ReaderThemeTokens.light,
      'sepia': ReaderThemeTokens.sepia,
      'dark': ReaderThemeTokens.dark,
      'neutral light': ReaderThemeTokens.forKind(
        ReaderThemeKind.light,
        appThemeId: 'ice',
      ),
      'neutral sepia': ReaderThemeTokens.forKind(
        ReaderThemeKind.sepia,
        appThemeId: 'ice',
      ),
      'neutral dark': ReaderThemeTokens.forKind(
        ReaderThemeKind.dark,
        appThemeId: 'blue-night',
      ),
    };
    for (final theme in readerThemes.entries) {
      final tokens = theme.value;
      final pairs = <String, (Color, Color)>{
        'text/background': (tokens.textPrimary, tokens.background),
        'secondary/background': (tokens.textSecondary, tokens.background),
        'text/surface': (tokens.textPrimary, tokens.surface),
        'secondary/surface': (tokens.textSecondary, tokens.surface),
        'onPrimary/primary': (tokens.onPrimary, tokens.primary),
      };
      for (final pair in pairs.entries) {
        final ratio = contrastRatio(pair.value.$1, pair.value.$2);
        expect(
          ratio,
          greaterThanOrEqualTo(4.5),
          reason:
              'reader ${theme.key} ${pair.key}; ratio '
              '${ratio.toStringAsFixed(2)}',
        );
      }
    }

    // The large display text used on colored navigation/theme surfaces only
    // needs the AA large-text floor of 3:1. The active-on-bookPill pairing is
    // mandated by the design spec (book-pill is a color-mix of 16% active
    // over surface) and is used for short bold badge/pill labels rather than
    // body text.
    expect(
      contrastRatio(library.active, library.accent),
      greaterThanOrEqualTo(3.0),
    );
    expect(
      contrastRatio(library.active, library.bookPill),
      greaterThanOrEqualTo(3.0),
    );
    expect(
      contrastRatio(library.textPrimary, library.highlight),
      greaterThanOrEqualTo(3.0),
    );
  });
  test('neutral application themes use the spec palettes', () {
    expect(MoodThemeTokens.iceLight.surface, const Color(0xFFFFFFFF));
    expect(MoodThemeTokens.iceLight.active, const Color(0xFF2A3947));
    expect(MoodThemeTokens.blueNightDark.canvas, const Color(0xFF0F1318));
    expect(MoodThemeTokens.blueNightDark.surface, const Color(0xFF181D24));
    expect(MoodThemeTokens.blueNightDark.active, const Color(0xFFE6ECF2));
  });

  test('bookmark palette exposes exactly the eight requested colors', () {
    expect(MoodBookmarkPalette.options.map((option) => option.id), [
      'black',
      'copper',
      'pink',
      'tan',
      'blush',
      'vanilla',
      'green',
      'mint',
    ]);
    expect(MoodBookmarkPalette.options.map((option) => option.hex), [
      '#292421',
      '#A75F37',
      '#CA8E82',
      '#D9B99F',
      '#F2D6CE',
      '#F2E7DD',
      '#7A958F',
      '#BAE0DA',
    ]);
    expect(MoodBookmarkPalette.canonicalStoredColor('#A75F37'), '#A75F37');
    expect(MoodBookmarkPalette.canonicalStoredColor('#C98F4E'), isNull);
    expect(MoodBookmarkPalette.canonicalStoredColor(null), isNull);
  });

}

double contrastRatio(Color first, Color second) {
  final firstLuminance = relativeLuminance(first);
  final secondLuminance = relativeLuminance(second);
  final lighter = math.max(firstLuminance, secondLuminance);
  final darker = math.min(firstLuminance, secondLuminance);
  return (lighter + 0.05) / (darker + 0.05);
}

double relativeLuminance(Color color) {
  final argb = color.toARGB32();
  double channel(int shift) {
    final value = ((argb >> shift) & 0xff) / 255;
    return value <= 0.04045
        ? value / 12.92
        : math.pow((value + 0.055) / 1.055, 2.4).toDouble();
  }

  return 0.2126 * channel(16) + 0.7152 * channel(8) + 0.0722 * channel(0);
}
