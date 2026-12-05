import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mood/data/database/app_database.dart' hide Book, Bookmark;
import 'package:mood/data/repositories/drift_best_quote_repository.dart';
import 'package:mood/data/repositories/drift_bookmark_repository.dart';
import 'package:mood/data/repositories/drift_library_repository.dart';
import 'package:mood/domain/entities/book.dart';
import 'package:mood/domain/entities/bookmark.dart';
import 'package:mood/domain/entities/reading_progress.dart';
import 'package:mood/domain/repositories/library_repository.dart';
import 'package:path/path.dart' as p;

import 'test_library_fixture.dart';

void main() {
  test('test fixture exposes deterministic library rows', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);

    await seedTestLibrary(database);

    final repository = DriftLibraryRepository(database);
    final books = await repository.watchBooks().first;
    final progress = await repository.watchReadingProgress().first;
    final bookmarks = await DriftBookmarkRepository(database)
        .watchBookmarks()
        .first;

    expect(books, hasLength(8));
    expect(progress, hasLength(7));
    expect(bookmarks, hasLength(5));
    expect(books.map((book) => book.id).toSet(), hasLength(8));
  });

  test(
    'library repository exposes recent books and updates metadata',
    () async {
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      await seedTestLibrary(database);
      final repository = DriftLibraryRepository(database);

      final recent = await repository.watchRecentBooks(limit: 3).first;
      expect(recent.map((book) => book.id), [
        'demo-book-1',
        'demo-book-2',
        'demo-book-3',
      ]);

      await repository.setFavorite('demo-book-4', true);
      await repository.setRating('demo-book-4', 5);
      final updated = await repository.watchBook('demo-book-4').first;

      expect(updated?.isFavorite, isTrue);
      expect(updated?.rating, 5);
    },
  );

  test(
    'soft-deleted books disappear from active queries until restored',
    () async {
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      await seedTestLibrary(database);
      final repository = DriftLibraryRepository(database);
      final bookmarks = DriftBookmarkRepository(database);

      await repository.softDeleteBook('demo-book-1');

      expect(
        (await repository.watchBooks().first).map((book) => book.id),
        isNot(contains('demo-book-1')),
      );
      expect(
        (await repository.watchTrashedBooks().first).map((book) => book.id),
        contains('demo-book-1'),
      );
      expect(
        (await repository.watchFavoriteBooks().first).map((book) => book.id),
        isNot(contains('demo-book-1')),
      );
      expect(
        (await repository.watchRecentBooks().first).map((book) => book.id),
        isNot(contains('demo-book-1')),
      );
      expect(await repository.watchBook('demo-book-1').first, isNull);
      expect(await repository.getBookByContentHash('demo-demo-book-1'), isNull);
      expect(
        (await repository.watchReadingProgress().first).map(
          (entry) => entry.bookId,
        ),
        isNot(contains('demo-book-1')),
      );
      expect(await repository.getReadingProgress('demo-book-1'), isNull);
      expect(
        (await bookmarks.watchBookmarks().first).map(
          (bookmark) => bookmark.bookId,
        ),
        isNot(contains('demo-book-1')),
      );
      expect(
        await bookmarks.watchBookmarksForBook('demo-book-1').first,
        isEmpty,
      );
      expect(await bookmarks.getBookmarkById('demo-bookmark-1'), isNull);

      await repository.restoreBook('demo-book-1');

      expect(
        (await repository.watchBooks().first).map((book) => book.id),
        contains('demo-book-1'),
      );
      expect(await repository.watchTrashedBooks().first, isEmpty);
      expect(await repository.watchBook('demo-book-1').first, isNotNull);
      expect(
        await bookmarks.watchBookmarksForBook('demo-book-1').first,
        hasLength(2),
      );
    },
  );

  test('updateBookDetails edits metadata without touching the cover', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    await seedTestLibrary(database);
    final repository = DriftLibraryRepository(database);
    final before = await repository.watchBook('demo-book-1').first;

    await repository.updateBookDetails(
      bookId: 'demo-book-1',
      title: '  Новое название  ',
      author: '  Новый автор  ',
    );

    final updated = await repository.watchBook('demo-book-1').first;
    expect(updated?.title, 'Новое название');
    expect(updated?.author, 'Новый автор');
    expect(updated?.coverPath, before?.coverPath);
  });

  test('updateBookDetails rejects an empty title', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    await seedTestLibrary(database);
    final repository = DriftLibraryRepository(database);

    await expectLater(
      repository.updateBookDetails(
        bookId: 'demo-book-1',
        title: '   ',
        author: 'Автор',
      ),
      throwsA(isA<ArgumentError>()),
    );
    expect(
      (await repository.watchBook('demo-book-1').first)?.title,
      'Шёпот бумажных домов',
    );
  });

  test('custom cover is copied, replaced and removed safely', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    await seedTestLibrary(database);
    final tempDirectory = await Directory.systemTemp.createTemp(
      'mood-cover-test',
    );
    addTearDown(() async {
      if (await tempDirectory.exists()) {
        await tempDirectory.delete(recursive: true);
      }
    });
    final supportDirectory = Directory(p.join(tempDirectory.path, 'support'));
    final sourceCover = File(p.join(tempDirectory.path, 'cover.png'));
    await sourceCover.writeAsBytes(
      base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
      ),
      flush: true,
    );
    final repository = DriftLibraryRepository(
      database,
      applicationSupportDirectory: () async => supportDirectory,
    );

    await repository.updateBookDetails(
      bookId: 'demo-book-1',
      title: 'Книга с обложкой',
      author: 'Автор',
      coverImagePath: sourceCover.path,
    );

    final withCover = await repository.watchBook('demo-book-1').first;
    expect(withCover?.title, 'Книга с обложкой');
    expect(withCover?.hasCustomCover, isTrue);
    final firstCoverPath = withCover?.coverPath;
    expect(firstCoverPath, isNotNull);
    expect(await File(firstCoverPath!).exists(), isTrue);
    expect(await File(firstCoverPath).length(), await sourceCover.length());
    expect(
      p
          .normalize(firstCoverPath)
          .startsWith(p.normalize(supportDirectory.path)),
      isTrue,
    );

    await repository.updateBookDetails(
      bookId: 'demo-book-1',
      title: 'Книга с обложкой',
      author: 'Автор',
      coverImagePath: sourceCover.path,
    );
    final replaced = await repository.watchBook('demo-book-1').first;
    expect(replaced?.coverPath, isNot(firstCoverPath));
    expect(await File(firstCoverPath).exists(), isFalse);

    await repository.updateBookDetails(
      bookId: 'demo-book-1',
      title: 'Книга без обложки',
      author: 'Автор',
      removeCover: true,
    );
    final withoutCover = await repository.watchBook('demo-book-1').first;
    expect(withoutCover?.coverPath, isNull);
    expect(withoutCover?.hasCustomCover, isFalse);
    expect(await File(replaced!.coverPath!).exists(), isFalse);
  });

  test('invalid cover input does not update metadata', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    await seedTestLibrary(database);
    final tempDirectory = await Directory.systemTemp.createTemp(
      'mood-cover-test',
    );
    addTearDown(() async {
      if (await tempDirectory.exists()) {
        await tempDirectory.delete(recursive: true);
      }
    });
    final badCover = File(p.join(tempDirectory.path, 'cover.png'));
    await badCover.writeAsBytes(const [1, 2, 3, 4], flush: true);
    final repository = DriftLibraryRepository(
      database,
      applicationSupportDirectory: () async =>
          Directory(p.join(tempDirectory.path, 'support')),
    );

    await expectLater(
      repository.updateBookDetails(
        bookId: 'demo-book-1',
        title: 'Не должно сохраниться',
        author: 'Автор',
        coverImagePath: badCover.path,
      ),
      throwsA(isA<BookCoverUpdateException>()),
    );
    expect(
      (await repository.watchBook('demo-book-1').first)?.title,
      'Шёпот бумажных домов',
    );
  });

  test(
    'bookmark color round-trips nullable storage and classic fallback',
    () async {
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      await seedTestLibrary(database);
      final repository = DriftBookmarkRepository(database);
      final now = DateTime.utc(2026, 3, 1);

      await repository.upsertBookmark(
        Bookmark(
          id: 'classic-bookmark',
          bookId: 'demo-book-1',
          chapterIndex: 0,
          location: 'cfi-classic',
          createdAt: now,
          updatedAt: now,
        ),
      );
      await repository.upsertBookmark(
        Bookmark(
          id: 'custom-bookmark',
          bookId: 'demo-book-1',
          chapterIndex: 0,
          location: 'cfi-custom',
          color: '#123456',
          createdAt: now,
          updatedAt: now,
        ),
      );

      final classic = await repository.getBookmarkById('classic-bookmark');
      final custom = await repository.getBookmarkById('custom-bookmark');
      expect(classic?.colorOrNull, isNull);
      expect(classic?.usesClassicColor, isTrue);
      expect(classic?.color, Bookmark.classicColor);
      expect(custom?.colorOrNull, '#123456');
      expect(custom?.usesClassicColor, isFalse);
    },
  );

  test('deleteBookForever removes rows and app-owned copied files', () async {
    final database = AppDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    final tempDirectory = await Directory.systemTemp.createTemp(
      'mood-trash-test',
    );
    addTearDown(() async {
      if (await tempDirectory.exists()) {
        await tempDirectory.delete(recursive: true);
      }
    });

    final supportDirectory = Directory(p.join(tempDirectory.path, 'support'));
    final bookFile = File(
      p.join(supportDirectory.path, 'library', 'books', 'hash-user.epub'),
    );
    final coverFile = File(
      p.join(supportDirectory.path, 'library', 'covers', 'hash-user.jpg'),
    );
    await bookFile.create(recursive: true);
    await coverFile.create(recursive: true);
    await bookFile.writeAsBytes(const [1, 2, 3]);
    await coverFile.writeAsBytes(const [4, 5, 6]);

    final repository = DriftLibraryRepository(
      database,
      applicationSupportDirectory: () async => supportDirectory,
    );
    final bookmarks = DriftBookmarkRepository(database);
    final quotes = DriftBestQuoteRepository(database);
    final now = DateTime.utc(2026, 3, 1);
    final book = Book(
      id: 'user-book',
      contentHash: 'hash-user',
      title: 'Пользовательская книга',
      author: 'Автор',
      format: BookFormat.epub,
      filePath: bookFile.path,
      coverPath: coverFile.path,
      addedAt: now,
      isFavorite: false,
      rating: 0,
      totalLocations: 10,
      updatedAt: now,
    );
    await repository.upsertBook(book);
    await repository.upsertProgress(
      ReadingProgress(
        bookId: book.id,
        location: 'cfi',
        percent: 0.4,
        chapterIndex: 0,
        updatedAt: now,
      ),
    );
    await bookmarks.upsertBookmark(
      Bookmark(
        id: 'user-bookmark',
        bookId: book.id,
        chapterIndex: 0,
        location: 'cfi',
        createdAt: now,
        updatedAt: now,
      ),
    );
    await quotes.replaceForBook(book.id, ['user-bookmark']);

    await repository.softDeleteBook(book.id);
    await repository.deleteBookForever(book.id);

    expect(await database.select(database.books).get(), isEmpty);
    expect(
      await database.select(database.readingProgressEntries).get(),
      isEmpty,
    );
    expect(await database.select(database.bookmarks).get(), isEmpty);
    expect(await database.select(database.bestQuotes).get(), isEmpty);
    expect(await bookFile.exists(), isFalse);
    expect(await coverFile.exists(), isFalse);
  });

  test(
    'deleteBookForever keeps a shared imported file until the last reference',
    () async {
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      final tempDirectory = await Directory.systemTemp.createTemp(
        'mood-shared-file-test',
      );
      addTearDown(() async {
        if (await tempDirectory.exists()) {
          await tempDirectory.delete(recursive: true);
        }
      });

      final supportDirectory = Directory(p.join(tempDirectory.path, 'support'));
      final bookFile = File(
        p.join(supportDirectory.path, 'library', 'books', 'hash-shared.epub'),
      );
      final coverFile = File(
        p.join(supportDirectory.path, 'library', 'covers', 'hash-shared.jpg'),
      );
      await bookFile.create(recursive: true);
      await coverFile.create(recursive: true);
      await bookFile.writeAsBytes(const [1, 2, 3], flush: true);
      await coverFile.writeAsBytes(const [4, 5, 6], flush: true);

      final repository = DriftLibraryRepository(
        database,
        applicationSupportDirectory: () async => supportDirectory,
      );
      final now = DateTime.utc(2026, 3, 1);
      Book book(String id) => Book(
        id: id,
        contentHash: 'hash-shared',
        title: 'Повторный импорт',
        author: 'Автор',
        format: BookFormat.epub,
        filePath: bookFile.path,
        coverPath: coverFile.path,
        addedAt: now,
        isFavorite: false,
        rating: 0,
        totalLocations: 10,
        updatedAt: now,
      );
      await repository.upsertBook(book('trashed-copy'));
      await repository.upsertBook(book('active-copy'));

      await repository.softDeleteBook('trashed-copy');
      await repository.deleteBookForever('trashed-copy');

      expect(await bookFile.exists(), isTrue);
      expect(await coverFile.exists(), isTrue);

      await repository.softDeleteBook('active-copy');
      await repository.deleteBookForever('active-copy');

      expect(await bookFile.exists(), isFalse);
      expect(await coverFile.exists(), isFalse);
    },
  );

  test(
    'deleteBookForever never deletes files outside app support storage',
    () async {
      final database = AppDatabase(NativeDatabase.memory());
      addTearDown(database.close);
      final tempDirectory = await Directory.systemTemp.createTemp(
        'mood-trash-test',
      );
      addTearDown(() async {
        if (await tempDirectory.exists()) {
          await tempDirectory.delete(recursive: true);
        }
      });

      final supportDirectory = Directory(p.join(tempDirectory.path, 'support'));
      final externalFile = File(p.join(tempDirectory.path, 'external.epub'));
      await externalFile.writeAsBytes(const [1, 2, 3], flush: true);

      final repository = DriftLibraryRepository(
        database,
        applicationSupportDirectory: () async => supportDirectory,
      );
      final now = DateTime.utc(2026, 3, 1);
      await repository.upsertBook(
        Book(
          id: 'external-book',
          contentHash: 'hash-external',
          title: 'Внешняя книга',
          author: 'Автор',
          format: BookFormat.epub,
          filePath: externalFile.path,
          addedAt: now,
          isFavorite: false,
          rating: 0,
          totalLocations: 10,
          updatedAt: now,
        ),
      );

      await repository.softDeleteBook('external-book');
      await repository.deleteBookForever('external-book');

      expect(await database.select(database.books).get(), isEmpty);
      expect(await externalFile.exists(), isTrue);
    },
  );
}
