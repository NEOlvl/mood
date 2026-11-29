enum BookFormat { epub, fb2, pdf }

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
  final bool isFavorite;
  final int rating;
  final int totalLocations;
  final DateTime updatedAt;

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
      isFavorite: isFavorite,
      rating: rating,
      totalLocations: totalLocations ?? this.totalLocations,
      updatedAt: updatedAt,
    );
  }
}
