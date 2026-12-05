import 'package:material_ui/material_ui.dart';
import 'package:mood/presentation/theme/reader_theme_tokens.dart';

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

  /// «Ночная пудра» — dark mode of powder-rose. Warm rose-brown surfaces
  /// shared with the dark reader theme, accents inverted to lighter values.
  static final powderRoseDark = MoodThemeTokens(
    canvas: const Color(0xFF241A1D),
    surface: const Color(0xFF31242A),
    accent: const Color(0xFF5A3C45),
    active: const Color(0xFFE2A0AC),
    highlight: const Color(0xFFE3B98A),
    textPrimary: const Color(0xFFF1E4E0),
    textSecondary: const Color(0xFFBBA6A6),
    border: const Color(0x1FF1E4E0),
    bookAction: const Color(0xFFD98A98),
    bookPill: const Color(0xFF4D383F),
    onAction: const Color(0xFF2A1519),
    coverPalette: const [
      Color(0xFFA85A6D),
      Color(0xFF8A3A42),
      Color(0xFF8A3050),
      Color(0xFF69477B),
      Color(0xFF7C4D66),
      Color(0xFF7E2838),
      Color(0xFF4D6890),
      Color(0xFF37695A),
    ],
  );

  /// «Белая Лёд» — neutral light theme: cool white-blue surfaces,
  /// slate primary, copper highlight.
  static final iceLight = MoodThemeTokens(
    canvas: const Color(0xFFF5F7F9),
    surface: const Color(0xFFFFFFFF),
    accent: const Color(0xFFDDE3E9),
    active: const Color(0xFF2A3947),
    highlight: const Color(0xFFA75F37),
    textPrimary: const Color(0xFF151B21),
    textSecondary: const Color(0xFF4F5B67),
    border: const Color(0x1F151B21),
    bookAction: const Color(0xFF2A3947),
    bookPill: const Color(0xFFDDDFE2),
    onAction: const Color(0xFFFFFFFF),
    coverPalette: neutralCoverPalette,
  );

  /// «Чёрная Синий мрак» — neutral dark theme: deep blue-black surfaces,
  /// light slate primary, lighter copper highlight.
  static final blueNightDark = MoodThemeTokens(
    canvas: const Color(0xFF0F1318),
    surface: const Color(0xFF181D24),
    accent: const Color(0xFF262D37),
    active: const Color(0xFFE6ECF2),
    highlight: const Color(0xFFC8956B),
    textPrimary: const Color(0xFFEEF2F6),
    textSecondary: const Color(0xFF9AA6B2),
    border: const Color(0x19FFFFFF),
    bookAction: const Color(0xFFDCE5EE),
    bookPill: const Color(0xFF393E45),
    onAction: const Color(0xFF10151B),
    coverPalette: neutralCoverPalette,
  );

  /// Shared muted cover palette of the neutral themes.
  static const neutralCoverPalette = [
    Color(0xFF5B4A6B),
    Color(0xFF3F5A6B),
    Color(0xFF2F5D50),
    Color(0xFF7A4B3A),
    Color(0xFF6B3F4A),
    Color(0xFF46525F),
    Color(0xFF5E5A3A),
    Color(0xFF3A3F6B),
  ];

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

extension MoodReaderTokensAdapter on MoodThemeTokens {
  ReaderThemeTokens toReaderTokens() {
    return ReaderThemeTokens(
      background: canvas,
      surface: surface,
      border: border,
      primary: bookAction,
      textPrimary: textPrimary,
      textSecondary: textSecondary,
      focus: active,
      onPrimary: onAction,
      accent: bookAction,
      onAccent: onAction,
    );
  }
}
