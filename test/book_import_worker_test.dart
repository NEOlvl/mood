import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:charset/charset.dart' as charset;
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

  test(
    'EPUB parser reads metadata and cover but leaves page count unknown',
    () async {
      final file = await writeFixture(
        tempDirectory,
        'book.epub',
        _minimalEpub(),
      );

      final metadata = await inspectBookFile(
        BookInspectionRequest(
          path: file.path,
          format: BookFormat.epub,
          fallbackTitle: 'book',
        ),
      );

      expect(metadata.title, 'Тестовая книга');
      expect(metadata.author, 'Мария Лебедева');
      expect(metadata.totalLocations, 0);
      expect(metadata.coverExtension, 'png');
      expect(metadata.coverBytes, isNotEmpty);
    },
  );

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
    expect(metadata.totalLocations, 0);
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

  test(
    'PDF parser rejects office junk metadata and uses humanized file name',
    () async {
      final file = await writeFixture(
        tempDirectory,
        'quiet_novel.pdf',
        latin1.encode('''%PDF-1.4
1 0 obj << /Type /Catalog /Pages 2 0 R >> endobj
2 0 obj << /Type /Pages /Count 1 >> endobj
trailer << /Info << /Title (Microsoft Word - cv_final.docx) /Author (A. Writer) >> >>
%%EOF'''),
      );

      final metadata = await inspectBookFile(
        BookInspectionRequest(
          path: file.path,
          format: BookFormat.pdf,
          fallbackTitle: 'quiet_novel.pdf',
        ),
      );

      expect(metadata.title, 'Quiet novel');
      expect(metadata.author, 'A. Writer');
    },
  );

  test('PDF parser rejects an author copied into the title field', () async {
    final file = await writeFixture(
      tempDirectory,
      'Преступление и наказание(1).pdf',
      latin1.encode('''%PDF-1.4
trailer << /Info << /Title (A. Writer) /Author (A. Writer) >>
/Count 1 >>
%%EOF'''),
    );

    final metadata = await inspectBookFile(
      BookInspectionRequest(
        path: file.path,
        format: BookFormat.pdf,
        fallbackTitle: 'Преступление и наказание(1).pdf',
      ),
    );

    expect(metadata.title, 'Преступление и наказание');
    expect(metadata.author, 'A. Writer');
  });

  test('PDF parser decodes hexadecimal UTF-16BE titles', () async {
    final file = await writeFixture(
      tempDirectory,
      'book.pdf',
      latin1.encode('''%PDF-1.4
trailer << /Info << /Title <FEFF0422043804450430044F0020043C043504450430043D0438043A0430> /Author <FEFF041B0435043200200413043004400438043D> >>
/Count 1 >>
%%EOF'''),
    );

    final metadata = await inspectBookFile(
      BookInspectionRequest(
        path: file.path,
        format: BookFormat.pdf,
        fallbackTitle: 'book.pdf',
      ),
    );

    expect(metadata.title, 'Тихая механика');
    expect(metadata.author, 'Лев Гарин');
  });

  test('PDF parser decodes Windows-1251 Cyrillic metadata', () async {
    final title = charset.windows1251.encode('Преступление и наказание');
    final author = charset.windows1251.encode('Фёдор Достоевский');
    final bytes = <int>[
      ...latin1.encode('%PDF-1.4\ntrailer << /Info << /Title ('),
      ...title,
      ...latin1.encode(') /Author ('),
      ...author,
      ...latin1.encode(') >>\n/Count 1 >>\n%%EOF'),
    ];
    final file = await writeFixture(tempDirectory, 'book.pdf', bytes);

    final metadata = await inspectBookFile(
      BookInspectionRequest(
        path: file.path,
        format: BookFormat.pdf,
        fallbackTitle: 'book.pdf',
      ),
    );

    expect(metadata.title, 'Преступление и наказание');
    expect(metadata.author, 'Фёдор Достоевский');
  });

  test('EPUB font obfuscation is not mistaken for DRM', () async {
    const algorithms = [
      'http://www.idpf.org/2008/embedding',
      'http://ns.adobe.com/pdf/enc#RC',
    ];

    for (var index = 0; index < algorithms.length; index++) {
      final file = await writeFixture(
        tempDirectory,
        'obfuscated-$index.epub',
        _minimalEpub(encryptionAlgorithms: [algorithms[index]]),
      );

      final metadata = await inspectBookFile(
        BookInspectionRequest(
          path: file.path,
          format: BookFormat.epub,
          fallbackTitle: 'obfuscated-$index',
        ),
      );

      expect(metadata.title, 'Тестовая книга');
    }
  });

  test('real encryption remains DRM even beside font obfuscation', () async {
    final file = await writeFixture(
      tempDirectory,
      'mixed-encryption.epub',
      _minimalEpub(
        encryptionAlgorithms: const [
          'http://www.idpf.org/2008/embedding',
          'http://www.w3.org/2001/04/xmlenc#aes128-cbc',
        ],
      ),
    );

    await expectLater(
      inspectBookFile(
        BookInspectionRequest(
          path: file.path,
          format: BookFormat.epub,
          fallbackTitle: 'mixed-encryption',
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

List<int> _minimalEpub({List<String> encryptionAlgorithms = const []}) {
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
  if (encryptionAlgorithms.isNotEmpty) {
    final entries = encryptionAlgorithms
        .map(
          (algorithm) =>
              '<enc:EncryptedData><enc:EncryptionMethod Algorithm="$algorithm"/>'
              '<enc:CipherData><enc:CipherReference URI="OEBPS/fonts/font.ttf"/></enc:CipherData>'
              '</enc:EncryptedData>',
        )
        .join();
    add(
      'META-INF/encryption.xml',
      utf8.encode(
        '<?xml version="1.0" encoding="UTF-8"?>'
        '<encryption xmlns:enc="http://www.w3.org/2001/04/xmlenc#">$entries</encryption>',
      ),
    );
  }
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
