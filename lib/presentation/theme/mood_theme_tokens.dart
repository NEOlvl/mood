import 'package:material_ui/material_ui.dart';

class MoodThemeTokens extends ThemeExtension<MoodThemeTokens> {
  const MoodThemeTokens({
    required this.canvas,
    required this.surface,
    required this.accent,
    required this.active,
    required this.highlight,
    required this.textPrimary,
    required this.textSecondary,
    required this.border,
    required this.bookAction,
    required this.bookPill,
    required this.onAction,
    required this.coverPalette,
  });

  static final powderRoseLight = MoodThemeTokens(
    canvas: const Color(0xFFF0E4E1),
    surface: const Color(0xFFF8F0EE),
    accent: const Color(0xFFD9A9A6),
    active: const Color(0xFF8F4E55),
    highlight: const Color(0xFFF0CBA0),
    textPrimary: const Color(0xFF3A2A2D),
    textSecondary: const Color(0xFF6E5655),
    border: const Color(0x1F3A2A2D),
    bookAction: const Color(0xFF7B2741),
    // color-mix(in srgb, #8F4E55 16%, #F8F0EE 84%)
    bookPill: Color.alphaBlend(
      const Color(0x298F4E55),
      const Color(0xFFF8F0EE),
    ),
    onAction: const Color(0xFFFFFFFF),
    // Saturated-but-muted fallback cover colors (deep plums, mauves and
    // wine-adjacent tones), matching the prototype's `book.color` seeds.
    coverPalette: const [
      Color(0xFF9E5264),
      Color(0xFF7A2E35),
      Color(0xFF7B2741),
      Color(0xFF5B3D6D),
      Color(0xFF6E4258),
      Color(0xFF6E1F2D),
      Color(0xFF435A7A),
      Color(0xFF2F5D50),
    ],
  );

  final Color canvas;
  final Color surface;
  final Color accent;
  final Color active;
  final Color highlight;
  final Color textPrimary;
  final Color textSecondary;
  final Color border;
  final Color bookAction;
  final Color bookPill;
  final Color onAction;
  final List<Color> coverPalette;

  @override
  MoodThemeTokens copyWith({
    Color? canvas,
    Color? surface,
    Color? accent,
    Color? active,
    Color? highlight,
    Color? textPrimary,
    Color? textSecondary,
    Color? border,
    Color? bookAction,
    Color? bookPill,
    Color? onAction,
    List<Color>? coverPalette,
  }) {
    return MoodThemeTokens(
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      accent: accent ?? this.accent,
      active: active ?? this.active,
      highlight: highlight ?? this.highlight,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      border: border ?? this.border,
      bookAction: bookAction ?? this.bookAction,
      bookPill: bookPill ?? this.bookPill,
      onAction: onAction ?? this.onAction,
      coverPalette: coverPalette ?? this.coverPalette,
    );
  }

  @override
  MoodThemeTokens lerp(ThemeExtension<MoodThemeTokens>? other, double t) {
    if (other is! MoodThemeTokens) {
      return this;
    }
    return MoodThemeTokens(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      active: Color.lerp(active, other.active, t)!,
      highlight: Color.lerp(highlight, other.highlight, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      border: Color.lerp(border, other.border, t)!,
      bookAction: Color.lerp(bookAction, other.bookAction, t)!,
      bookPill: Color.lerp(bookPill, other.bookPill, t)!,
      onAction: Color.lerp(onAction, other.onAction, t)!,
      coverPalette: t < 0.5 ? coverPalette : other.coverPalette,
    );
  }
}

class MoodLayoutTokens {
  const MoodLayoutTokens._();

  static const screenPadding = 20.0;
  static const screenHeaderTopPadding = 12.0;
  static const compactHeaderTopPadding = 10.0;
  static const homeSearchTopPadding = 14.0;
  static const gridSpacing = 12.0;
  static const sectionSpacing = 24.0;
  static const cardRadius = 18.0;
  static const buttonRadius = 14.0;
  static const coverRadius = 8.0;
  static const navigationRadius = 28.0;
  static const minTapTarget = 44.0;
  static const bottomNavigationHeight = 72.0;
  static const bottomNavigationClearance = 112.0;
}

extension MoodThemeContext on BuildContext {
  MoodThemeTokens get moodTokens =>
      Theme.of(this).extension<MoodThemeTokens>()!;
}
