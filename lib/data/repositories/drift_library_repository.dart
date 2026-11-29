import 'package:drift/drift.dart';
import 'package:mood/data/database/app_database.dart' as db;
import 'package:mood/domain/entities/book.dart';
import 'package:mood/domain/entities/reading_progress.dart';
import 'package:mood/domain/repositories/library_repository.dart';

class DriftLibraryRepository implements LibraryRepository {
  const DriftLibraryRepository(this._database);

  final db.AppDatabase _database;

  @override
  Stream<List<Book>> watchBooks() {
    final query = _database.select(_database.books)
      ..orderBy([(table) => OrderingTerm.desc(table.addedAt)]);
    return query.watch().map((rows) => rows.map(_mapBook).toList());
  }

  @override
  Stream<List<Book>> watchFavoriteBooks() {
    final query = _database.select(_database.books)
      ..where((table) => table.isFavorite.equals(true))
      ..orderBy([(table) => OrderingTerm.desc(table.updatedAt)]);
    return query.watch().map((rows) => rows.map(_mapBook).toList());
  }

  @override
  Stream<List<Book>> watchRecentBooks({int limit = 8}) {
    final query = _database.select(_database.books)
      ..where((table) => table.lastOpenedAt.isNotNull())
      ..orderBy([(table) => OrderingTerm.desc(table.lastOpenedAt)])
      ..limit(limit);
    return query.watch().map((rows) => rows.map(_mapBook).toList());
  }

  @override
  Stream<Book?> watchBook(String bookId) {
    final query = _database.select(_database.books)
      ..where((table) => table.id.equals(bookId));
    return query.watchSingleOrNull().map(
      (row) => row == null ? null : _mapBook(row),
    );
  }

  @override
  Future<Book?> getBookByContentHash(String contentHash) {
    final query = _database.select(_database.books)
      ..where((table) => table.contentHash.equals(contentHash));
    return query.getSingleOrNull().then(
      (row) => row == null ? null : _mapBook(row),
    );
  }

  @override
  Stream<List<ReadingProgress>> watchReadingProgress() {
    final query = _database.select(_database.readingProgressEntries)
      ..orderBy([(table) => OrderingTerm.desc(table.updatedAt)]);
    return query.watch().map((rows) => rows.map(_mapProgress).toList());
  }

  @override
  Future<ReadingProgress?> getReadingProgress(String bookId) {
    final query = _database.select(_database.readingProgressEntries)
      ..where((table) => table.bookId.equals(bookId));
    return query.getSingleOrNull().then(
      (row) => row == null ? null : _mapProgress(row),
    );
  }

  @override
  Future<void> upsertBook(Book book) {
    return _database
        .into(_database.books)
        .insertOnConflictUpdate(_toBookCompanion(book));
  }

  @override
  Future<void> setFavorite(String bookId, bool isFavorite) {
    return (_database.update(
      _database.books,
    )..where((table) => table.id.equals(bookId))).write(
      db.BooksCompanion(
        isFavorite: Value(isFavorite),
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }

  @override
  Future<void> setRating(String bookId, int rating) {
    final normalizedRating = rating.clamp(0, 5);
    return (_database.update(
      _database.books,
    )..where((table) => table.id.equals(bookId))).write(
      db.BooksCompanion(
        rating: Value(normalizedRating),
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }

  @override
  Future<void> markOpened(String bookId, DateTime openedAt) {
    return (_database.update(
      _database.books,
    )..where((table) => table.id.equals(bookId))).write(
      db.BooksCompanion(
        lastOpenedAt: Value(openedAt.toUtc()),
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }

  @override
  Future<void> upsertProgress(ReadingProgress progress) {
    return _database
        .into(_database.readingProgressEntries)
        .insertOnConflictUpdate(
          db.ReadingProgressEntriesCompanion(
            bookId: Value(progress.bookId),
            location: Value(progress.location),
            percent: Value(progress.percent.clamp(0.0, 1.0).toDouble()),
            chapterIndex: Value(progress.chapterIndex),
            updatedAt: Value(progress.updatedAt.toUtc()),
          ),
        );
  }

  db.BooksCompanion _toBookCompanion(Book book) {
    return db.BooksCompanion(
      id: Value(book.id),
      contentHash: Value(book.contentHash),
      title: Value(book.title),
      author: Value(book.author),
      format: Value(book.format.name),
      filePath: Value(book.filePath),
      coverPath: Value(book.coverPath),
      addedAt: Value(book.addedAt.toUtc()),
      lastOpenedAt: Value(book.lastOpenedAt?.toUtc()),
      isFavorite: Value(book.isFavorite),
      rating: Value(book.rating.clamp(0, 5)),
      totalLocations: Value(book.totalLocations),
      updatedAt: Value(book.updatedAt.toUtc()),
    );
  }

  Book _mapBook(db.Book row) {
    return Book(
      id: row.id,
      contentHash: row.contentHash,
      title: row.title,
      author: row.author,
      format: _formatFromStorage(row.format),
      filePath: row.filePath,
      coverPath: row.coverPath,
      addedAt: row.addedAt,
      lastOpenedAt: row.lastOpenedAt,
      isFavorite: row.isFavorite,
      rating: row.rating,
      totalLocations: row.totalLocations,
      updatedAt: row.updatedAt,
    );
  }

  ReadingProgress _mapProgress(db.ReadingProgressEntry row) {
    return ReadingProgress(
      bookId: row.bookId,
      location: row.location,
      percent: row.percent,
      chapterIndex: row.chapterIndex,
      updatedAt: row.updatedAt,
    );
  }

  BookFormat _formatFromStorage(String value) {
    for (final format in BookFormat.values) {
      if (format.name == value) {
        return format;
      }
    }
    return BookFormat.epub;
  }
}
