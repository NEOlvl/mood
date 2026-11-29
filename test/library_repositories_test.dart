import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mood/data/database/app_database.dart';
import 'package:mood/data/repositories/demo_data_seeder.dart';
import 'package:mood/data/repositories/drift_bookmark_repository.dart';
import 'package:mood/data/repositories/drift_library_repository.dart';

void main() {
  test('demo seeder fills the library only once', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);

    await DemoDataSeeder.seedIfEmpty(database);
    await DemoDataSeeder.seedIfEmpty(database);

    final repository = DriftLibraryRepository(database);
    final books = await repository.watchBooks().first;
    final progress = await repository.watchReadingProgress().first;
    final bookmarks = await DriftBookmarkRepository(database)
        .watchBookmarks()
        .first;

    expect(books, hasLength(8));
    expect(progress, hasLength(7));
    expect(bookmarks, hasLength(5));
    expect(books.map((book) => book.id).toSet(), hasLength(8));
  });

  test(
    'library repository exposes recent books and updates metadata',
    () async {
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      await DemoDataSeeder.seedIfEmpty(database);
      final repository = DriftLibraryRepository(database);

      final recent = await repository.watchRecentBooks(limit: 3).first;
      expect(recent.map((book) => book.id), [
        'demo-book-1',
        'demo-book-2',
        'demo-book-3',
      ]);

      await repository.setFavorite('demo-book-4', true);
      await repository.setRating('demo-book-4', 5);
      final updated = await repository.watchBook('demo-book-4').first;

      expect(updated?.isFavorite, isTrue);
      expect(updated?.rating, 5);
    },
  );

  test(
    'bookmark repository returns bookmarks for a book in chapter order',
    () async {
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      await DemoDataSeeder.seedIfEmpty(database);
      final repository = DriftBookmarkRepository(database);

      final bookmarks = await repository
          .watchBookmarksForBook('demo-book-1')
          .first;

      expect(bookmarks, hasLength(2));
      expect(bookmarks.first.title, 'Про окно и ветер');
      expect(
        bookmarks.every((bookmark) => bookmark.bookId == 'demo-book-1'),
        isTrue,
      );
    },
  );
}
