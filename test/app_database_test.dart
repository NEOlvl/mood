import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mood/data/database/app_database.dart';

void main() {
  test('database creates the schema and stores a book', () async {
    final database = AppDatabase(NativeDatabase.memory());
    final now = DateTime.utc(2026, 1, 1);

    await database
        .into(database.books)
        .insert(
          BooksCompanion.insert(
            id: 'book-1',
            contentHash: 'hash-1',
            title: 'Пример книги',
            author: 'Автор',
            format: 'epub',
            filePath: '/books/example.epub',
            addedAt: now,
            updatedAt: now,
          ),
        );

    final stored = await database.select(database.books).getSingle();
    expect(stored.id, 'book-1');
    expect(stored.title, 'Пример книги');
    expect(stored.isFavorite, isFalse);
    expect(stored.rating, 0);

    await database.close();
  });
}
