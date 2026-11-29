import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mood/data/import/book_import_worker.dart';
import 'package:mood/domain/entities/book.dart';
import 'package:mood/domain/entities/book_import.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDirectory;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp('mood-import-test');
  });

  tearDown(() async {
    if (await tempDirectory.exists()) {
      await tempDirectory.delete(recursive: true);
    }
  });

  test('EPUB parser reads metadata, cover and spine count', () async {
    final file = await writeFixture(tempDirectory, 'book.epub', _minimalEpub());

    final metadata = await inspectBookFile(
      BookInspectionRequest(
        path: file.path,
        format: BookFormat.epub,
        fallbackTitle: 'book',
      ),
    );

    expect(metadata.title, 'Тестовая книга');
    expect(metadata.author, 'Мария Лебедева');
    expect(metadata.totalLocations, 2);
    expect(metadata.coverExtension, 'png');
    expect(metadata.coverBytes, isNotEmpty);
  });

  test('FB2 parser reads metadata and coverpage', () async {
    const coverBase64 =
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==';
    final file = await writeFixture(
      tempDirectory,
      'book.fb2',
      utf8.encode('''<?xml version="1.0" encoding="utf-8"?>
<FictionBook xmlns:xlink="http://www.w3.org/1999/xlink">
  <description><title-info>
    <author><first-name>Мария</first-name><middle-name>И.</middle-name><last-name>Лебедева</last-name></author>
    <book-title>Тихая механика</book-title>
    <coverpage><image xlink:href="#cover.png"/></coverpage>
  </title-info></description>
  <body><section/><section/></body>
  <binary id="cover.png" content-type="image/png">$coverBase64</binary>
</FictionBook>'''),
    );

    final metadata = await inspectBookFile(
      BookInspectionRequest(
        path: file.path,
        format: BookFormat.fb2,
        fallbackTitle: 'book',
      ),
    );

    expect(metadata.title, 'Тихая механика');
    expect(metadata.author, 'Мария И. Лебедева');
    expect(metadata.totalLocations, 2);
    expect(metadata.coverBytes, isNotEmpty);
  });

  test('PDF parser validates header and reads simple metadata', () async {
    final file = await writeFixture(
      tempDirectory,
      'book.pdf',
      latin1.encode('''%PDF-1.4
1 0 obj << /Type /Catalog /Pages 2 0 R >> endobj
2 0 obj << /Type /Pages /Kids [3 0 R] /Count 1 >> endobj
3 0 obj << /Type /Page /Parent 2 0 R >> endobj
trailer << /Info << /Title (PDF Notes) /Author (A. Writer) >> >>
%%EOF'''),
    );

    final metadata = await inspectBookFile(
      BookInspectionRequest(
        path: file.path,
        format: BookFormat.pdf,
        fallbackTitle: 'book',
      ),
    );

    expect(metadata.title, 'PDF Notes');
    expect(metadata.author, 'A. Writer');
    expect(metadata.totalLocations, 1);
  });

  test('encrypted PDF is reported as DRM protected', () async {
    final file = await writeFixture(
      tempDirectory,
      'locked.pdf',
      latin1.encode('%PDF-1.4\ntrailer << /Encrypt 4 0 R >>\n%%EOF'),
    );

    await expectLater(
      inspectBookFile(
        BookInspectionRequest(
          path: file.path,
          format: BookFormat.pdf,
          fallbackTitle: 'locked',
        ),
      ),
      throwsA(
        isA<BookImportException>().having(
          (error) => error.code,
          'code',
          BookImportErrorCode.drmProtected,
        ),
      ),
    );
  });
}

List<int> _minimalEpub() {
  final archive = Archive();
  void add(String name, List<int> bytes) {
    archive.addFile(ArchiveFile(name, bytes.length, bytes));
  }

  add('mimetype', utf8.encode('application/epub+zip'));
  add(
    'META-INF/container.xml',
    utf8.encode(
      '''<?xml version="1.0"?>
<container><rootfiles><rootfile full-path="OEBPS/content.opf" media-type="application/oebps-package+xml"/></rootfiles></container>''',
    ),
  );
  add(
    'OEBPS/content.opf',
    utf8.encode('''<?xml version="1.0"?>
<package xmlns:dc="http://purl.org/dc/elements/1.1/">
  <metadata><dc:title>Тестовая книга</dc:title><dc:creator>Мария Лебедева</dc:creator></metadata>
  <manifest><item id="cover" href="cover.png" media-type="image/png" properties="cover-image"/><item id="c1" href="1.xhtml" media-type="application/xhtml+xml"/></manifest>
  <spine><itemref idref="c1"/><itemref idref="c2"/></spine>
</package>'''),
  );
  add(
    'OEBPS/cover.png',
    base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
    ),
  );
  return ZipEncoder().encode(archive);
}

Future<File> writeFixture(Directory directory, String name, List<int> bytes) {
  final file = File('${directory.path}/$name');
  return file.writeAsBytes(bytes, flush: true);
}
