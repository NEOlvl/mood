import 'package:material_ui/material_ui.dart';
import 'package:mood/domain/entities/reader_settings.dart';

export 'package:mood/domain/entities/reader_settings.dart' show ReaderThemeKind;

class ReaderThemeTokens extends ThemeExtension<ReaderThemeTokens> {
  const ReaderThemeTokens({
    required this.background,
    required this.surface,
    required this.border,
    required this.primary,
    required this.textPrimary,
    required this.textSecondary,
    required this.focus,
    required this.onPrimary,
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
  );

  static const dark = ReaderThemeTokens(
    background: Color(0xFF241A1D),
    surface: Color(0xFF31242A),
    border: Color(0xFF4A3A40),
    primary: Color(0xFFE2A0AC),
    textPrimary: Color(0xFFEBDDD9),
    textSecondary: Color(0xFFB5A2A2),
    focus: Color(0xFFE2A0AC),
    onPrimary: Color(0xFF241A1D),
  );

  static ReaderThemeTokens forKind(ReaderThemeKind kind) {
    return switch (kind) {
      ReaderThemeKind.light => light,
      ReaderThemeKind.sepia => sepia,
      ReaderThemeKind.dark => dark,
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
    );
  }
}
