import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:charset/charset.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mood/data/import/txt_to_epub.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDirectory;

  setUp(() async {
    tempDirectory = await Directory.systemTemp.createTemp('mood-txt-test');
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
    return ZipDecoder().decodeBytes(File(path).readAsBytesSync());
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

  test('decodes UTF-8 and splits blank-line paragraphs', () {
    final analysis = analyzeTxtBytes(
      utf8.encode('Первый абзац.\n\nВторой абзац.\nТретья строка.'),
    );

    expect(analysis.encoding, 'utf-8');
    expect(analysis.paragraphs, [
      'Первый абзац.',
      'Второй абзац.',
      'Третья строка.',
    ]);
  });

  test('decodes legacy windows-1251 Cyrillic', () {
    final analysis = analyzeTxtBytes(
      windows1251.encode('Тихая механика\n\nСиний снег.'),
    );

    expect(analysis.encoding, 'windows-1251');
    expect(analysis.paragraphs, ['Тихая механика', 'Синий снег.']);
  });

  test('decodes legacy cp866 Cyrillic instead of mojibake', () {
    const source = 'Тихая механика\n\nСиний снег и длинная дорога.';
    final analysis = analyzeTxtBytes(cp866.encode(source));

    expect(analysis.encoding, 'cp866');
    expect(analysis.paragraphs, [
      'Тихая механика',
      'Синий снег и длинная дорога.',
    ]);
  });

  test('decodes BOM-marked UTF-16', () {
    final bytes = utf16.encode('Привет из UTF-16\n\nВторой абзац.');
    final analysis = analyzeTxtBytes(bytes);

    expect(analysis.encoding, 'utf-16');
    expect(analysis.paragraphs.first, 'Привет из UTF-16');
  });

  test('joins hard-wrapped prose but keeps short newline lines separate', () {
    const wrapped =
        'Это длинная строка прозаического текста, которая была перенесена\n'
        'почти на границе страницы и продолжается здесь без завершения\n'
        'мысли, поэтому конвертер должен собрать её в один абзац.';
    expect(splitTxtParagraphs(wrapped), hasLength(1));

    const lines = 'Первая строка\nВторая строка\nТретья строка';
    expect(splitTxtParagraphs(lines), hasLength(3));
  });

  test('converts TXT to a valid EPUB zip and escapes HTML', () async {
    final input = await writeInput(
      'book.txt',
      utf8.encode('Текст с <скобками> & амперсандом\n\nВторой "абзац".'),
    );
    final outputPath = '${tempDirectory.path}/out/book.epub';

    final result = await convertTxtToEpub(
      TxtConversionRequest(
        inputPath: input.path,
        outputPath: outputPath,
        title: 'Тестовая книга',
      ),
    );

    expect(result.chapterCount, 1);
    expect(result.paragraphCount, 2);
    expect(File(outputPath).existsSync(), isTrue);

    final archive = readEpub(outputPath);
    expect(entryText(archive, 'mimetype'), 'application/epub+zip');
    final opf = entryText(archive, 'OEBPS/content.opf');
    expect(opf, contains('<dc:title>Тестовая книга</dc:title>'));
    expect(opf, contains('<dc:language>ru</dc:language>'));
    expect(opf, contains('<itemref idref="ch0"/>'));

    final chapter = entryText(archive, 'OEBPS/chapter0.xhtml');
    expect(chapter, contains('Текст с &lt;скобками&gt; &amp; амперсандом'));
    expect(chapter, contains('Второй &quot;абзац&quot;.'));
    expect(chapter, isNot(contains('<скобками>')));

    final nav = entryText(archive, 'OEBPS/nav.xhtml');
    expect(nav, contains('chapter0.xhtml'));
  });

  test('splits large text into 50-100 KB-scale chapters', () {
    final paragraph = 'Средний абзац русского текста. ' * 35;
    final paragraphs = List.generate(90, (index) => '$index. $paragraph');

    final chapters = splitTxtChapters(paragraphs);

    expect(chapters.length, greaterThan(1));
    expect(chapters.expand((chapter) => chapter), hasLength(90));
    for (final chapter in chapters.take(chapters.length - 1)) {
      final bytes = utf8.encode(chapter.join()).length;
      expect(bytes, lessThanOrEqualTo(txtChapterTargetBytes + 4096));
    }
  });

  test('empty or binary-like input is rejected', () {
    expect(
      () => analyzeTxtBytes(const []),
      throwsA(isA<TxtConversionException>()),
    );
    expect(
      () => analyzeTxtBytes(List<int>.filled(512, 0)),
      throwsA(isA<TxtConversionException>()),
    );
  });
}
