/// Utilities for combining a synthetic chapter number with the book's own
/// chapter title without producing labels such as «Глава 2 · Глава 1 …».
library;

final RegExp _numericChapterPrefix = RegExp(
  r'^\s*(?:глава|chapter)\s+\d+(?![\d\p{L}])',
  caseSensitive: false,
  unicode: true,
);

/// Whether [title] already starts with an explicit numeric chapter marker.
///
/// This intentionally requires the number: a title that merely starts with
/// the word «Глава» (for example, «Глава вторая») is not treated as a
/// duplicate of the generated «Глава N» prefix.
bool hasNumericChapterPrefix(String title) {
  return _numericChapterPrefix.hasMatch(title);
}

/// Formats the shared reader/bookmark chapter heading.
///
/// Titles normally become «Глава N · Title». If the book's own title already
/// carries a numeric «Глава M»/«Chapter M» prefix, the title is authoritative
/// and is shown unchanged even when M differs from the spine-derived N —
/// displaying two contradictory numbers is worse than trusting the book.
String formatChapterLabel({
  required int chapterNumber,
  required String? chapterTitle,
  required String Function(int chapterNumber) chapterLabel,
  required String Function(int chapterNumber, String title) chapterLabelTitled,
}) {
  final title = chapterTitle?.trim() ?? '';
  if (title.isEmpty) {
    return chapterLabel(chapterNumber);
  }
  if (hasNumericChapterPrefix(title)) {
    return title;
  }
  return chapterLabelTitled(chapterNumber, title);
}
