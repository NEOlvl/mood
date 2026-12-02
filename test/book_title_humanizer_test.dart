import 'dart:convert';

import 'package:charset/charset.dart' as charset;
import 'package:flutter_test/flutter_test.dart';
import 'package:mood/data/import/book_title_humanizer.dart';

void main() {
  group('humanizeBookFileTitle', () {
    test('strips extension and replaces separator runs', () {
      expect(
        humanizeBookFileTitle('thinking_fast-and__slow.pdf'),
        'Thinking fast and slow',
      );
    });

    test('capitalizes only the first letter for ordinary lowercase names', () {
      expect(humanizeBookFileTitle('тихая_механика.txt'), 'Тихая механика');
      expect(humanizeBookFileTitle('war_andPeace.epub'), 'War andPeace');
    });

    test('softens ALL-CAPS names without erasing possible proper nouns', () {
      expect(humanizeBookFileTitle('ВОЙНА_И_МИР.txt'), 'Война и Мир');
      expect(humanizeBookFileTitle('WAR AND PEACE.pdf'), 'War and Peace');
    });

    test('drops trailing copy junk', () {
      expect(
        humanizeBookFileTitle('quiet_mechanics-copy.fb2'),
        'Quiet mechanics',
      );
      expect(
        humanizeBookFileTitle('quiet_mechanics-копия.txt'),
        'Quiet mechanics',
      );
    });

    test(
      'collapses whitespace and keeps meaningful interior hyphen text loose',
      () {
        expect(
          humanizeBookFileTitle('  quiet___mechanics---revised  .pdf  '),
          'Quiet mechanics revised',
        );
      },
    );

    test('handles realistic Cyrillic and provider-copy names', () {
      expect(
        humanizeBookFileTitle('книга_второзаконие_2024.pdf'),
        'Книга второзаконие 2024',
      );
      expect(
        humanizeBookFileTitle('Преступление и наказание(1).pdf'),
        'Преступление и наказание',
      );
      expect(
        humanizeBookFileTitle('Преступление и наказание (2) (1).pdf'),
        'Преступление и наказание',
      );
    });

    test(
      'converts confident Russian transliteration without touching English',
      () {
        expect(
          humanizeBookFileTitle('Voyna_i_mir_tom1.pdf'),
          'Война и мир том 1',
        );
        expect(humanizeBookFileTitle('war_and_peace.pdf'), 'War and peace');
        expect(humanizeBookFileTitle('War_and_Peace.pdf'), 'War and Peace');
      },
    );
  });

  test('parses a single explicit author-title delimiter', () {
    final parsed = humanizeBookFileName('Лев_Гарин_-_ТИХАЯ_МЕХАНИКА.txt');
    expect(parsed.author, 'Лев Гарин');
    expect(parsed.title, 'Тихая Механика');
  });

  group('embedded title validation', () {
    test('keeps real metadata titles', () {
      expect(isMeaningfulEmbeddedTitle('PDF Notes'), isTrue);
      expect(cleanEmbeddedTitle('  PDF\n  Notes  '), 'PDF Notes');
    });

    test('rejects placeholders and filename artifacts', () {
      expect(isMeaningfulEmbeddedTitle('untitled'), isFalse);
      expect(isMeaningfulEmbeddedTitle('без названия'), isFalse);
      expect(isMeaningfulEmbeddedTitle('scan_0001.pdf'), isFalse);
      expect(isMeaningfulEmbeddedTitle('!'), isFalse);
      expect(isMeaningfulEmbeddedTitle('123456789'), isFalse);
      expect(isMeaningfulEmbeddedTitle('ab'), isFalse);
      expect(isMeaningfulEmbeddedTitle('x' * 220), isFalse);
    });

    test('rejects office export and template junk', () {
      expect(
        isMeaningfulEmbeddedTitle('Microsoft Word - cv_final.docx'),
        isFalse,
      );
      expect(isMeaningfulEmbeddedTitle('PowerPoint Presentation'), isFalse);
      expect(isMeaningfulEmbeddedTitle('LibreOffice Writer document'), isFalse);
      expect(isMeaningfulEmbeddedTitle('template'), isFalse);
      expect(isMeaningfulEmbeddedTitle('document1'), isFalse);
    });

    test('strips copied document extensions before judging metadata', () {
      expect(cleanEmbeddedTitle('quiet_mechanics.docx'), 'Quiet mechanics');
      expect(isMeaningfulEmbeddedTitle('quiet_mechanics.docx'), isTrue);
      expect(cleanEmbeddedTitle('  Анна\tКаренина.pdf  '), 'Анна Каренина');
    });

    test('repairs common UTF-8 and Windows-1251 mojibake', () {
      const utf8Title = 'Война и мир';
      final utf8Mojibake = charset.windows1252.decode(
        utf8.encode(utf8Title),
        allowInvalid: true,
      );
      expect(repairMojibake(utf8Mojibake), utf8Title);

      const cp1251Title = 'Война и мир';
      final cp1251Mojibake = charset.windows1252.decode(
        charset.windows1251.encode(cp1251Title),
        allowInvalid: true,
      );
      expect(repairMojibake(cp1251Mojibake), cp1251Title);
    });
  });
}
