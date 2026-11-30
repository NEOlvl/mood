import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/application/library/library_providers.dart';
import 'package:mood/app/mood_app.dart';
import 'package:mood/domain/entities/book.dart';
import 'package:mood/domain/entities/bookmark.dart';
import 'package:mood/domain/entities/reading_progress.dart';
import 'package:mood/domain/repositories/bookmark_repository.dart';
import 'package:mood/domain/repositories/library_repository.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/screens/settings/settings_screen.dart';
import 'package:mood/presentation/theme/mood_theme_factory.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// TZ §6: the UI must survive the system font scale without overflow.
/// These tests pump the home and settings screens at textScaler 1.3 and
/// fail on any render overflow exception.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('home screen does not overflow at textScaler 1.3', (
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
        child: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
          child: const MoodApp(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();

    expect(find.text('Продолжить чтение'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('settings screen does not overflow at textScaler 1.3', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});

    await tester.pumpWidget(
      ProviderScope(
        child: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
          child: MaterialApp(
            theme: MoodThemeFactory.resolve(
              themeId: 'powder-rose',
              brightness: Brightness.light,
            ),
            localizationsDelegates: <LocalizationsDelegate<dynamic>>[
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: const SettingsScreen(),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}

class _FakeLibraryRepository implements LibraryRepository {
  _FakeLibraryRepository()
    : books = [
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
  Future<void> setFavorite(String bookId, bool isFavorite) async {}

  @override
  Future<void> setRating(String bookId, int rating) async {}

  @override
  Future<void> markOpened(String bookId, DateTime openedAt) async {}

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
