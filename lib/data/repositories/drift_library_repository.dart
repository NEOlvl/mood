import 'dart:io';

import 'package:drift/drift.dart';
import 'package:mood/data/database/app_database.dart' as db;
import 'package:mood/domain/entities/book.dart';
import 'package:mood/domain/entities/reading_progress.dart';
import 'package:mood/domain/repositories/library_repository.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class DriftLibraryRepository implements LibraryRepository {
  DriftLibraryRepository(
    this._database, {
    Future<Directory> Function()? applicationSupportDirectory,
  }) : _applicationSupportDirectory =
           applicationSupportDirectory ?? getApplicationSupportDirectory;

  final db.AppDatabase _database;
  final Future<Directory> Function() _applicationSupportDirectory;

  @override
  Stream<List<Book>> watchBooks() {
    final query = _database.select(_database.books)
      ..where((table) => table.deletedAt.isNull())
      ..orderBy([(table) => OrderingTerm.desc(table.addedAt)]);
    return query.watch().map((rows) => rows.map(_mapBook).toList());
  }

  @override
  Stream<List<Book>> watchFavoriteBooks() {
    final query = _database.select(_database.books)
      ..where(
        (table) => table.isFavorite.equals(true) & table.deletedAt.isNull(),
      )
      ..orderBy([(table) => OrderingTerm.desc(table.updatedAt)]);
    return query.watch().map((rows) => rows.map(_mapBook).toList());
  }

  @override
  Stream<List<Book>> watchRecentBooks({int limit = 8}) {
    final query = _database.select(_database.books)
      ..where(
        (table) => table.lastOpenedAt.isNotNull() & table.deletedAt.isNull(),
      )
      ..orderBy([(table) => OrderingTerm.desc(table.lastOpenedAt)])
      ..limit(limit);
    return query.watch().map((rows) => rows.map(_mapBook).toList());
  }

  @override
  Stream<List<Book>> watchTrashedBooks() {
    final query = _database.select(_database.books)
      ..where((table) => table.deletedAt.isNotNull())
      ..orderBy([(table) => OrderingTerm.desc(table.deletedAt)]);
    return query.watch().map((rows) => rows.map(_mapBook).toList());
  }

  @override
  Stream<Book?> watchBook(String bookId) {
    final query = _database.select(_database.books)
      ..where((table) => table.id.equals(bookId) & table.deletedAt.isNull());
    return query.watchSingleOrNull().map(
      (row) => row == null ? null : _mapBook(row),
    );
  }

  @override
  Future<Book?> getBookByContentHash(String contentHash) {
    final query = _database.select(_database.books)
      ..where(
        (table) =>
            table.contentHash.equals(contentHash) & table.deletedAt.isNull(),
      );
    return query.getSingleOrNull().then(
      (row) => row == null ? null : _mapBook(row),
    );
  }

  @override
  Stream<List<ReadingProgress>> watchReadingProgress() {
    final query =
        _database.select(_database.readingProgressEntries).join([
            innerJoin(
              _database.books,
              _database.books.id.equalsExp(
                _database.readingProgressEntries.bookId,
              ),
            ),
          ])
          ..where(_database.books.deletedAt.isNull())
          ..orderBy([
            OrderingTerm.desc(_database.readingProgressEntries.updatedAt),
          ]);
    return query.watch().map(
      (rows) => rows
          .map(
            (row) =>
                _mapProgress(row.readTable(_database.readingProgressEntries)),
          )
          .toList(),
    );
  }

  @override
  Future<ReadingProgress?> getReadingProgress(String bookId) async {
    final query =
        _database.select(_database.readingProgressEntries).join([
            innerJoin(
              _database.books,
              _database.books.id.equalsExp(
                _database.readingProgressEntries.bookId,
              ),
            ),
          ])
          ..where(_database.readingProgressEntries.bookId.equals(bookId))
          ..where(_database.books.deletedAt.isNull());
    final row = await query.getSingleOrNull();
    return row == null
        ? null
        : _mapProgress(row.readTable(_database.readingProgressEntries));
  }

  @override
  Future<void> upsertBook(Book book) {
    return _database
        .into(_database.books)
        .insertOnConflictUpdate(_toBookCompanion(book));
  }

  @override
  Future<void> updateBookDetails({
    required String bookId,
    required String title,
    required String author,
    String? coverImagePath,
    bool removeCover = false,
  }) async {
    final normalizedTitle = title.trim();
    if (normalizedTitle.isEmpty) {
      throw ArgumentError.value(title, 'title', 'Book title must not be empty');
    }
    if (coverImagePath != null && removeCover) {
      throw ArgumentError(
        'coverImagePath and removeCover cannot be used together',
      );
    }

    final row = await (_database.select(
      _database.books,
    )..where((table) => table.id.equals(bookId))).getSingleOrNull();
    if (row == null) {
      throw StateError('Book not found: $bookId');
    }

    final updateCover = coverImagePath != null || removeCover;
    String? nextCoverPath;
    if (coverImagePath != null) {
      nextCoverPath = await _copyCustomCover(bookId, coverImagePath);
    }

    final now = DateTime.now().toUtc();
    try {
      await (_database.update(
        _database.books,
      )..where((table) => table.id.equals(bookId))).write(
        db.BooksCompanion(
          title: Value(normalizedTitle),
          author: Value(author.trim()),
          coverPath: updateCover ? Value(nextCoverPath) : const Value.absent(),
          updatedAt: Value(now),
        ),
      );
    } catch (_) {
      if (coverImagePath != null && nextCoverPath != null) {
        await _deleteOwnedFile(nextCoverPath);
      }
      rethrow;
    }

    final previousCoverPath = row.coverPath;
    if (updateCover &&
        previousCoverPath != null &&
        previousCoverPath != nextCoverPath &&
        _isCustomCoverPath(previousCoverPath)) {
      await _deleteOwnedFile(previousCoverPath);
    }
  }

  Future<String> _copyCustomCover(String bookId, String sourcePath) async {
    final source = File(sourcePath);
    if (!await source.exists()) {
      throw const BookCoverUpdateException('Cover image is missing');
    }
    final extension = p
        .extension(sourcePath)
        .replaceFirst('.', '')
        .toLowerCase();
    final declaredExtension = switch (extension) {
      'jpg' || 'jpeg' => 'jpg',
      'png' => 'png',
      _ => null,
    };
    final header = await source
        .openRead(0, 4)
        .expand((chunk) => chunk)
        .toList();
    final isPng =
        header.length >= 4 &&
        header[0] == 0x89 &&
        header[1] == 0x50 &&
        header[2] == 0x4e &&
        header[3] == 0x47;
    final isJpeg =
        header.length >= 3 &&
        header[0] == 0xff &&
        header[1] == 0xd8 &&
        header[2] == 0xff;
    final normalizedExtension =
        declaredExtension ?? (isPng ? 'png' : (isJpeg ? 'jpg' : null));
    if (normalizedExtension == null ||
        (normalizedExtension == 'png' && !isPng) ||
        (normalizedExtension == 'jpg' && !isJpeg)) {
      throw const BookCoverUpdateException(
        'Only valid PNG and JPEG cover images are supported',
      );
    }

    final supportDirectory = await _applicationSupportDirectory();
    final coversDirectory = Directory(
      p.join(supportDirectory.path, 'library', 'covers'),
    );
    await coversDirectory.create(recursive: true);
    final timestamp = DateTime.now().toUtc().millisecondsSinceEpoch;
    final destination = File(
      p.join(
        coversDirectory.path,
        '$customCoverFileNamePrefix${bookId}_$timestamp.$normalizedExtension',
      ),
    );
    final temporary = File('${destination.path}.tmp');
    try {
      if (await temporary.exists()) {
        await temporary.delete();
      }
      await source.copy(temporary.path);
      if (await temporary.length() <= 0) {
        throw const BookCoverUpdateException('Cover image is empty');
      }
      await temporary.rename(destination.path);
    } on BookCoverUpdateException {
      await temporary.delete().catchError((_) => temporary);
      rethrow;
    } catch (error) {
      await temporary.delete().catchError((_) => temporary);
      throw BookCoverUpdateException('Unable to copy cover image: $error');
    }
    return destination.path;
  }

  bool _isCustomCoverPath(String path) {
    final fileName = p.basename(path);
    return fileName.startsWith(customCoverFileNamePrefix);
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
  Future<void> softDeleteBook(String bookId) {
    final now = DateTime.now().toUtc();
    return (_database.update(_database.books)
          ..where((table) => table.id.equals(bookId)))
        .write(db.BooksCompanion(deletedAt: Value(now), updatedAt: Value(now)));
  }

  @override
  Future<void> restoreBook(String bookId) {
    return (_database.update(
      _database.books,
    )..where((table) => table.id.equals(bookId))).write(
      db.BooksCompanion(
        deletedAt: const Value(null),
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }

  @override
  Future<void> deleteBookForever(String bookId) async {
    final row = await (_database.select(
      _database.books,
    )..where((table) => table.id.equals(bookId))).getSingleOrNull();
    if (row == null) {
      return;
    }

    await _database.transaction(() async {
      await (_database.delete(
        _database.bestQuotes,
      )..where((table) => table.bookId.equals(bookId))).go();
      await (_database.delete(
        _database.bookmarks,
      )..where((table) => table.bookId.equals(bookId))).go();
      await (_database.delete(
        _database.readingProgressEntries,
      )..where((table) => table.bookId.equals(bookId))).go();
      await (_database.delete(
        _database.books,
      )..where((table) => table.id.equals(bookId))).go();
    });

    // Imported books and extracted covers are copied into the application
    // support directory. Delete only paths inside that directory; external
    // picker/document locations must never be touched.
    if (!await _hasBookFileReference(row.filePath)) {
      await _deleteOwnedFile(row.filePath);
    }
    final coverPath = row.coverPath;
    if (coverPath != null && !await _hasBookFileReference(coverPath)) {
      await _deleteOwnedFile(coverPath);
    }
  }

  Future<bool> _hasBookFileReference(String path) {
    final query = _database.select(_database.books)
      ..where(
        (table) => table.filePath.equals(path) | table.coverPath.equals(path),
      );
    return query.getSingleOrNull().then((row) => row != null);
  }

  Future<void> _deleteOwnedFile(String? path) async {
    if (path == null || path.trim().isEmpty || path.contains('://')) {
      return;
    }
    try {
      final supportPath = p.normalize(
        (await _applicationSupportDirectory()).absolute.path,
      );
      final targetPath = p.normalize(File(path).absolute.path);
      if (!_isInsideDirectory(supportPath, targetPath)) {
        return;
      }
      final file = File(targetPath);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Permanent library deletion must not fail only because a copied file
      // was already removed manually or is temporarily unavailable.
    }
  }

  bool _isInsideDirectory(String directoryPath, String targetPath) {
    var directory = directoryPath;
    var target = targetPath;
    if (Platform.isWindows) {
      directory = directory.toLowerCase();
      target = target.toLowerCase();
    }
    final prefix = directory.endsWith(p.separator)
        ? directory
        : '$directory${p.separator}';
    return target.startsWith(prefix);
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
      deletedAt: Value(book.deletedAt?.toUtc()),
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
      deletedAt: row.deletedAt,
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
