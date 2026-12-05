// ignore_for_file: prefer_initializing_formals
// The public constructor argument is named `color` for compatibility with
// existing callers, while the private field preserves nullable storage semantics.

class Bookmark {
  const Bookmark({
    required this.id,
    required this.bookId,
    required this.chapterIndex,
    required this.location,
    required this.createdAt,
    required this.updatedAt,
    String? color,
    this.quoteText,
    this.note,
    this.title,
    this.page,
    this.chapterTitle,
  }) : _color = color;

  /// Default unified bookmark color. A null persisted color means the first
  /// swatch of the current bookmark palette should be used.
  static const classicColor = '#292421';

  final String id;
  final String bookId;
  final int chapterIndex;
  final String location;
  final String? quoteText;
  final String? note;
  final String? title;

  /// Raw nullable color value stored in the database. Null is not an
  /// incomplete value: it explicitly means [classicColor].
  final String? _color;

  final int? page;
  final String? chapterTitle;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Effective color for legacy UI consumers that expect a non-null value.
  String get color => _color ?? classicColor;

  /// Nullable color as stored at the data boundary. Null means the classic
  /// unified bookmark color rather than a custom palette color.
  String? get colorOrNull => _color;

  bool get usesClassicColor => _color == null;
}
