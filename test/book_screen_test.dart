import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/application/library/library_providers.dart';
import 'package:mood/domain/entities/best_quote.dart';
import 'package:mood/domain/entities/book.dart';
import 'package:mood/domain/entities/bookmark.dart';
import 'package:mood/domain/entities/reading_progress.dart';
import 'package:mood/domain/repositories/best_quote_repository.dart';
import 'package:mood/domain/repositories/bookmark_repository.dart';
import 'package:mood/domain/repositories/library_repository.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/screens/book/book_screen.dart';
import 'package:mood/presentation/screens/bookmarks/bookmark_book_screen.dart';
import 'package:mood/presentation/theme/mood_theme_factory.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('rating tap persists and updates title and subtitle', (
    tester,
  ) async {
    final library = FakeLibraryRepository();
    await pumpBookScreen(tester, library: library);

    expect(find.text('Как вам книга?'), findsOneWidget);
    expect(find.text('Оцените, когда захотите'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('rating-dot-5')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('rating-dot-5')));
    await tester.pump();
    await tester.pump();

    expect(library.ratings['book-1'], 5);
    expect(find.text('Книга на всю жизнь'), findsOneWidget);
    expect(find.text('Буду возвращаться'), findsOneWidget);
  });

  testWidgets('favorite toggle shows toasts and persists', (tester) async {
    final library = FakeLibraryRepository();
    await pumpBookScreen(tester, library: library);

    await tester.tap(find.byKey(const Key('book-favorite-button')));
    await tester.pump();
    await tester.pump();
    expect(library.favorites['book-1'], isTrue);
    expect(find.text('Добавлено в избранное'), findsOneWidget);
  });

  testWidgets('unknown reflowable page count does not block first open', (
    tester,
  ) async {
    final library = FakeLibraryRepository(empty: true);
    await pumpBookScreen(tester, library: library);

    expect(find.text('В этой книге пока нет страниц'), findsNothing);
    await tester.tap(find.byKey(const Key('book-continue-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('reader-opened-book-1'), findsOneWidget);
    expect(find.text('Эта книга пока пустая'), findsNothing);
  });

  testWidgets('continue meta shows chapter and page from progress', (
    tester,
  ) async {
    await pumpBookScreen(tester, library: FakeLibraryRepository());
    expect(find.text('Глава 8, стр. 176'), findsOneWidget);
  });

  testWidgets('quote picker enforces max three and saves selection', (
    tester,
  ) async {
    final bookmarks = FakeBookmarkRepository()
      ..bookmarks.addAll([
        makeBookmark('bm-1', quote: 'Первая цитата'),
        makeBookmark('bm-2', quote: 'Вторая цитата'),
        makeBookmark('bm-3', quote: 'Третья цитата'),
        makeBookmark('bm-4', quote: 'Четвёртая цитата'),
      ]);
    final bestQuotes = FakeBestQuoteRepository();
    await pumpBookScreen(
      tester,
      library: FakeLibraryRepository(),
      bookmarkRepository: bookmarks,
      bestQuoteRepository: bestQuotes,
    );

    await tester.scrollUntilVisible(
      find.byKey(const Key('quote-picker-open')),
      100,
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('quote-picker-open')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Отмечено 0 из 3'), findsOneWidget);

    for (final id in ['bm-1', 'bm-2', 'bm-3']) {
      await tester.tap(find.byKey(Key('quote-pick-$id')));
      await tester.pump();
    }
    expect(find.text('Отмечено 3 из 3'), findsOneWidget);

    await tester.tap(find.byKey(const Key('quote-pick-bm-4')));
    await tester.pump();
    await tester.pump();
    expect(find.text('Можно выбрать не больше трёх цитат'), findsOneWidget);
    expect(find.text('Отмечено 3 из 3'), findsOneWidget);

    await tester.tap(find.byKey(const Key('quote-picker-done')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(bestQuotes.replaced['book-1'], ['bm-1', 'bm-2', 'bm-3']);
  });

  testWidgets('removing a quote keeps the bookmark itself', (tester) async {
    final bookmarks = FakeBookmarkRepository()
      ..bookmarks.add(makeBookmark('bm-1', quote: 'Единственная цитата'));
    final bestQuotes = FakeBestQuoteRepository()
      ..quotes.add(
        BestQuote(
          id: 'q-1',
          bookId: 'book-1',
          bookmarkId: 'bm-1',
          position: 0,
          updatedAt: DateTime.utc(2026, 1, 1),
        ),
      );
    await pumpBookScreen(
      tester,
      library: FakeLibraryRepository(),
      bookmarkRepository: bookmarks,
      bestQuoteRepository: bestQuotes,
    );

    await tester.scrollUntilVisible(
      find.byKey(const Key('quote-remove-bm-1')),
      100,
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('quote-remove-bm-1')));
    await tester.pump();
    await tester.pump();

    expect(bestQuotes.quotes, isEmpty);
    expect(bookmarks.bookmarks, hasLength(1));
  });

  testWidgets('book page omits bookmark list and file format stat', (
    tester,
  ) async {
    final bookmarks = FakeBookmarkRepository()
      ..bookmarks.add(makeBookmark('bm-1', quote: 'Текст фрагмента'));
    await pumpBookScreen(
      tester,
      library: FakeLibraryRepository(),
      bookmarkRepository: bookmarks,
    );

    expect(find.text('Закладки'), findsNothing);
    expect(find.byKey(const Key('bookmark-edit-bm-1')), findsNothing);
    expect(find.text('EPUB'), findsNothing);
    expect(find.text('320 страниц'), findsOneWidget);
    expect(find.text('1 закладка'), findsOneWidget);
  });

  testWidgets('level 2 groups only chapters with bookmarks and shows titles', (
    tester,
  ) async {
    final bookmarks = FakeBookmarkRepository()
      ..bookmarks.addAll([
        makeBookmark('bm-1', quote: 'Первая', chapterIndex: 0),
        makeBookmark(
          'bm-2',
          quote: 'Вторая',
          chapterIndex: 4,
          chapterTitle: 'Ночной разговор',
        ),
      ]);
    await pumpBookmarkBookScreen(
      tester,
      library: FakeLibraryRepository(),
      bookmarkRepository: bookmarks,
    );

    expect(find.text('Глава 1'), findsOneWidget);
    expect(find.text('Глава 5 · Ночной разговор'), findsOneWidget);
    expect(find.text('Глава 2'), findsNothing);
    expect(find.text('Глава 3'), findsNothing);
  });

  testWidgets('pencil on level 2 opens editor and delete removes bookmark', (
    tester,
  ) async {
    final bookmarks = FakeBookmarkRepository()
      ..bookmarks.add(makeBookmark('bm-1', quote: 'Фрагмент'));
    await pumpBookmarkBookScreen(
      tester,
      library: FakeLibraryRepository(),
      bookmarkRepository: bookmarks,
    );

    await tester.tap(find.byKey(const Key('bookmark-edit-bm-1')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Редактировать закладку'), findsOneWidget);

    tester
        .widget<TextButton>(find.byKey(const Key('bookmark-editor-delete')))
        .onPressed!();
    await tester.pump();
    expect(find.text('Нажмите ещё раз, чтобы удалить'), findsOneWidget);
    tester
        .widget<TextButton>(find.byKey(const Key('bookmark-editor-delete')))
        .onPressed!();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(bookmarks.bookmarks, isEmpty);
    expect(find.text('Закладка удалена'), findsOneWidget);
  });

  testWidgets('edit sheet validates empty title and saves metadata', (
    tester,
  ) async {
    final library = FakeLibraryRepository();
    await pumpBookScreen(tester, library: library);

    await tester.tap(find.byKey(const Key('book-edit-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Изменить книгу'), findsOneWidget);
    expect(find.byKey(const Key('book-cover-remove')), findsNothing);

    await tester.enterText(find.byKey(const Key('book-editor-title')), '   ');
    await tester.tap(find.byKey(const Key('book-editor-save')));
    await tester.pump();
    expect(find.text('Введите название книги'), findsOneWidget);
    expect(library.updatedTitles, isEmpty);

    await tester.enterText(
      find.byKey(const Key('book-editor-title')),
      '  Тихая редакция  ',
    );
    await tester.enterText(
      find.byKey(const Key('book-editor-author')),
      '  Ирина Соколова  ',
    );
    await tester.tap(find.byKey(const Key('book-editor-save')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(library.updatedTitles['book-1'], 'Тихая редакция');
    expect(library.updatedAuthors['book-1'], 'Ирина Соколова');
    expect(find.text('Книга обновлена'), findsOneWidget);
    expect(find.text('Тихая редакция'), findsWidgets);
  });

  testWidgets('custom cover can be removed from the edit sheet', (
    tester,
  ) async {
    final library = FakeLibraryRepository();
    await library.updateBookDetails(
      bookId: 'book-1',
      title: 'Шёпот бумажных домов',
      author: 'Мария Лебедева',
      coverImagePath: '/tmp/cover.png',
    );
    await pumpBookScreen(tester, library: library);

    await tester.tap(find.byKey(const Key('book-edit-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byKey(const Key('book-cover-remove')), findsOneWidget);
    await tester.tap(find.byKey(const Key('book-cover-remove')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('book-editor-save')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(library.coverRemovals, contains('book-1'));
    expect(library.books.single.coverPath, isNull);
    expect(library.books.single.hasCustomCover, isFalse);
  });

  testWidgets('delete button confirms and moves book to trash', (tester) async {
    final library = FakeLibraryRepository();
    await pumpBookScreen(tester, library: library);

    await tester.tap(find.byKey(const Key('book-delete-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Удалить книгу?'), findsOneWidget);
    expect(find.text('Она переместится в корзину'), findsOneWidget);

    await tester.tap(find.byKey(const Key('book-delete-confirm')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(library.softDeleted, ['book-1']);
    expect(find.text('Книга перемещена в корзину'), findsOneWidget);
  });

  testWidgets('bookmarks tab editor saves the selected highlight color', (
    tester,
  ) async {
    final bookmarks = FakeBookmarkRepository()
      ..bookmarks.add(makeBookmark('bm-1', quote: 'Фрагмент', color: null));
    await pumpBookmarkBookScreen(
      tester,
      library: FakeLibraryRepository(),
      bookmarkRepository: bookmarks,
    );

    await tester.tap(find.byKey(const Key('bookmark-edit-bm-1')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Цвет выделения'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('bookmark-color-green')));
    await tester.tap(find.byKey(const Key('bookmark-color-green')));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('bookmark-editor-save')));
    await tester.tap(find.byKey(const Key('bookmark-editor-save')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(bookmarks.bookmarks.single.colorOrNull, '#7A958F');
  });
}

Bookmark makeBookmark(
  String id, {
  String? quote,
  int chapterIndex = 0,
  String? chapterTitle,
  String? color = '#D9A9A6',
}) {
  return Bookmark(
    id: id,
    bookId: 'book-1',
    chapterIndex: chapterIndex,
    location: 'demo-page-12',
    color: color,
    createdAt: DateTime.utc(2026, 1, 1),
    updatedAt: DateTime.utc(2026, 1, 1),
    quoteText: quote,
    title: 'Закладка $id',
    page: 12,
    chapterTitle: chapterTitle,
  );
}

Future<void> pumpBookScreen(
  WidgetTester tester, {
  required FakeLibraryRepository library,
  FakeBookmarkRepository? bookmarkRepository,
  FakeBestQuoteRepository? bestQuoteRepository,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  final router = GoRouter(
    initialLocation: '/books/book-1',
    routes: [
      GoRoute(
        path: '/books/:bookId',
        builder: (context, state) =>
            BookScreen(bookId: state.pathParameters['bookId']!),
      ),
      GoRoute(
        path: '/reader/:bookId',
        builder: (context, state) => Scaffold(
          body: Text('reader-opened-${state.pathParameters['bookId']}'),
        ),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        libraryBootstrapProvider.overrideWith((ref) async {}),
        libraryRepositoryProvider.overrideWithValue(library),
        bookmarkRepositoryProvider.overrideWithValue(
          bookmarkRepository ?? FakeBookmarkRepository(),
        ),
        bestQuoteRepositoryProvider.overrideWithValue(
          bestQuoteRepository ?? FakeBestQuoteRepository(),
        ),
      ],
      child: MaterialApp.router(
        theme: MoodThemeFactory.resolve(
          themeId: 'powder-rose',
          brightness: Brightness.light,
        ),
        localizationsDelegates: <LocalizationsDelegate<dynamic>>[
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
}

Future<void> pumpBookmarkBookScreen(
  WidgetTester tester, {
  required FakeLibraryRepository library,
  required FakeBookmarkRepository bookmarkRepository,
}) async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        libraryBootstrapProvider.overrideWith((ref) async {}),
        libraryRepositoryProvider.overrideWithValue(library),
        bookmarkRepositoryProvider.overrideWithValue(bookmarkRepository),
        bestQuoteRepositoryProvider.overrideWithValue(
          FakeBestQuoteRepository(),
        ),
      ],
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
        home: const BookmarkBookScreen(bookId: 'book-1'),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
}

class FakeLibraryRepository implements LibraryRepository {
  FakeLibraryRepository({bool empty = false})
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
          isFavorite: false,
          rating: 0,
          totalLocations: empty ? 0 : 320,
          updatedAt: DateTime.utc(2026, 1, 2),
        ),
      ];

  final List<Book> books;
  final ratings = <String, int>{};
  final favorites = <String, bool>{};
  final softDeleted = <String>[];
  final updatedTitles = <String, String>{};
  final updatedAuthors = <String, String>{};
  final coverImageUpdates = <String, String?>{};
  final coverRemovals = <String>[];
  final _updates = StreamController<void>.broadcast();

  void _emit() => _updates.add(null);

  Book? _book(String bookId) =>
      books.where((book) => book.id == bookId).firstOrNull;

  @override
  Stream<List<Book>> watchBooks() async* {
    yield books;
    yield* _updates.stream.map((_) => books);
  }

  @override
  Stream<List<Book>> watchFavoriteBooks() => watchBooks();

  @override
  Stream<List<Book>> watchRecentBooks({int limit = 8}) => watchBooks();

  @override
  Stream<List<Book>> watchTrashedBooks() => Stream.value(const []);

  @override
  Stream<Book?> watchBook(String bookId) async* {
    yield _book(bookId);
    yield* _updates.stream.map((_) => _book(bookId));
  }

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
  }) async {
    final normalizedTitle = title.trim();
    if (normalizedTitle.isEmpty) {
      throw ArgumentError.value(title, 'title');
    }
    final index = books.indexWhere((book) => book.id == bookId);
    if (index < 0) {
      return;
    }
    updatedTitles[bookId] = normalizedTitle;
    updatedAuthors[bookId] = author.trim();
    if (coverImagePath != null) {
      coverImageUpdates[bookId] = coverImagePath;
    }
    if (removeCover) {
      coverRemovals.add(bookId);
    }
    final book = books[index];
    final coverPath = removeCover
        ? null
        : coverImagePath == null
        ? book.coverPath
        : '/app/covers/custom_${book.id}.png';
    books[index] = Book(
      id: book.id,
      contentHash: book.contentHash,
      title: normalizedTitle,
      author: author.trim(),
      format: book.format,
      filePath: book.filePath,
      coverPath: coverPath,
      addedAt: book.addedAt,
      lastOpenedAt: book.lastOpenedAt,
      deletedAt: book.deletedAt,
      isFavorite: book.isFavorite,
      rating: book.rating,
      totalLocations: book.totalLocations,
      updatedAt: DateTime.now().toUtc(),
    );
    _emit();
  }

  @override
  Future<void> setFavorite(String bookId, bool isFavorite) async {
    favorites[bookId] = isFavorite;
    _replaceBook(bookId, isFavorite: isFavorite);
    _emit();
  }

  @override
  Future<void> setRating(String bookId, int rating) async {
    ratings[bookId] = rating;
    _replaceBook(bookId, rating: rating);
    _emit();
  }

  void _replaceBook(String bookId, {bool? isFavorite, int? rating}) {
    final index = books.indexWhere((book) => book.id == bookId);
    if (index < 0) {
      return;
    }
    final book = books[index];
    books[index] = Book(
      id: book.id,
      contentHash: book.contentHash,
      title: book.title,
      author: book.author,
      format: book.format,
      filePath: book.filePath,
      addedAt: book.addedAt,
      lastOpenedAt: book.lastOpenedAt,
      isFavorite: isFavorite ?? book.isFavorite,
      rating: rating ?? book.rating,
      totalLocations: book.totalLocations,
      updatedAt: book.updatedAt,
    );
  }

  @override
  Future<void> markOpened(String bookId, DateTime openedAt) async {}

  @override
  Future<void> softDeleteBook(String bookId) async {
    softDeleted.add(bookId);
    _emit();
  }

  @override
  Future<void> restoreBook(String bookId) async {}

  @override
  Future<void> deleteBookForever(String bookId) async {}

  @override
  Future<void> upsertProgress(ReadingProgress progress) async {}
}

class FakeBookmarkRepository implements BookmarkRepository {
  final bookmarks = <Bookmark>[];
  final _updates = StreamController<List<Bookmark>>.broadcast();

  void _emit() => _updates.add(List.of(bookmarks));

  List<Bookmark> _forBook(String bookId) =>
      bookmarks.where((item) => item.bookId == bookId).toList();

  @override
  Stream<List<Bookmark>> watchBookmarks() async* {
    yield List.of(bookmarks);
    yield* _updates.stream;
  }

  @override
  Stream<List<Bookmark>> watchBookmarksForBook(String bookId) async* {
    yield _forBook(bookId);
    yield* _updates.stream.map((_) => _forBook(bookId));
  }

  @override
  Future<Bookmark?> getBookmarkById(String bookmarkId) async {
    for (final bookmark in bookmarks) {
      if (bookmark.id == bookmarkId) {
        return bookmark;
      }
    }
    return null;
  }

  @override
  Future<void> upsertBookmark(Bookmark bookmark) async {
    final index = bookmarks.indexWhere((item) => item.id == bookmark.id);
    if (index >= 0) {
      bookmarks[index] = bookmark;
    } else {
      bookmarks.add(bookmark);
    }
    _emit();
  }

  @override
  Future<void> deleteBookmark(String bookmarkId) async {
    bookmarks.removeWhere((item) => item.id == bookmarkId);
    _emit();
  }
}

class FakeBestQuoteRepository implements BestQuoteRepository {
  final quotes = <BestQuote>[];
  final replaced = <String, List<String>>{};
  final _updates = StreamController<List<BestQuote>>.broadcast();

  void _emit() => _updates.add(List.of(quotes));

  List<BestQuote> _forBook(String bookId) {
    final items = quotes.where((item) => item.bookId == bookId).toList()
      ..sort((a, b) => a.position.compareTo(b.position));
    return items;
  }

  @override
  Stream<List<BestQuote>> watchForBook(String bookId) async* {
    yield _forBook(bookId);
    yield* _updates.stream.map((_) => _forBook(bookId));
  }

  @override
  Future<void> replaceForBook(String bookId, List<String> bookmarkIds) async {
    replaced[bookId] = List.of(bookmarkIds);
    quotes.removeWhere((item) => item.bookId == bookId);
    final now = DateTime.now().toUtc();
    for (var index = 0; index < bookmarkIds.length; index++) {
      quotes.add(
        BestQuote(
          id: 'q-$index',
          bookId: bookId,
          bookmarkId: bookmarkIds[index],
          position: index,
          updatedAt: now,
        ),
      );
    }
    _emit();
  }

  @override
  Future<void> removeByBookmarkId(String bookmarkId) async {
    quotes.removeWhere((item) => item.bookmarkId == bookmarkId);
    _emit();
  }
}
