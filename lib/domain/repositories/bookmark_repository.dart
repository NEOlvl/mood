import 'package:mood/domain/entities/bookmark.dart';

abstract interface class BookmarkRepository {
  Stream<List<Bookmark>> watchBookmarks();

  Stream<List<Bookmark>> watchBookmarksForBook(String bookId);

  Future<Bookmark?> getBookmarkById(String bookmarkId);

  Future<void> upsertBookmark(Bookmark bookmark);

  Future<void> deleteBookmark(String bookmarkId);
}
