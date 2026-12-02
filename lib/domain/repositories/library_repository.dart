import 'package:mood/domain/entities/book.dart';
import 'package:mood/domain/entities/reading_progress.dart';

class BookCoverUpdateException implements Exception {
  const BookCoverUpdateException(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract interface class LibraryRepository {
  Stream<List<Book>> watchBooks();

  Stream<List<Book>> watchFavoriteBooks();

  Stream<List<Book>> watchRecentBooks({int limit = 8});

  /// Books currently in trash, most recently deleted first.
  Stream<List<Book>> watchTrashedBooks();

  Stream<Book?> watchBook(String bookId);

  Future<Book?> getBookByContentHash(String contentHash);

  Stream<List<ReadingProgress>> watchReadingProgress();

  Future<ReadingProgress?> getReadingProgress(String bookId);

  Future<void> upsertBook(Book book);

  /// Updates user-editable metadata. When [coverImagePath] is supplied the
  /// image is copied into application-owned cover storage before the row is
  /// updated. When [removeCover] is true the stored cover reference is
  /// cleared, returning the book to its generated fallback cover. Omitting
  /// both cover arguments leaves the current cover untouched.
  Future<void> updateBookDetails({
    required String bookId,
    required String title,
    required String author,
    String? coverImagePath,
    bool removeCover = false,
  });

  Future<void> setFavorite(String bookId, bool isFavorite);

  Future<void> setRating(String bookId, int rating);

  Future<void> markOpened(String bookId, DateTime openedAt);

  /// Moves an active book to trash without deleting its reading data.
  Future<void> softDeleteBook(String bookId);

  /// Restores a trashed book to the active library.
  Future<void> restoreBook(String bookId);

  /// Permanently deletes a trashed book, its reading data and any copied
  /// files owned by the application storage directory.
  Future<void> deleteBookForever(String bookId);

  Future<void> upsertProgress(ReadingProgress progress);
}
