import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:charset/charset.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mood/data/reader/fb2_to_epub.dart';
import 'package:xml/xml.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDirectory;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp('mood-fb2-test');
  });

  tearDown(() async {
    if (await tempDirectory.exists()) {
      await tempDirectory.delete(recursive: true);
    }
  });

  Future<File> writeInput(String name, List<int> bytes) async {
    final file = File('${tempDirectory.path}/$name');
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  Archive readEpub(String path) {
    final bytes = File(path).readAsBytesSync();
    return ZipDecoder().decodeBytes(bytes);
  }

  ArchiveFile? entry(Archive archive, String name) {
    for (final file in archive.files) {
      if (file.name == name) {
        return file;
      }
    }
    return null;
  }

  String entryText(Archive archive, String name) {
    final file = entry(archive, name);
    expect(file, isNotNull, reason: 'missing $name');
    return utf8.decode(file!.content as List<int>);
  }

  const sampleFb2 = '''<?xml version="1.0" encoding="utf-8"?>
<FictionBook xmlns:xlink="http://www.w3.org/1999/xlink">
  <description><title-info>
    <book-title>Тихая механика</book-title>
    <lang>ru</lang>
  </title-info></description>
  <body>
    <section>
      <title><p>Первая глава</p></title>
      <p>Текст первой главы с <emphasis>курсивом</emphasis> и <strong>жирным</strong>.</p>
      <empty-line/>
      <epigraph><p>Эпиграф книги</p></epigraph>
    </section>
    <section>
      <title><p>Вторая глава</p></title>
      <p>Текст второй главы.</p>
      <poem><stanza><v>Строка стиха раз</v><v>Строка стиха два</v></stanza></poem>
      <image xlink:href="#pic.png"/>
    </section>
  </body>
  <binary id="pic.png" content-type="image/png">iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==</binary>
</FictionBook>''';

  test('converts sections to EPUB chapters with text markup', () async {
    final input = await writeInput('book.fb2', utf8.encode(sampleFb2));
    final outputPath = '${tempDirectory.path}/out/book.epub';

    final result = await convertFb2ToEpub(
      Fb2ConversionRequest(inputPath: input.path, outputPath: outputPath),
    );

    expect(result.chapterCount, 2);
    expect(await File(result.outputPath).exists(), isTrue);

    final archive = readEpub(result.outputPath);
    expect(entryText(archive, 'mimetype'), 'application/epub+zip');

    final opf = entryText(archive, 'OEBPS/content.opf');
    expect(opf, contains('Тихая механика'));
    expect(
      RegExp('<itemref').allMatches(opf).length,
      2,
      reason: 'two spine items expected',
    );

    final first = entryText(archive, 'OEBPS/chapter0.xhtml');
    expect(first, contains('<h1>Первая глава</h1>'));
    expect(first, contains('Текст первой главы'));
    expect(first, contains('<em>курсивом</em>'));
    expect(first, contains('<strong>жирным</strong>'));
    expect(first, contains('<blockquote><p>Эпиграф книги</p></blockquote>'));

    final second = entryText(archive, 'OEBPS/chapter1.xhtml');
    expect(second, contains('<h1>Вторая глава</h1>'));
    expect(second, contains('<p>Строка стиха раз</p>'));
    expect(second, contains('images/img0.png'));

    final image = entry(archive, 'OEBPS/images/img0.png');
    expect(image, isNotNull);
    expect((image!.content as List<int>).length, greaterThan(10));

    final nav = entryText(archive, 'OEBPS/nav.xhtml');
    expect(nav, contains('Первая глава'));
    expect(nav, contains('Вторая глава'));
    expect(nav, contains('chapter1.xhtml'));
  });

  test('decodes windows-1251 encoded FB2', () async {
    const fb2 = '''<?xml version="1.0" encoding="windows-1251"?>
<FictionBook>
  <description><title-info><book-title>Метель</book-title></title-info></description>
  <body><section><title><p>Глава первая</p></title><p>Зимний текст главы.</p></section></body>
</FictionBook>''';
    final bytes = windows1251.encode(fb2);
    final input = await writeInput('cp1251.fb2', bytes);
    final outputPath = '${tempDirectory.path}/out/cp1251.epub';

    final result = await convertFb2ToEpub(
      Fb2ConversionRequest(inputPath: input.path, outputPath: outputPath),
    );

    final archive = readEpub(result.outputPath);
    final chapter = entryText(archive, 'OEBPS/chapter0.xhtml');
    expect(chapter, contains('Глава первая'));
    expect(chapter, contains('Зимний текст главы'));
    final opf = entryText(archive, 'OEBPS/content.opf');
    expect(opf, contains('Метель'));
  });

  test('escapes special characters in text', () async {
    const fb2 = '''<?xml version="1.0" encoding="utf-8"?>
<FictionBook>
  <description><title-info><book-title>Amp &amp; Angle</book-title></title-info></description>
  <body><section><p>5 &lt; 6 &amp; 7 &gt; 2</p></section></body>
</FictionBook>''';
    final input = await writeInput('escape.fb2', utf8.encode(fb2));
    final outputPath = '${tempDirectory.path}/out/escape.epub';

    await convertFb2ToEpub(
      Fb2ConversionRequest(inputPath: input.path, outputPath: outputPath),
    );

    final archive = readEpub(outputPath);
    final chapter = entryText(archive, 'OEBPS/chapter0.xhtml');
    expect(chapter, contains('5 &lt; 6 &amp; 7 &gt; 2'));
    expect(
      () => XmlDocument.parse(chapter.replaceFirst('<!DOCTYPE html>', '')),
      returnsNormally,
    );
  });

  test('keeps images nested inside epigraph, cite and poem blocks', () async {
    const fb2 = '''<?xml version="1.0" encoding="utf-8"?>
<FictionBook xmlns:xlink="http://www.w3.org/1999/xlink">
  <description><title-info><book-title>Nested images</book-title></title-info></description>
  <body><section>
    <title><p>Глава</p></title>
    <epigraph><p>Эпиграф</p><image xlink:href="#epigraph.png"/></epigraph>
    <cite><p>Цитата</p><image xlink:href="#cite.png"/></cite>
    <poem><stanza><v>Строка</v><image xlink:href="#poem.png"/></stanza></poem>
  </section></body>
  <binary id="epigraph.png" content-type="image/png">iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==</binary>
  <binary id="cite.png" content-type="image/png">iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==</binary>
  <binary id="poem.png" content-type="image/png">iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==</binary>
</FictionBook>''';
    final input = await writeInput('nested-images.fb2', utf8.encode(fb2));
    final outputPath = '${tempDirectory.path}/out/nested-images.epub';

    await convertFb2ToEpub(
      Fb2ConversionRequest(inputPath: input.path, outputPath: outputPath),
    );

    final archive = readEpub(outputPath);
    final images = archive.files
        .where((file) => file.name.startsWith('OEBPS/images/'))
        .toList();
    expect(images, hasLength(3));
    final chapter = entryText(archive, 'OEBPS/chapter0.xhtml');
    expect(RegExp(r'images/img\d+\.png').allMatches(chapter), hasLength(3));
  });

  test('rejects non-fictionbook input', () async {
    final input = await writeInput(
      'broken.fb2',
      utf8.encode('<?xml version="1.0"?><html><body>x</body></html>'),
    );
    expect(
      () => convertFb2ToEpub(
        Fb2ConversionRequest(
          inputPath: input.path,
          outputPath: '${tempDirectory.path}/out/broken.epub',
        ),
      ),
      throwsA(isA<Fb2ConversionException>()),
    );
  });
}
