import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mood/data/database/app_database.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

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

  test('migration v1 to v5 adds columns and resets structural reflowable page counts', () async {
    final directory = await Directory.systemTemp.createTemp('mood-migration');
    final file = File('${directory.path}/mood.db');
    try {
      final raw = sqlite.sqlite3.open(file.path);
      raw.execute('''
        CREATE TABLE books (
          id TEXT NOT NULL PRIMARY KEY,
          hash TEXT NOT NULL,
          title TEXT NOT NULL,
          author TEXT NOT NULL,
          format TEXT NOT NULL,
          file_path TEXT NOT NULL,
          cover_path TEXT,
          added_at INTEGER NOT NULL,
          last_opened_at INTEGER,
          is_favorite INTEGER NOT NULL DEFAULT 0,
          rating INTEGER NOT NULL DEFAULT 0,
          total_locations INTEGER NOT NULL DEFAULT 0,
          updated_at INTEGER NOT NULL
        );
      ''');
      raw.execute('''
        CREATE TABLE bookmarks (
          id TEXT NOT NULL PRIMARY KEY,
          book_id TEXT NOT NULL REFERENCES books(id) ON DELETE CASCADE,
          chapter_index INTEGER NOT NULL,
          location TEXT NOT NULL,
          quote_text TEXT,
          note TEXT,
          title TEXT,
          color TEXT NOT NULL,
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL
        );
      ''');
      raw.execute('PRAGMA user_version = 1');
      raw.execute(
        "INSERT INTO books (id, hash, title, author, format, file_path, added_at, total_locations, updated_at) "
        "VALUES ('book-1', 'h', 't', 'a', 'epub', '/x.epub', 1, 3, 1), "
        "('book-pdf', 'hp', 'p', 'a', 'pdf', '/x.pdf', 1, 40, 1)",
      );
      raw.execute(
        "INSERT INTO bookmarks (id, book_id, chapter_index, location, color, created_at, updated_at) "
        "VALUES ('bm-1', 'book-1', 0, 'cfi', '#D9A9A6', 1, 1)",
      );
      raw.close();

      final database = AppDatabase(NativeDatabase(File(file.path)));
      final row = await (database.select(
        database.bookmarks,
      )..where((table) => table.id.equals('bm-1'))).getSingle();
      expect(row.page == null, isTrue);
      expect(row.chapterTitle == null, isTrue);
      expect(row.color, '#D9A9A6');

      final bookRow = await (database.select(
        database.books,
      )..where((table) => table.id.equals('book-1'))).getSingle();
      expect(bookRow.deletedAt, isNull);
      expect(bookRow.totalLocations, 0);
      final pdfRow = await (database.select(
        database.books,
      )..where((table) => table.id.equals('book-pdf'))).getSingle();
      expect(pdfRow.totalLocations, 40);

      final now = DateTime.utc(2026, 2, 1);
      await database
          .into(database.bookmarks)
          .insert(
            BookmarksCompanion.insert(
              id: 'bm-2',
              bookId: 'book-1',
              chapterIndex: 1,
              location: 'cfi-2',
              createdAt: now,
              updatedAt: now,
              page: const Value(42),
              chapterTitle: const Value('Глава обкатки'),
            ),
          );
      final inserted = await (database.select(
        database.bookmarks,
      )..where((table) => table.id.equals('bm-2'))).getSingle();
      expect(inserted.page, 42);
      expect(inserted.chapterTitle, 'Глава обкатки');
      expect(inserted.color, isNull);
      await database.close();
    } finally {
      if (file.existsSync()) {
        file.deleteSync();
      }
      directory.deleteSync(recursive: true);
    }
  });
}
