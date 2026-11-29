class ReadingProgress {
  const ReadingProgress({
    required this.bookId,
    required this.location,
    required this.percent,
    required this.chapterIndex,
    required this.updatedAt,
  });

  final String bookId;
  final String location;
  final double percent;
  final int chapterIndex;
  final DateTime updatedAt;
}
