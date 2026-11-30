import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mood/data/database/app_database.dart';
import 'package:mood/data/import/book_import_worker.dart';
import 'package:mood/data/repositories/demo_book_library.dart';
import 'package:mood/data/repositories/demo_data_seeder.dart';
import 'package:mood/domain/entities/book.dart';

/// Stage 7 demo-books fix: the seeded first-run library must point at real
/// files copied from the bundled assets so demo books actually open.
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

  test('bundled demo assets exist on disk', () {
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
      expect(metadata.totalLocations, greaterThanOrEqualTo(4));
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

  test('DemoBookLibrary copies assets and is idempotent', () async {
    final library = DemoBookLibrary(tempDirectory, assetLoader: loadFromRepo);

    final first = await library.ensureDemoFiles();
    expect(first.keys, containsAll(['epub-a', 'epub-b', 'fb2', 'pdf']));
    for (final path in first.values) {
      expect(File(path).existsSync(), isTrue, reason: path);
    }
    final epubModified = File(first['epub-a']!).lastModifiedSync();

    // Second run must not rewrite identical files.
    final second = await library.ensureDemoFiles();
    expect(File(second['epub-a']!).lastModifiedSync(), epubModified);

    // A truncated file is repaired on the next run.
    final target = File(first['pdf']!);
    await target.writeAsBytes(const [0x25], flush: true);
    await library.ensureDemoFiles();
    expect(await target.length(), greaterThan(100));
  });

  test('seeder writes real file paths when demo files are provided', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);

    final demoFiles = {
      'epub-a': '/storage/demo/demo_paper_houses.epub',
      'epub-b': '/storage/demo/demo_northern_garden.epub',
      'fb2': '/storage/demo/demo_night_sky.fb2',
      'pdf': '/storage/demo/demo_water_lines.pdf',
    };
    await DemoDataSeeder.seedIfEmpty(database, demoFiles: demoFiles);

    final books = await database.select(database.books).get();
    expect(books, hasLength(8));
    for (final book in books) {
      expect(book.filePath, isNot(startsWith('demo://')), reason: book.id);
    }

    final byId = {for (final book in books) book.id: book};
    expect(byId['demo-book-1']?.filePath, demoFiles['epub-a']);
    expect(byId['demo-book-2']?.filePath, demoFiles['epub-b']);
    expect(byId['demo-book-5']?.filePath, demoFiles['fb2']);
    expect(byId['demo-book-7']?.filePath, demoFiles['pdf']);

    // Idempotent: a second seeding run is a no-op.
    await DemoDataSeeder.seedIfEmpty(database, demoFiles: const {});
    expect(await database.select(database.books).get(), hasLength(8));
  });

  test('seeder falls back to demo:// paths without copied files', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);

    await DemoDataSeeder.seedIfEmpty(database);
    final books = await database.select(database.books).get();
    expect(books, hasLength(8));
    expect(books.first.filePath, startsWith('demo://'));
  });

  test('copied demo EPUB passes full reader-style inspection', () async {
    final library = DemoBookLibrary(tempDirectory, assetLoader: loadFromRepo);
    final files = await library.ensureDemoFiles();

    final metadata = await inspectBookFile(
      BookInspectionRequest(
        path: files['epub-a']!,
        format: BookFormat.epub,
        fallbackTitle: 'demo',
      ),
    );
    expect(metadata.title, 'Шёпот бумажных домов');
    expect(File(files['epub-a']!).lengthSync(), greaterThan(10 * 1024));
  });
}
