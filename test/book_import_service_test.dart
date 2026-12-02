import 'dart:convert';
import 'dart:io';

import 'package:charset/charset.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mood/data/database/app_database.dart';
import 'package:mood/data/import/book_import_service.dart';
import 'package:mood/data/repositories/drift_library_repository.dart';
import 'package:mood/domain/entities/book.dart';
import 'package:mood/domain/entities/book_import.dart';
import 'package:path/path.dart' as p;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory sourceDirectory;
  late Directory storageDirectory;
  late AppDatabase database;
  late BookImportService service;

  setUp(() async {
    sourceDirectory = await Directory.systemTemp.createTemp('mood-source');
    storageDirectory = await Directory.systemTemp.createTemp('mood-storage');
    database = AppDatabase(NativeDatabase.memory());
    service = BookImportService(
      repository: DriftLibraryRepository(database),
      storageDirectory: storageDirectory,
    );
  });

  tearDown(() async {
    await database.close();
    if (await sourceDirectory.exists()) {
      await sourceDirectory.delete(recursive: true);
    }
    if (await storageDirectory.exists()) {
      await storageDirectory.delete(recursive: true);
    }
  });

  test('imports an FB2 file into storage and database', () async {
    final file = await writeFixture(
      sourceDirectory,
      'Тихая механика.fb2',
      utf8.encode('''<?xml version="1.0" encoding="utf-8"?>
<FictionBook><description><title-info>
<author><first-name>Лев</first-name><last-name>Гарин</last-name></author>
<book-title>Тихая механика</book-title>
</title-info></description><body><section/></body></FictionBook>'''),
    );

    final updates = await service
        .importFile(
          BookFileSource(path: file.path, displayName: p.basename(file.path)),
        )
        .toList();
    final last = updates.last;

    expect(last.stage, BookImportStage.done);
    expect(last.book?.title, 'Тихая механика');
    expect(last.book?.author, 'Лев Гарин');
    expect(File(last.book!.filePath).existsSync(), isTrue);
    expect(await database.select(database.books).get(), hasLength(1));
  });

  test('returns duplicate stage without creating a second book', () async {
    final file = await writeFixture(
      sourceDirectory,
      'same.fb2',
      utf8.encode(
        '''<?xml version="1.0"?><FictionBook><description><title-info><book-title>Same</book-title></title-info></description><body/></FictionBook>''',
      ),
    );

    final first = await service
        .importFile(BookFileSource(path: file.path, displayName: 'same.fb2'))
        .toList();
    final second = await service
        .importFile(BookFileSource(path: file.path, displayName: 'same.fb2'))
        .toList();

    expect(first.last.stage, BookImportStage.done);
    expect(second.last.stage, BookImportStage.duplicate);
    expect(second.last.book?.id, first.last.book?.id);
    expect(await database.select(database.books).get(), hasLength(1));
    expect(
      Directory(p.join(storageDirectory.path, 'books')).listSync(),
      hasLength(1),
    );
  });

  test('imports windows-1251 TXT as a converted EPUB', () async {
    final file = await writeFixture(
      sourceDirectory,
      'ТИХАЯ_МЕХАНИКА-copy.txt',
      windows1251.encode('Первый абзац русского текста.\n\nВторой абзац.'),
    );

    final updates = await service
        .importFile(
          BookFileSource(path: file.path, displayName: p.basename(file.path)),
        )
        .toList();
    final last = updates.last;

    expect(last.stage, BookImportStage.done);
    expect(last.book?.format, BookFormat.txt);
    expect(last.book?.title, 'Тихая Механика');
    expect(last.book?.author, isEmpty);
    expect(last.book?.totalLocations, 0);
    expect(last.book?.filePath, endsWith('.epub'));
    final stored = File(last.book!.filePath);
    expect(stored.existsSync(), isTrue);
    final header = stored.readAsBytesSync().take(2).toList();
    expect(header, [0x50, 0x4B]);
    expect(await database.select(database.books).get(), hasLength(1));
  });

  test('humanizes PDF filename when embedded title is absent', () async {
    final file = await writeFixture(
      sourceDirectory,
      'MY_QUIET_BOOK-copy.pdf',
      latin1.encode('%PDF-1.4\n%%EOF'),
    );

    final updates = await service
        .importFile(
          BookFileSource(path: file.path, displayName: p.basename(file.path)),
        )
        .toList();

    expect(updates.last.stage, BookImportStage.done);
    expect(updates.last.book?.title, 'My Quiet Book');
  });

  test('reports unsupported extension', () async {
    final file = await writeFixture(
      sourceDirectory,
      'book.docx',
      utf8.encode('text'),
    );
    final updates = await service
        .importFile(BookFileSource(path: file.path, displayName: 'book.docx'))
        .toList();

    expect(updates.last.stage, BookImportStage.failed);
    expect(updates.last.errorCode, BookImportErrorCode.unsupportedFormat);
  });

  test('reports corrupted book and removes copied artifact', () async {
    final file = await writeFixture(
      sourceDirectory,
      'broken.fb2',
      utf8.encode('<broken>'),
    );
    final updates = await service
        .importFile(BookFileSource(path: file.path, displayName: 'broken.fb2'))
        .toList();

    expect(updates.last.stage, BookImportStage.failed);
    expect(updates.last.errorCode, BookImportErrorCode.corruptedFile);
    expect(
      Directory(p.join(storageDirectory.path, 'books')).existsSync(),
      isFalse,
    );
  });
}

Future<File> writeFixture(Directory directory, String name, List<int> bytes) {
  final file = File(p.join(directory.path, name));
  return file.writeAsBytes(bytes, flush: true);
}
