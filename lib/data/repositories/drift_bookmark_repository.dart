import 'package:drift/drift.dart';
import 'package:mood/data/database/app_database.dart' as db;
import 'package:mood/domain/entities/bookmark.dart';
import 'package:mood/domain/repositories/bookmark_repository.dart';

class DriftBookmarkRepository implements BookmarkRepository {
  const DriftBookmarkRepository(this._database);

  final db.AppDatabase _database;

  @override
  Stream<List<Bookmark>> watchBookmarks() {
    final query =
        _database.select(_database.bookmarks).join([
            innerJoin(
              _database.books,
              _database.books.id.equalsExp(_database.bookmarks.bookId),
            ),
          ])
          ..where(_database.books.deletedAt.isNull())
          ..orderBy([OrderingTerm.desc(_database.bookmarks.createdAt)]);
    return query.watch().map(
      (rows) => rows
          .map((row) => _mapBookmark(row.readTable(_database.bookmarks)))
          .toList(),
    );
  }

  @override
  Stream<List<Bookmark>> watchBookmarksForBook(String bookId) {
    final query =
        _database.select(_database.bookmarks).join([
            innerJoin(
              _database.books,
              _database.books.id.equalsExp(_database.bookmarks.bookId),
            ),
          ])
          ..where(_database.bookmarks.bookId.equals(bookId))
          ..where(_database.books.deletedAt.isNull())
          ..orderBy([
            OrderingTerm.asc(_database.bookmarks.chapterIndex),
            OrderingTerm.asc(_database.bookmarks.createdAt),
          ]);
    return query.watch().map(
      (rows) => rows
          .map((row) => _mapBookmark(row.readTable(_database.bookmarks)))
          .toList(),
    );
  }

  @override
  Future<Bookmark?> getBookmarkById(String bookmarkId) async {
    final query =
        _database.select(_database.bookmarks).join([
            innerJoin(
              _database.books,
              _database.books.id.equalsExp(_database.bookmarks.bookId),
            ),
          ])
          ..where(_database.bookmarks.id.equals(bookmarkId))
          ..where(_database.books.deletedAt.isNull());
    final row = await query.getSingleOrNull();
    return row == null
        ? null
        : _mapBookmark(row.readTable(_database.bookmarks));
  }

  @override
  Future<void> upsertBookmark(Bookmark bookmark) {
    return _database
        .into(_database.bookmarks)
        .insertOnConflictUpdate(
          db.BookmarksCompanion(
            id: Value(bookmark.id),
            bookId: Value(bookmark.bookId),
            chapterIndex: Value(bookmark.chapterIndex),
            location: Value(bookmark.location),
            quoteText: Value(bookmark.quoteText),
            note: Value(bookmark.note),
            title: Value(bookmark.title),
            color: Value(bookmark.colorOrNull),
            page: Value(bookmark.page),
            chapterTitle: Value(bookmark.chapterTitle),
            createdAt: Value(bookmark.createdAt.toUtc()),
            updatedAt: Value(bookmark.updatedAt.toUtc()),
          ),
        );
  }

  @override
  Future<void> deleteBookmark(String bookmarkId) {
    return (_database.delete(
      _database.bookmarks,
    )..where((table) => table.id.equals(bookmarkId))).go();
  }

  Bookmark _mapBookmark(db.Bookmark row) {
    return Bookmark(
      id: row.id,
      bookId: row.bookId,
      chapterIndex: row.chapterIndex,
      location: row.location,
      quoteText: row.quoteText,
      note: row.note,
      title: row.title,
      color: row.color,
      page: row.page,
      chapterTitle: row.chapterTitle,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }
}
