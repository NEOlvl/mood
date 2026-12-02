import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mood/data/database/app_database.dart';
import 'package:mood/data/import/book_import_worker.dart';
import 'package:mood/data/repositories/demo_book_library.dart';
import 'package:mood/data/repositories/demo_data_seeder.dart';
import 'package:mood/domain/entities/book.dart';
import 'package:path/path.dart' as p;

import 'test_library_fixture.dart';

/// Demo books remain in `assets/books/` as development fixtures, but the
/// production library must never seed or copy them into the user's visible
/// collection. These tests cover the one-time cleanup for upgraded installs.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDirectory;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp('mood-demo-test');
  });

  tearDown(() async {
    if (await tempDirectory.exists()) {
      await tempDirectory.delete(recursive: true);
    }
  });

  Future<Uint8List> loadFromRepo(String asset) async {
    // In tests the asset bundle is not the app bundle; load the same files
    // directly from the repository instead.
    return File(asset).readAsBytes();
  }

  test('bundled demo assets exist on disk as dev fixtures', () {
    for (final asset in DemoBookLibrary.assets.values) {
      expect(File(asset).existsSync(), isTrue, reason: 'missing $asset');
    }
  });

  test('bundled demo EPUBs are valid books with matching metadata', () async {
    final expectations = {
      'assets/books/demo_paper_houses.epub': (
        'Шёпот бумажных домов',
        'Мария Лебедева',
      ),
      'assets/books/demo_northern_garden.epub': (
        'Северный сад',
        'Антон Ветров',
      ),
    };
    for (final entry in expectations.entries) {
      final metadata = await inspectBookFile(
        BookInspectionRequest(
          path: entry.key,
          format: BookFormat.epub,
          fallbackTitle: 'demo',
        ),
      );
      expect(metadata.title, entry.value.$1, reason: entry.key);
      expect(metadata.author, entry.value.$2, reason: entry.key);
      expect(metadata.totalLocations, 0, reason: entry.key);
    }
  });

  test('bundled demo FB2 is a valid book with matching metadata', () async {
    final metadata = await inspectBookFile(
      BookInspectionRequest(
        path: 'assets/books/demo_night_sky.fb2',
        format: BookFormat.fb2,
        fallbackTitle: 'demo',
      ),
    );
    expect(metadata.title, 'Карты ночного неба');
    expect(metadata.author, 'Ольга Мирная');
  });

  test('bundled demo PDF has a valid header', () async {
    final bytes = await File('assets/books/demo_water_lines.pdf').readAsBytes();
    expect(String.fromCharCodes(bytes.take(8)), '%PDF-1.4');
  });

  test('DemoBookLibrary fixture copier remains idempotent', () async {
    final library = DemoBookLibrary(tempDirectory, assetLoader: loadFromRepo);

    final first = await library.ensureDemoFiles();
    expect(first.keys, containsAll(['epub-a', 'epub-b', 'fb2', 'pdf']));
    for (final path in first.values) {
      expect(File(path).existsSync(), isTrue, reason: path);
    }
    final epubModified = File(first['epub-a']!).lastModifiedSync();

    final second = await library.ensureDemoFiles();
    expect(File(second['epub-a']!).lastModifiedSync(), epubModified);
  });

  test('fresh install stays an empty library after demo cleanup', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);

    await DemoDataSeeder.cleanupDemoData(database);
    await DemoDataSeeder.cleanupDemoData(database);

    expect(await database.select(database.books).get(), isEmpty);
    expect(
      await database.select(database.readingProgressEntries).get(),
      isEmpty,
    );
    expect(await database.select(database.bookmarks).get(), isEmpty);
    expect(await database.select(database.bestQuotes).get(), isEmpty);
  });

  test(
    'cleanup removes legacy demo rows in every table and copied files',
    () async {
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      await seedTestLibrary(database);

      final demoDirectory = Directory(p.join(tempDirectory.path, 'demo'));
      await demoDirectory.create(recursive: true);
      await File(p.join(demoDirectory.path, 'demo_paper_houses.epub'))
          .writeAsBytes(const [1, 2, 3]);

      expect(await database.select(database.books).get(), hasLength(8));
      expect(
        await database.select(database.readingProgressEntries).get(),
        hasLength(7),
      );
      expect(await database.select(database.bookmarks).get(), hasLength(5));
      expect(await database.select(database.bestQuotes).get(), hasLength(2));

      await DemoDataSeeder.cleanupDemoData(
        database,
        demoDirectory: demoDirectory,
      );

      expect(await database.select(database.books).get(), isEmpty);
      expect(
        await database.select(database.readingProgressEntries).get(),
        isEmpty,
      );
      expect(await database.select(database.bookmarks).get(), isEmpty);
      expect(await database.select(database.bestQuotes).get(), isEmpty);
      expect(await demoDirectory.exists(), isFalse);
    },
  );

  test('cleanup preserves non-demo books and their reading data', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    await seedTestLibrary(database);

    final now = DateTime.utc(2026, 3, 1);
    await database
        .into(database.books)
        .insert(
          BooksCompanion.insert(
            id: 'user-book',
            contentHash: 'user-hash',
            title: 'Пользовательская книга',
            author: 'Читатель',
            format: 'epub',
            filePath: '/books/user.epub',
            addedAt: now,
            updatedAt: now,
          ),
        );
    await database
        .into(database.readingProgressEntries)
        .insert(
          ReadingProgressEntriesCompanion.insert(
            bookId: 'user-book',
            location: 'epubcfi(/6/2!/4/2/1:0)',
            percent: const Value(0.2),
            updatedAt: now,
          ),
        );
    await database
        .into(database.bookmarks)
        .insert(
          BookmarksCompanion.insert(
            id: 'user-bookmark',
            bookId: 'user-book',
            chapterIndex: 0,
            location: 'epubcfi(/6/2!/4/2/1:0)',
            createdAt: now,
            updatedAt: now,
          ),
        );

    await DemoDataSeeder.cleanupDemoData(database);

    final books = await database.select(database.books).get();
    expect(books.map((book) => book.id), ['user-book']);
    expect(
      (await database.select(database.readingProgressEntries).get())
          .single
          .bookId,
      'user-book',
    );
    expect(
      (await database.select(database.bookmarks).get()).single.id,
      'user-bookmark',
    );
  });
}
