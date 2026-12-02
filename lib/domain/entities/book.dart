enum BookFormat { epub, fb2, pdf, txt }

/// File-name prefix used for user-selected covers inside application storage.
/// Imported embedded covers keep their content-hash names, while custom
/// covers need a recognizable prefix so removal is only offered for images
/// chosen by the user.
const customCoverFileNamePrefix = 'custom_';

class Book {
  const Book({
    required this.id,
    required this.contentHash,
    required this.title,
    required this.author,
    required this.format,
    required this.filePath,
    required this.addedAt,
    required this.isFavorite,
    required this.rating,
    required this.totalLocations,
    required this.updatedAt,
    this.coverPath,
    this.lastOpenedAt,
    this.deletedAt,
  });

  final String id;
  final String contentHash;
  final String title;
  final String author;
  final BookFormat format;
  final String filePath;
  final String? coverPath;
  final DateTime addedAt;
  final DateTime? lastOpenedAt;

  /// Soft-delete timestamp. Null means the book is visible in the active
  /// library; non-null means it is in trash.
  final DateTime? deletedAt;
  final bool isFavorite;
  final int rating;
  final int totalLocations;
  final DateTime updatedAt;

  /// Whether [coverPath] points to a user-selected custom cover rather than
  /// a cover extracted from the original book file.
  bool get hasCustomCover {
    final path = coverPath;
    if (path == null || path.isEmpty) {
      return false;
    }
    final fileName = path
        .replaceAll('\\', '/')
        .split('/')
        .where((part) => part.isNotEmpty)
        .lastOrNull;
    return fileName?.startsWith(customCoverFileNamePrefix) ?? false;
  }

  Book copyWith({int? totalLocations}) {
    return Book(
      id: id,
      contentHash: contentHash,
      title: title,
      author: author,
      format: format,
      filePath: filePath,
      coverPath: coverPath,
      addedAt: addedAt,
      lastOpenedAt: lastOpenedAt,
      deletedAt: deletedAt,
      isFavorite: isFavorite,
      rating: rating,
      totalLocations: totalLocations ?? this.totalLocations,
      updatedAt: updatedAt,
    );
  }
}
