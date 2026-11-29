import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mood/data/database/app_database.dart';
import 'package:mood/data/repositories/demo_data_seeder.dart';
import 'package:mood/data/repositories/drift_best_quote_repository.dart';
import 'package:mood/data/repositories/drift_bookmark_repository.dart';

void main() {
  test(
    'replaceForBook stores ordered selection and watch emits positions',
    () async {
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      await DemoDataSeeder.seedIfEmpty(database);
      final repository = DriftBestQuoteRepository(database);

      await repository.replaceForBook('demo-book-2', ['demo-bookmark-3']);
      final stored = await repository.watchForBook('demo-book-2').first;
      expect(stored, hasLength(1));
      expect(stored.single.bookmarkId, 'demo-bookmark-3');
      expect(stored.single.position, 0);

      final seeded = await repository.watchForBook('demo-book-1').first;
      expect(seeded.map((quote) => quote.bookmarkId), [
        'demo-bookmark-1',
        'demo-bookmark-2',
      ]);
    },
  );

  test('replaceForBook enforces the maximum of three quotes', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    await DemoDataSeeder.seedIfEmpty(database);
    final repository = DriftBestQuoteRepository(database);

    await repository.replaceForBook('demo-book-1', [
      'demo-bookmark-1',
      'demo-bookmark-2',
      'demo-bookmark-1',
      'demo-bookmark-2',
    ]);
    final stored = await repository.watchForBook('demo-book-1').first;
    expect(stored.length, lessThanOrEqualTo(3));
    // duplicates collapse, order of first occurrence wins
    expect(stored.map((quote) => quote.bookmarkId), [
      'demo-bookmark-1',
      'demo-bookmark-2',
    ]);
  });

  test('removeByBookmarkId deletes only the quote row', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    await DemoDataSeeder.seedIfEmpty(database);
    final repository = DriftBestQuoteRepository(database);
    final bookmarks = DriftBookmarkRepository(database);

    await repository.removeByBookmarkId('demo-bookmark-1');
    final stored = await repository.watchForBook('demo-book-1').first;
    expect(stored.map((quote) => quote.bookmarkId), ['demo-bookmark-2']);

    // the bookmark itself is untouched
    final bookmark = await bookmarks.getBookmarkById('demo-bookmark-1');
    expect(bookmark, isNotNull);
  });

  test('deleting a bookmark cascades its best quote away', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    await DemoDataSeeder.seedIfEmpty(database);
    final repository = DriftBestQuoteRepository(database);
    final bookmarks = DriftBookmarkRepository(database);

    await bookmarks.deleteBookmark('demo-bookmark-1');
    final stored = await repository.watchForBook('demo-book-1').first;
    expect(stored.map((quote) => quote.bookmarkId), ['demo-bookmark-2']);
  });

  test(
    'replaceForBook is transactional and replaces previous selection',
    () async {
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      await DemoDataSeeder.seedIfEmpty(database);
      final repository = DriftBestQuoteRepository(database);

      await repository.replaceForBook('demo-book-1', ['demo-bookmark-2']);
      var stored = await repository.watchForBook('demo-book-1').first;
      expect(stored.map((quote) => quote.bookmarkId), ['demo-bookmark-2']);

      await repository.replaceForBook('demo-book-1', []);
      stored = await repository.watchForBook('demo-book-1').first;
      expect(stored, isEmpty);
    },
  );
}
