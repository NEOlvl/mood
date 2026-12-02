import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mood/app/mood_app.dart';
import 'package:mood/application/library/library_providers.dart';
import 'package:mood/domain/entities/book.dart';
import 'package:mood/domain/entities/bookmark.dart';
import 'package:mood/domain/entities/reading_progress.dart';
import 'package:mood/domain/repositories/bookmark_repository.dart';
import 'package:mood/domain/repositories/library_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('MoodApp renders the library shell with seeded books', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          libraryBootstrapProvider.overrideWith((ref) async {}),
          libraryRepositoryProvider.overrideWithValue(_FakeLibraryRepository()),
          bookmarkRepositoryProvider.overrideWithValue(
            _FakeBookmarkRepository(),
          ),
        ],
        child: const MoodApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();

    expect(find.text('Продолжить чтение'), findsOneWidget);
    expect(find.text('Недавние'), findsOneWidget);
    expect(find.text('Шёпот бумажных домов'), findsWidgets);
    expect(find.byIcon(LucideIcons.slidersHorizontal), findsOneWidget);
  });

  testWidgets('fresh empty library shows immediate add affordances', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          libraryBootstrapProvider.overrideWith((ref) async {}),
          libraryRepositoryProvider.overrideWithValue(
            _FakeLibraryRepository(empty: true),
          ),
          bookmarkRepositoryProvider.overrideWithValue(
            _FakeBookmarkRepository(),
          ),
        ],
        child: const MoodApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();

    expect(find.text('В библиотеке пока пусто'), findsOneWidget);
    expect(
      find.text('Добавьте первую книгу, чтобы она появилась на главной полке.'),
      findsOneWidget,
    );
    // The dashed shelf button is visible before the empty-state card, and the
    // card itself repeats the same action for discoverability.
    expect(find.text('Добавить книгу'), findsNWidgets(2));
  });
}

class _FakeLibraryRepository implements LibraryRepository {
  _FakeLibraryRepository({bool empty = false})
    : books = empty
          ? <Book>[]
          : [
              Book(
                id: 'book-1',
                contentHash: 'hash-1',
                title: 'Шёпот бумажных домов',
                author: 'Мария Лебедева',
                format: BookFormat.epub,
                filePath: 'demo://book-1.epub',
                addedAt: DateTime.utc(2026, 1, 1),
                lastOpenedAt: DateTime.utc(2026, 1, 2),
                isFavorite: true,
                rating: 5,
                totalLocations: 320,
                updatedAt: DateTime.utc(2026, 1, 2),
              ),
            ];

  final List<Book> books;

  @override
  Stream<List<Book>> watchBooks() => Stream.value(books);

  @override
  Stream<List<Book>> watchFavoriteBooks() =>
      Stream.value(books.where((book) => book.isFavorite).toList());

  @override
  Stream<List<Book>> watchRecentBooks({int limit = 8}) =>
      Stream.value(books.take(limit).toList());

  @override
  Stream<List<Book>> watchTrashedBooks() => Stream.value(const []);

  @override
  Stream<Book?> watchBook(String bookId) =>
      Stream.value(books.where((book) => book.id == bookId).firstOrNull);

  @override
  Future<Book?> getBookByContentHash(String contentHash) async => null;

  @override
  Stream<List<ReadingProgress>> watchReadingProgress() => Stream.value([
    ReadingProgress(
      bookId: 'book-1',
      location: 'demo-page-176',
      percent: 0.55,
      chapterIndex: 7,
      updatedAt: DateTime.utc(2026, 1, 2),
    ),
  ]);

  @override
  Future<ReadingProgress?> getReadingProgress(String bookId) async => null;

  @override
  Future<void> upsertBook(Book book) async {}

  @override
  Future<void> updateBookDetails({
    required String bookId,
    required String title,
    required String author,
    String? coverImagePath,
    bool removeCover = false,
  }) async {}

  @override
  Future<void> setFavorite(String bookId, bool isFavorite) async {}

  @override
  Future<void> setRating(String bookId, int rating) async {}

  @override
  Future<void> markOpened(String bookId, DateTime openedAt) async {}

  @override
  Future<void> softDeleteBook(String bookId) async {}

  @override
  Future<void> restoreBook(String bookId) async {}

  @override
  Future<void> deleteBookForever(String bookId) async {}

  @override
  Future<void> upsertProgress(ReadingProgress progress) async {}
}

class _FakeBookmarkRepository implements BookmarkRepository {
  final bookmarks = <Bookmark>[];

  @override
  Stream<List<Bookmark>> watchBookmarks() => Stream.value(bookmarks);

  @override
  Stream<List<Bookmark>> watchBookmarksForBook(String bookId) =>
      Stream.value(bookmarks);

  @override
  Future<Bookmark?> getBookmarkById(String bookmarkId) async => null;

  @override
  Future<void> upsertBookmark(Bookmark bookmark) async {}

  @override
  Future<void> deleteBookmark(String bookmarkId) async {}
}
