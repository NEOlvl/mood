class BestQuote {
  const BestQuote({
    required this.id,
    required this.bookId,
    required this.bookmarkId,
    required this.position,
    required this.updatedAt,
  });

  static const maxPerBook = 3;

  final String id;
  final String bookId;
  final String bookmarkId;
  final int position;
  final DateTime updatedAt;
}
