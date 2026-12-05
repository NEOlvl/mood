import 'package:material_ui/material_ui.dart';
import 'package:mood/domain/entities/reader_settings.dart';

export 'package:mood/domain/entities/reader_settings.dart' show ReaderThemeKind;

class ReaderThemeTokens extends ThemeExtension<ReaderThemeTokens> {
  /// Fixed prototype colors for the floating selection action.
  static const selectionPill = Color(0xFFA24F5E);
  static const selectionPillIcon = Color(0xFFF0CBA0);
  static const selectionPillText = Color(0xFFFFFFFF);
  static const selectionPillShadow = Color(0x472E2023);

  /// rgba(46,32,35,.08), the intentionally light sheet scrim shared by all
  /// reader themes in the prototype.
  static const sheetScrim = Color(0x142E2023);

  const ReaderThemeTokens({
    required this.background,
    required this.surface,
    required this.border,
    required this.primary,
    required this.textPrimary,
    required this.textSecondary,
    required this.focus,
    required this.onPrimary,
    required this.accent,
    required this.onAccent,
  });

  static const light = ReaderThemeTokens(
    background: Color(0xFFF7ECE8),
    surface: Color(0xFFFCF6F3),
    border: Color(0xFFE6CFCB),
    primary: Color(0xFFA24F5E),
    textPrimary: Color(0xFF2E2023),
    textSecondary: Color(0xFF7A6465),
    focus: Color(0xFFA24F5E),
    onPrimary: Color(0xFFFFFFFF),
    accent: Color(0xFFA24F5E),
    onAccent: Color(0xFFFFFFFF),
  );

  static const sepia = ReaderThemeTokens(
    background: Color(0xFFF3E6D3),
    surface: Color(0xFFF9F0E2),
    border: Color(0xFFE0CDB2),
    primary: Color(0xFFA24F5E),
    textPrimary: Color(0xFF3E2C25),
    textSecondary: Color(0xFF705B4E),
    focus: Color(0xFFA24F5E),
    onPrimary: Color(0xFFFFFFFF),
    accent: Color(0xFFA24F5E),
    onAccent: Color(0xFFFFFFFF),
  );

  static const dark = ReaderThemeTokens(
    background: Color(0xFF241A1D),
    surface: Color(0xFF31242A),
    border: Color(0xFF4A3A40),
    primary: Color(0xFFE2A0AC),
    textPrimary: Color(0xFFEBDDD9),
    textSecondary: Color(0xFFB5A2A2),
    focus: Color(0xFFE2A0AC),
    onPrimary: Color(0xFF2A1519),
    accent: Color(0xFFE2A0AC),
    onAccent: Color(0xFF241A1D),
  );

  static ReaderThemeTokens forKind(
    ReaderThemeKind kind, {
    String? appThemeId,
  }) {
    // Kept as identifiers rather than importing MoodThemeCatalog: the app
    // theme tokens already depend on this file, so a catalog import here would
    // create a circular theme dependency.
    return switch (appThemeId) {
      'ice' => _neutralTheme(
        kind == ReaderThemeKind.sepia ? ReaderThemeKind.light : kind,
      ),
      'blue-night' => _neutralTheme(
        kind == ReaderThemeKind.sepia ? ReaderThemeKind.dark : kind,
      ),
      _ => switch (kind) {
        ReaderThemeKind.light => light,
        ReaderThemeKind.sepia => sepia,
        ReaderThemeKind.dark => dark,
      },
    };
  }

  static ReaderThemeTokens _neutralTheme(ReaderThemeKind kind) {
    const slate = Color(0xFF2A3947);
    const slateLight = Color(0xFFDCE5EE);
    const copper = Color(0xFFA75F37);
    const copperLight = Color(0xFFC8956B);
    return switch (kind) {
      ReaderThemeKind.light => const ReaderThemeTokens(
        background: Color(0xFFF5F7F9),
        surface: Color(0xFFFFFFFF),
        border: Color(0xFFDDE3E9),
        primary: slate,
        textPrimary: Color(0xFF151B21),
        textSecondary: Color(0xFF4F5B67),
        focus: slate,
        onPrimary: Color(0xFFFFFFFF),
        accent: copper,
        onAccent: Color(0xFFFFFFFF),
      ),
      ReaderThemeKind.sepia => const ReaderThemeTokens(
        background: Color(0xFFF1E8DA),
        surface: Color(0xFFF7F0E4),
        border: Color(0xFFDDD1BD),
        primary: slate,
        textPrimary: Color(0xFF2E2A24),
        textSecondary: Color(0xFF6A6256),
        focus: slate,
        onPrimary: Color(0xFFFFFFFF),
        accent: copper,
        onAccent: Color(0xFFFFFFFF),
      ),
      ReaderThemeKind.dark => const ReaderThemeTokens(
        background: Color(0xFF0F1318),
        surface: Color(0xFF181D24),
        border: Color(0xFF2B333D),
        primary: slateLight,
        textPrimary: Color(0xFFEEF2F6),
        textSecondary: Color(0xFF9AA6B2),
        focus: Color(0xFF8FB4D9),
        onPrimary: Color(0xFF10151B),
        accent: copperLight,
        onAccent: Color(0xFF14110F),
      ),
    };
  }

  final Color background;
  final Color surface;
  final Color border;
  final Color primary;
  final Color textPrimary;
  final Color textSecondary;
  final Color focus;
  final Color onPrimary;

  /// Accent used in dark themes for progress fills, slider thumbs, TOC
  /// numbers and bookmark highlights (`#E2A0AC`); equal to [primary] in
  /// light themes.
  final Color accent;
  final Color onAccent;

  @override
  ReaderThemeTokens copyWith({
    Color? background,
    Color? surface,
    Color? border,
    Color? primary,
    Color? textPrimary,
    Color? textSecondary,
    Color? focus,
    Color? onPrimary,
    Color? accent,
    Color? onAccent,
  }) {
    return ReaderThemeTokens(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      border: border ?? this.border,
      primary: primary ?? this.primary,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      focus: focus ?? this.focus,
      onPrimary: onPrimary ?? this.onPrimary,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
    );
  }

  @override
  ReaderThemeTokens lerp(ThemeExtension<ReaderThemeTokens>? other, double t) {
    if (other is! ReaderThemeTokens) {
      return this;
    }
    return ReaderThemeTokens(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      border: Color.lerp(border, other.border, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      focus: Color.lerp(focus, other.focus, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
    );
  }
}
