import 'package:mood/domain/entities/book.dart';
import 'package:mood/domain/entities/reading_progress.dart';

abstract interface class LibraryRepository {
  Stream<List<Book>> watchBooks();

  Stream<List<Book>> watchFavoriteBooks();

  Stream<List<Book>> watchRecentBooks({int limit = 8});

  Stream<Book?> watchBook(String bookId);

  Future<Book?> getBookByContentHash(String contentHash);

  Stream<List<ReadingProgress>> watchReadingProgress();

  Future<ReadingProgress?> getReadingProgress(String bookId);

  Future<void> upsertBook(Book book);

  Future<void> setFavorite(String bookId, bool isFavorite);

  Future<void> setRating(String bookId, int rating);

  Future<void> markOpened(String bookId, DateTime openedAt);

  Future<void> upsertProgress(ReadingProgress progress);
}
