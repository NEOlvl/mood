import 'dart:io';

import 'package:drift/drift.dart';
import 'package:mood/data/database/app_database.dart';

/// Cleanup for the demo library seeded by early development builds.
///
/// Demo books are no longer seeded on fresh installs. This class only knows
/// how to recognize rows written by those old builds and remove them once
/// during application bootstrap.
class DemoDataSeeder {
  const DemoDataSeeder._();

  static const demoBookIds = <String>{
    'demo-book-1',
    'demo-book-2',
    'demo-book-3',
    'demo-book-4',
    'demo-book-5',
    'demo-book-6',
    'demo-book-7',
    'demo-book-8',
  };

  static const demoBookmarkIds = <String>{
    'demo-bookmark-1',
    'demo-bookmark-2',
    'demo-bookmark-3',
    'demo-bookmark-4',
    'demo-bookmark-5',
  };

  static const demoQuoteIds = <String>{'demo-quote-1', 'demo-quote-2'};

  static final Set<String> _demoContentHashes = {
    for (final id in demoBookIds) 'demo-$id',
  };

  /// Removes all database rows belonging to the historical demo library and
  /// deletes the app-owned demo file directory when it is provided.
  ///
  /// The fixed demo ids cover orphaned progress/bookmark rows as well as the
  /// book rows themselves. Content hashes and `demo://` paths are checked as
  /// additional markers because some development builds rewrote file paths
  /// after the initial seeding.
  static Future<void> cleanupDemoData(
    AppDatabase database, {
    Directory? demoDirectory,
  }) async {
    final bookRows = await database.select(database.books).get();
    final matchedIds = <String>{
      ...demoBookIds,
      for (final row in bookRows)
        if (_isDemoBookRow(row)) row.id,
    };

    await database.transaction(() async {
      await (database.delete(database.bestQuotes)..where(
            (table) =>
                table.bookId.isIn(matchedIds) |
                table.bookmarkId.isIn(demoBookmarkIds) |
                table.id.isIn(demoQuoteIds),
          ))
          .go();
      await (database.delete(database.bookmarks)..where(
            (table) =>
                table.bookId.isIn(matchedIds) | table.id.isIn(demoBookmarkIds),
          ))
          .go();
      await (database.delete(
        database.readingProgressEntries,
      )..where((table) => table.bookId.isIn(matchedIds))).go();
      await (database.delete(database.books)..where(
            (table) =>
                table.id.isIn(matchedIds) |
                table.contentHash.isIn(_demoContentHashes) |
                table.filePath.like('demo://library/demo-book-%'),
          ))
          .go();
    });

    if (demoDirectory != null) {
      try {
        if (await demoDirectory.exists()) {
          await demoDirectory.delete(recursive: true);
        }
      } catch (_) {
        // Demo file cleanup is best-effort. The database rows are already
        // gone, so stale files cannot make demo books reappear in the UI.
      }
    }
  }

  static bool _isDemoBookRow(Book row) {
    return demoBookIds.contains(row.id) ||
        _demoContentHashes.contains(row.contentHash) ||
        row.filePath.startsWith('demo://library/demo-book-');
  }
}
