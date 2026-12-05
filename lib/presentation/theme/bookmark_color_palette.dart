import 'package:material_ui/material_ui.dart';
import 'package:mood/domain/entities/bookmark.dart';

/// Bookmark highlight palette shared by the editor swatches and renderers.
/// The stored hex is portable and displayed exactly as selected.
class MoodBookmarkPalette {
  const MoodBookmarkPalette._();

  static const black = BookmarkColorOption(
    id: 'black',
    hex: Bookmark.classicColor,
    light: Color(0xFF292421),
    dark: Color(0xFF292421),
  );
  static const copper = BookmarkColorOption(
    id: 'copper',
    hex: '#A75F37',
    light: Color(0xFFA75F37),
    dark: Color(0xFFA75F37),
  );
  static const pink = BookmarkColorOption(
    id: 'pink',
    hex: '#CA8E82',
    light: Color(0xFFCA8E82),
    dark: Color(0xFFCA8E82),
  );
  static const tan = BookmarkColorOption(
    id: 'tan',
    hex: '#D9B99F',
    light: Color(0xFFD9B99F),
    dark: Color(0xFFD9B99F),
  );
  static const blush = BookmarkColorOption(
    id: 'blush',
    hex: '#F2D6CE',
    light: Color(0xFFF2D6CE),
    dark: Color(0xFFF2D6CE),
  );
  static const vanilla = BookmarkColorOption(
    id: 'vanilla',
    hex: '#F2E7DD',
    light: Color(0xFFF2E7DD),
    dark: Color(0xFFF2E7DD),
  );
  static const green = BookmarkColorOption(
    id: 'green',
    hex: '#7A958F',
    light: Color(0xFF7A958F),
    dark: Color(0xFF7A958F),
  );
  static const mint = BookmarkColorOption(
    id: 'mint',
    hex: '#BAE0DA',
    light: Color(0xFFBAE0DA),
    dark: Color(0xFFBAE0DA),
  );

  static const classic = black;
  static const options = [
    black,
    copper,
    pink,
    tan,
    blush,
    vanilla,
    green,
    mint,
  ];

  /// Canonical nullable value to persist. Null and the explicit default hex
  /// both mean the first swatch. Values outside the current palette are
  /// retired to the default instead of keeping removed legacy colors visible.
  static String? canonicalStoredColor(String? color) {
    final normalized = normalizeHex(color);
    if (normalized == null || normalized == classic.hex) {
      return null;
    }
    return optionForHex(normalized) == null ? null : normalized;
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
