import 'package:material_ui/material_ui.dart';
import 'package:mood/domain/entities/bookmark.dart';

/// Muted bookmark highlight palette shared by the editor swatches and the
/// EPUB renderer. Persist the canonical light hex; dark variants are display
/// adjustments only, so a bookmark keeps one portable color value.
class MoodBookmarkPalette {
  const MoodBookmarkPalette._();

  static const classic = BookmarkColorOption(
    id: 'classic',
    hex: Bookmark.classicColor,
    light: Color(0xFFA24F5E),
    dark: Color(0xFFC97784),
  );
  static const amber = BookmarkColorOption(
    id: 'amber',
    hex: '#C98F4E',
    light: Color(0xFFC98F4E),
    dark: Color(0xFFDCA76C),
  );
  static const green = BookmarkColorOption(
    id: 'green',
    hex: '#6E8B67',
    light: Color(0xFF6E8B67),
    dark: Color(0xFF8FA987),
  );
  static const blue = BookmarkColorOption(
    id: 'blue',
    hex: '#5B7A99',
    light: Color(0xFF5B7A99),
    dark: Color(0xFF7F9CB8),
  );
  static const teal = BookmarkColorOption(
    id: 'teal',
    hex: '#5F8B87',
    light: Color(0xFF5F8B87),
    dark: Color(0xFF82ABA7),
  );
  static const violet = BookmarkColorOption(
    id: 'violet',
    hex: '#8A6E99',
    light: Color(0xFF8A6E99),
    dark: Color(0xFFAA8DB8),
  );

  static const options = [classic, amber, green, blue, teal, violet];

  /// Canonical nullable value to persist. Null and the explicit classic hex
  /// both mean the first/classic swatch. Valid legacy custom colors are
  /// preserved even though they are outside the current picker palette.
  static String? canonicalStoredColor(String? color) {
    final normalized = normalizeHex(color);
    if (normalized == null || normalized == classic.hex) {
      return null;
    }
    return normalized;
  }

  static String? normalizeHex(String? color) {
    final trimmed = color?.trim() ?? '';
    if (trimmed.isEmpty) {
      return null;
    }
    final withoutHash = trimmed.startsWith('#')
        ? trimmed.substring(1)
        : trimmed;
    if (withoutHash.length != 6) {
      return null;
    }
    if (int.tryParse(withoutHash, radix: 16) == null) {
      return null;
    }
    return '#${withoutHash.toUpperCase()}';
  }

  static BookmarkColorOption? optionForHex(String? color) {
    final normalized = normalizeHex(color) ?? classic.hex;
    for (final option in options) {
      if (option.hex == normalized) {
        return option;
      }
    }
    return null;
  }
}

class BookmarkColorOption {
  const BookmarkColorOption({
    required this.id,
    required this.hex,
    required this.light,
    required this.dark,
  });

  final String id;
  final String hex;
  final Color light;
  final Color dark;

  Color displayColor({required bool darkTheme}) => darkTheme ? dark : light;
}
