import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mood/data/backup/backup_service.dart';
import 'package:mood/data/database/app_database.dart';
import 'package:mood/data/repositories/demo_data_seeder.dart';
import 'package:mood/data/repositories/drift_best_quote_repository.dart';
import 'package:mood/data/repositories/drift_bookmark_repository.dart';
import 'package:mood/data/repositories/drift_library_repository.dart';
import 'package:mood/domain/entities/bookmark.dart' as domain;

BackupService _service(AppDatabase database) {
  return BackupService(
    libraryRepository: DriftLibraryRepository(database),
    bookmarkRepository: DriftBookmarkRepository(database),
    bestQuoteRepository: DriftBestQuoteRepository(database),
  );
}

void main() {
  test('export → wipe → import round-trips user data', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    await DemoDataSeeder.seedIfEmpty(database);
    final service = _service(database);

    final json = await service.exportToJson();
    expect(json, contains('schemaVersion'));
    expect(json, contains('demo-book-1'));

    // wipe all user data
    final library = DriftLibraryRepository(database);
    final bookmarksRepo = DriftBookmarkRepository(database);
    final books = await library.watchBooks().first;
    for (final book in books) {
      final bookmarks = await bookmarksRepo
          .watchBookmarksForBook(book.id)
          .first;
      for (final bookmark in bookmarks) {
        await bookmarksRepo.deleteBookmark(bookmark.id);
      }
      await library.setRating(book.id, 0);
      await library.setFavorite(book.id, false);
    }
    expect(
      (await bookmarksRepo.watchBookmarksForBook('demo-book-1').first),
      isEmpty,
    );

    final result = await service.importFromJson(json);
    expect(result.matchedBooks, greaterThan(0));
    expect(result.skippedBooks, 0);
    expect(result.importedBookmarks, greaterThan(0));

    final restored = await bookmarksRepo
        .watchBookmarksForBook('demo-book-1')
        .first;
    expect(restored, isNotEmpty);
    expect(restored.first.location, isNotEmpty);

    final quotes = await DriftBestQuoteRepository(database)
        .watchForBook('demo-book-1')
        .first;
    expect(quotes, isNotEmpty);
    expect(quotes.length, lessThanOrEqualTo(3));
  });

  test('books missing from the library are skipped and counted', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    await DemoDataSeeder.seedIfEmpty(database);
    final service = _service(database);
    final json = await service.exportToJson();
    // corrupt the hash so no book matches
    final tampered = json.replaceAll(
      '"contentHash": "demo-',
      '"contentHash": "nope-',
    );
    final result = await service.importFromJson(tampered);
    expect(result.skippedBooks, greaterThan(0));
  });

  test('newer backup bookmark wins over older local one', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    await DemoDataSeeder.seedIfEmpty(database);
    final service = _service(database);
    final bookmarksRepo = DriftBookmarkRepository(database);

    final json = await service.exportToJson();

    // local edit is NEWER than the backup -> backup must not overwrite
    final existing = await bookmarksRepo.getBookmarkById('demo-bookmark-1');
    await bookmarksRepo.upsertBookmark(
      BookmarkDsl.copy(
        existing!,
        title: 'локальная правка',
        updatedAt: DateTime.now().toUtc().add(const Duration(days: 1)),
      ),
    );

    await service.importFromJson(json);
    final restored = await bookmarksRepo.getBookmarkById('demo-bookmark-1');
    expect(restored!.title, 'локальная правка');

    // and an unchanged row is re-imported cleanly
    final other = await bookmarksRepo.getBookmarkById('demo-bookmark-2');
    expect(other, isNotNull);
  });

  test('invalid JSON and newer schemaVersion raise clear errors', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final service = _service(database);

    expect(
      () => service.parse('not json'),
      throwsA(
        isA<BackupFormatException>().having(
          (e) => e.error,
          'error',
          BackupError.invalidFile,
        ),
      ),
    );
    expect(
      () => service.parse('{"schemaVersion": 99, "books": []}'),
      throwsA(
        isA<BackupFormatException>().having(
          (e) => e.error,
          'error',
          BackupError.newerVersion,
        ),
      ),
    );
    expect(
      () => service.parse('{"schemaVersion": 1}'),
      throwsA(isA<BackupFormatException>()),
    );
  });
}

/// Tiny test helper since Bookmark has no copyWith.
extension BookmarkDsl on domain.Bookmark {
  static domain.Bookmark copy(
    domain.Bookmark base, {
    String? title,
    DateTime? updatedAt,
  }) {
    return domain.Bookmark(
      id: base.id,
      bookId: base.bookId,
      chapterIndex: base.chapterIndex,
      location: base.location,
      color: base.color,
      createdAt: base.createdAt,
      updatedAt: updatedAt ?? base.updatedAt,
      quoteText: base.quoteText,
      note: base.note,
      title: title ?? base.title,
      page: base.page,
      chapterTitle: base.chapterTitle,
    );
  }
}
