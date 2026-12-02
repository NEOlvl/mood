import 'package:material_ui/material_ui.dart';
import 'package:mood/presentation/theme/reader_theme_tokens.dart';

/// Second-palette ("card") design tokens — the blush/wine-rose palette used
/// by the add-book screen, the reader light theme and the bookmark editor
/// modal (`.s-add`, `.s-reader`, `.bm-editor` in the prototype).
class MoodCardPalette {
  const MoodCardPalette._();

  static const background = Color(0xFFF7ECE8);
  static const surface = Color(0xFFFCF6F3);
  static const border = Color(0xFFE6CFCB);
  static const primary = Color(0xFFA24F5E);
  static const textPrimary = Color(0xFF2E2023);
  static const textSecondary = Color(0xFF7A6465);
  static const onPrimary = Color(0xFFFFFFFF);

  /// The bookmark editor modal always uses the light card palette, even when
  /// opened from library screens (per `.bm-editor` in the prototype).
  static const readerTokens = ReaderThemeTokens(
    background: background,
    surface: surface,
    border: border,
    primary: primary,
    textPrimary: textPrimary,
    textSecondary: textSecondary,
    focus: primary,
    onPrimary: onPrimary,
    accent: primary,
    onAccent: onPrimary,
  );
}
