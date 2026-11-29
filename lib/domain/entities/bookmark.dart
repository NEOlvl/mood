class Bookmark {
  const Bookmark({
    required this.id,
    required this.bookId,
    required this.chapterIndex,
    required this.location,
    required this.color,
    required this.createdAt,
    required this.updatedAt,
    this.quoteText,
    this.note,
    this.title,
    this.page,
    this.chapterTitle,
  });

  final String id;
  final String bookId;
  final int chapterIndex;
  final String location;
  final String? quoteText;
  final String? note;
  final String? title;
  final String color;
  final int? page;
  final String? chapterTitle;
  final DateTime createdAt;
  final DateTime updatedAt;
}
