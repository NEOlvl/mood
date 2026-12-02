import 'package:flutter_test/flutter_test.dart';
import 'package:mood/presentation/utils/chapter_label_utils.dart';

void main() {
  String chapter(int number) => 'Глава $number';
  String titled(int number, String title) => 'Глава $number · $title';

  String format(int number, String? title) => formatChapterLabel(
    chapterNumber: number,
    chapterTitle: title,
    chapterLabel: chapter,
    chapterLabelTitled: titled,
  );

  test('uses plain chapter label when title is absent or empty', () {
    expect(format(3, null), 'Глава 3');
    expect(format(3, '   '), 'Глава 3');
  });

  test('combines ordinary titles with the generated chapter label', () {
    expect(
      format(2, 'Мальчик, который выжил'),
      'Глава 2 · Мальчик, который выжил',
    );
  });

  test('does not duplicate numeric Russian chapter prefixes', () {
    expect(
      format(2, 'Глава 1 Мальчик, который выжил'),
      'Глава 1 Мальчик, который выжил',
    );
    expect(format(3, 'глава 3. Начало'), 'глава 3. Начало');
  });

  test('does not treat a coincidental chapter word as a numeric prefix', () {
    expect(format(2, 'Глава вторая'), 'Глава 2 · Глава вторая');
    expect(format(2, 'Главная дорога'), 'Глава 2 · Главная дорога');
  });

  test('trims surrounding whitespace before detection', () {
    expect(format(4, '  Глава 7 Итог  '), 'Глава 7 Итог');
  });
}
