import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/application/library/library_providers.dart';
import 'package:mood/application/reader/pdf_engine.dart';
import 'package:mood/application/reader/pdf_location.dart';
import 'package:mood/application/reader/pdf_providers.dart';
import 'package:mood/domain/entities/book.dart';
import 'package:mood/domain/entities/bookmark.dart';
import 'package:mood/domain/entities/reading_progress.dart';
import 'package:mood/domain/entities/reader_settings.dart';
import 'package:mood/domain/repositories/library_repository.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/screens/reader/pdf_reader_screen.dart';
import 'package:mood/presentation/screens/reader/reader_format_dispatcher.dart';
import 'package:mood/presentation/screens/reader/reader_screen.dart';
import 'package:mood/presentation/theme/mood_theme_factory.dart';
import 'package:mood/presentation/utils/location_utils.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'reader_screen_test.dart'
    show FakeBookmarkRepository, FakeReaderEngineController;

import 'package:mood/application/reader/reader_engine.dart';
import 'package:mood/application/reader/reader_providers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('PdfLocation codec round-trips and rejects malformed input', () {
    final page = PdfLocation.parse('pdf:7');
    expect(page, isNotNull);
    expect(page!.page, 7);
    expect(page.isFragment, isFalse);
    expect(page.format(), 'pdf:7');

    final fragment = PdfLocation.parse(
      'pdf:3;0.1,0.2,0.5,0.05|0.1,0.3,0.4,0.05',
    );
    expect(fragment, isNotNull);
    expect(fragment!.isFragment, isTrue);
    expect(fragment.rects, hasLength(2));
    expect(fragment.rects.first.x, closeTo(0.1, 0.0001));
    expect(
      fragment.format(),
      'pdf:3;0.1000,0.2000,0.5000,0.0500|0.1000,0.3000,0.4000,0.0500',
    );

    for (final bad in [
      'pdf:',
      'pdf:abc',
      'pdf:0',
      'pdf:-1',
      'pdf:3;bad',
      'pdf:3;0.1,0.2',
      'pdf:3;0.1,0.2,0.5,0.05,extra',
      'pdf:3;2,0.2,0.5,0.05',
      'pdf:3;0.1,0.2,-1,0.05',
      '',
      'epubcfi(/6/4!)',
    ]) {
      expect(PdfLocation.parse(bad), isNull, reason: bad);
    }
    expect(PdfLocation.isPdfLocation('pdf:1'), isTrue);
    expect(PdfLocation.isPdfLocation('epubcfi(/6)'), isFalse);
  });

  test('locationPageNumber understands pdf: locations', () {
    expect(locationPageNumber('pdf:5'), 5);
    expect(locationPageNumber('pdf:5;0.1,0.2,0.3,0.4'), 5);
    expect(locationPageNumber('demo-page-7'), 7);
    expect(locationPageNumber('42'), 42);
    expect(locationPageNumber('epubcfi(/6/4!/2)'), isNull);
  });

  testWidgets('PDF book dispatches to PdfReaderScreen, EPUB to ReaderScreen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final repository = _FakeLibraryRepository(BookFormat.pdf);
    final engine = FakePdfEngineController();
    await tester.pumpWidget(_wrap(repository, engine));
    await tester.pump();
    await tester.pump();
    expect(find.byType(PdfReaderScreen), findsOneWidget);
    expect(find.byType(ReaderScreen), findsNothing);
    await tester.pumpWidget(const SizedBox());

    final epubRepository = _FakeLibraryRepository(BookFormat.epub);
    await tester.pumpWidget(_wrap(epubRepository, engine, null, null, true));
    await tester.pump();
    expect(find.byType(ReaderScreen), findsOneWidget);
    expect(find.byType(PdfReaderScreen), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('PDF reader: progress save/restore, page label, buttons', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final repository = _FakeLibraryRepository(BookFormat.pdf);
    final engine = FakePdfEngineController();
    final bookmarkRepository = FakeBookmarkRepository();
    await tester.pumpWidget(_wrap(repository, engine, bookmarkRepository));
    await tester.pump();
    await tester.pump();

    expect(engine.openedPath, 'demo.pdf');
    expect(repository.openedBooks, contains('book-1'));

    engine.emitReady(
      const PdfReadyEvent(
        title: 't',
        pageCount: 40,
        outline: [PdfOutlineItem(title: 'Введение', page: 1, depth: 0)],
        hasTextLayer: true,
      ),
    );
    engine.emitRelocate(
      const PdfRelocateEvent(
        page: 5,
        pageCount: 40,
        chapterIndex: 0,
        chapterTitle: 'Введение',
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Глава 1 · Введение'), findsOneWidget);
    expect(find.text('Стр. 5 из 40'), findsOneWidget);
    expect(
      tester.widget<Scaffold>(find.byType(Scaffold)).resizeToAvoidBottomInset,
      isFalse,
    );
    expect(find.byKey(const Key('reader-toc-button')), findsOneWidget);
    expect(find.byKey(const Key('reader-search-button')), findsOneWidget);

    // progress saved debounced as pdf:<page>
    await tester.pump(const Duration(milliseconds: 800));
    expect(repository.savedProgress, isNotEmpty);
    expect(repository.savedProgress.last.location, 'pdf:5');
    expect(repository.savedProgress.last.chapterIndex, 0);

    // totalLocations reconciled to real page count
    await tester.pump(const Duration(milliseconds: 100));
    expect(repository.upsertedBooks.last.totalLocations, 40);

    // search opens the real sheet
    await tester.tap(find.byKey(const Key('reader-search-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('search-field')), findsOneWidget);
    await tester.tap(find.byKey(const Key('reader-sheet-scrim')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // center tap toggles bars
    engine.emitCenterTap();
    await tester.pump();
    await tester.pump();
    final opacity = tester.widget<AnimatedOpacity>(
      find.byKey(const Key('reader-top-opacity')),
    );
    expect(opacity.opacity, 0);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('PDF reader restores saved pdf: progress as initial page', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final repository = _FakeLibraryRepository(BookFormat.pdf)
      ..progress = ReadingProgress(
        bookId: 'book-1',
        location: 'pdf:12',
        percent: 0.3,
        chapterIndex: 1,
        updatedAt: DateTime.utc(2026, 2, 1),
      );
    final engine = FakePdfEngineController();
    await tester.pumpWidget(_wrap(repository, engine));
    await tester.pump();
    await tester.pump();
    expect(engine.initialPage, 12);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('PDF reader cfi param opens the bookmark page', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final repository = _FakeLibraryRepository(BookFormat.pdf);
    final engine = FakePdfEngineController();
    await tester.pumpWidget(
      _wrap(repository, engine, null, 'pdf:9;0.1,0.2,0.3,0.05'),
    );
    await tester.pump();
    await tester.pump();
    expect(engine.initialPage, 9);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('quick page bookmark toggles create and delete', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final repository = _FakeLibraryRepository(BookFormat.pdf);
    final engine = FakePdfEngineController();
    final bookmarkRepository = FakeBookmarkRepository();
    await tester.pumpWidget(_wrap(repository, engine, bookmarkRepository));
    await tester.pump();
    await tester.pump();

    engine.emitReady(
      const PdfReadyEvent(
        title: 't',
        pageCount: 40,
        outline: [PdfOutlineItem(title: 'Введение', page: 1, depth: 0)],
        hasTextLayer: true,
      ),
    );
    engine.emitRelocate(
      const PdfRelocateEvent(
        page: 4,
        pageCount: 40,
        chapterIndex: 0,
        chapterTitle: 'Введение',
      ),
    );
    await tester.pump();
    await tester.pump();

    await tester.tap(find.byKey(const Key('reader-quick-bookmark')));
    await tester.pump();
    await tester.pump();
    expect(bookmarkRepository.bookmarks, hasLength(1));
    final created = bookmarkRepository.bookmarks.first;
    expect(created.location, 'pdf:4');
    expect(created.quoteText, isNull);
    expect(created.page, 4);
    expect(created.chapterTitle, 'Введение');

    await tester.pump(const Duration(seconds: 5));
    await tester.tap(find.byKey(const Key('reader-quick-bookmark')));
    await tester.pump();
    await tester.pump();
    expect(bookmarkRepository.bookmarks, isEmpty);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('selection pill saves fragment bookmark with rects', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final repository = _FakeLibraryRepository(BookFormat.pdf);
    final engine = FakePdfEngineController();
    final bookmarkRepository = FakeBookmarkRepository();
    await tester.pumpWidget(_wrap(repository, engine, bookmarkRepository));
    await tester.pump();
    await tester.pump();

    engine.emitReady(
      const PdfReadyEvent(
        title: 't',
        pageCount: 40,
        outline: [PdfOutlineItem(title: 'Введение', page: 1, depth: 0)],
        hasTextLayer: true,
      ),
    );
    engine.emitRelocate(
      const PdfRelocateEvent(
        page: 3,
        pageCount: 40,
        chapterIndex: 0,
        chapterTitle: 'Введение',
      ),
    );
    await tester.pump();
    await tester.pump();

    engine.emitSelection(
      const PdfSelectionInfo(
        text: 'тихая вода у камня',
        page: 3,
        rects: [PdfNormRect(x: 0.1, y: 0.2, width: 0.5, height: 0.05)],
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const Key('selection-pill')), findsOneWidget);

    await tester.tap(find.byKey(const Key('selection-pill')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(engine.clearSelectionCalls, 1);
    expect(find.text('тихая вода у камня'), findsWidgets);
    engine.emitSelection(null);
    await tester.pump();
    expect(find.text('тихая вода у камня'), findsWidgets);

    // Creation exposes the same color picker as editing; choose green before save.
    expect(find.text('Цвет выделения'), findsOneWidget);
    await tester.tap(find.byKey(const Key('bookmark-color-green')));
    await tester.pump();

    await tester.tap(find.text('Сохранить'));
    await tester.pump();
    await tester.pump();

    expect(bookmarkRepository.bookmarks, hasLength(1));
    final saved = bookmarkRepository.bookmarks.first;
    expect(saved.location, 'pdf:3;0.1000,0.2000,0.5000,0.0500');
    expect(saved.quoteText, 'тихая вода у камня');
    expect(saved.page, 3);
    expect(saved.title, 'тихая вода у камня');
    expect(saved.colorOrNull, '#7A958F');
    expect(engine.clearSelectionCalls, greaterThan(0));
    // highlight pushed back to the engine
    expect(engine.highlights.any((h) => h.id == saved.id), isTrue);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('outline sheet lists items and jumps; empty state shows', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final repository = _FakeLibraryRepository(BookFormat.pdf);
    final engine = FakePdfEngineController();
    await tester.pumpWidget(_wrap(repository, engine));
    await tester.pump();
    await tester.pump();

    engine.emitReady(
      const PdfReadyEvent(
        title: 't',
        pageCount: 40,
        outline: [
          PdfOutlineItem(title: 'Введение', page: 1, depth: 0),
          PdfOutlineItem(title: 'Развитие', page: 12, depth: 0),
        ],
        hasTextLayer: true,
      ),
    );
    engine.emitRelocate(
      const PdfRelocateEvent(
        page: 2,
        pageCount: 40,
        chapterIndex: 0,
        chapterTitle: 'Введение',
      ),
    );
    await tester.pump();
    await tester.pump();

    await tester.tap(find.byKey(const Key('reader-toc-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Развитие'), findsOneWidget);

    await tester.tap(find.text('Развитие'));
    await tester.pump();
    await tester.pump();
    expect(engine.requestedPages, contains(12));
    expect(find.text('Развитие'), findsNothing);

    // empty outline -> empty state
    engine.outlineOverride = const [];
    await tester.pumpWidget(const SizedBox());
    final repository2 = _FakeLibraryRepository(BookFormat.pdf);
    final engine2 = FakePdfEngineController();
    await tester.pumpWidget(_wrap(repository2, engine2));
    await tester.pump();
    await tester.pump();
    engine2.emitReady(
      const PdfReadyEvent(
        title: 't',
        pageCount: 40,
        outline: [],
        hasTextLayer: true,
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.tap(find.byKey(const Key('reader-toc-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('В этом PDF нет оглавления'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('scan without text layer shows one-time toast', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final repository = _FakeLibraryRepository(BookFormat.pdf);
    final engine = FakePdfEngineController();
    await tester.pumpWidget(_wrap(repository, engine));
    await tester.pump();
    await tester.pump();

    engine.emitReady(
      const PdfReadyEvent(
        title: 't',
        pageCount: 40,
        outline: [],
        hasTextLayer: false,
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(
      find.text('Это скан без текстового слоя — поиск выполняется через OCR'),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('Вид sheet for PDF shows only theme controls', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final repository = _FakeLibraryRepository(BookFormat.pdf);
    final engine = FakePdfEngineController();
    await tester.pumpWidget(_wrap(repository, engine));
    await tester.pump();
    await tester.pump();
    engine.emitReady(
      const PdfReadyEvent(
        title: 't',
        pageCount: 40,
        outline: [],
        hasTextLayer: true,
      ),
    );
    await tester.pump();
    await tester.pump();

    await tester.tap(find.byKey(const Key('reader-view-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // theme swatches present, no font-size/line-height controls
    expect(find.byKey(const Key('reader-theme-dark')), findsOneWidget);
    expect(find.byType(Slider), findsOneWidget); // only progress slider
    expect(find.text('Свободно'), findsNothing);

    await tester.tap(find.byKey(const Key('reader-theme-dark')));
    await tester.pump();
    await tester.pump();
    expect(engine.appliedTheme, ReaderThemeKind.dark);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('bookmarks sheet jumps to pdf page', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final repository = _FakeLibraryRepository(BookFormat.pdf);
    final engine = FakePdfEngineController();
    final bookmarkRepository = FakeBookmarkRepository();
    bookmarkRepository.bookmarks.add(
      Bookmark(
        id: 'bm-1',
        bookId: 'book-1',
        chapterIndex: 0,
        location: 'pdf:8;0.1,0.2,0.3,0.05',
        color: '#D9A9A6',
        createdAt: DateTime.utc(2026, 1, 1),
        updatedAt: DateTime.utc(2026, 1, 1),
        quoteText: 'фраза',
        title: 'Закладка восьмая',
        page: 8,
      ),
    );
    await tester.pumpWidget(_wrap(repository, engine, bookmarkRepository));
    await tester.pump();
    await tester.pump();
    engine.emitReady(
      const PdfReadyEvent(
        title: 't',
        pageCount: 40,
        outline: [],
        hasTextLayer: true,
      ),
    );
    await tester.pump();
    await tester.pump();
    // highlights pushed for fragment bookmark
    await tester.pump();
    expect(
      engine.highlights.any((h) => h.id == 'bm-1' && h.location.page == 8),
      isTrue,
    );

    await tester.tap(find.byKey(const Key('reader-bookmarks-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Закладка восьмая'), findsOneWidget);
    await tester.tap(find.text('Закладка восьмая'));
    await tester.pump();
    await tester.pump();
    expect(engine.requestedPages, contains(8));

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('PDF search: results, jump, scan hint', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final repository = _FakeLibraryRepository(BookFormat.pdf);
    final engine = FakePdfEngineController();
    await tester.pumpWidget(_wrap(repository, engine));
    await tester.pump();
    await tester.pump();
    engine.emitReady(
      const PdfReadyEvent(
        title: 't',
        pageCount: 40,
        outline: [],
        hasTextLayer: true,
      ),
    );
    await tester.pump();
    await tester.pump();

    await tester.tap(find.byKey(const Key('reader-search-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.enterText(find.byKey(const Key('search-field')), 'вода');
    await tester.pump(const Duration(milliseconds: 400));
    expect(engine.searchQueries, ['вода']);

    engine.emitSearchBatch([
      const PdfSearchItem(page: 7, pre: '…у ', match: 'вода', post: ' камня…'),
    ]);
    engine.emitSearchDone();
    await tester.pump();
    expect(find.text('стр. 7'), findsWidgets);

    await tester.tap(find.byKey(const Key('search-result-0')));
    await tester.pump();
    await tester.pump();
    expect(engine.searchJumps, [(7, 'вода')]);
    expect(find.byKey(const Key('search-return-bar')), findsOneWidget);

    await tester.tap(find.byKey(const Key('search-back-to-origin')));
    await tester.pump();
    expect(engine.clearSearchHighlightCalls, 1);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();

    // scan: hint instead of search
    final repository2 = _FakeLibraryRepository(BookFormat.pdf);
    final engine2 = FakePdfEngineController();
    await tester.pumpWidget(_wrap(repository2, engine2));
    await tester.pump();
    await tester.pump();
    engine2.emitReady(
      const PdfReadyEvent(
        title: 't',
        pageCount: 40,
        outline: [],
        hasTextLayer: false,
      ),
    );
    await tester.pump();
    await tester.pump();
    // drain the scan toast in small steps so timers+animations complete
    for (var i = 0; i < 7; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.tap(find.byKey(const Key('reader-search-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('search-field')), findsOneWidget);
    expect(
      find.text('Это скан: поиск выполняется через OCR и может занять больше времени'),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });
}

Widget _wrap(
  _FakeLibraryRepository repository,
  FakePdfEngineController engine, [
  FakeBookmarkRepository? bookmarkRepository,
  String? initialCfi,
  bool dispatcher = false,
]) {
  return ProviderScope(
    overrides: [
      libraryBootstrapProvider.overrideWith((ref) async {}),
      libraryRepositoryProvider.overrideWithValue(repository),
      bookmarkRepositoryProvider.overrideWithValue(
        bookmarkRepository ?? FakeBookmarkRepository(),
      ),
      pdfEngineFactoryProvider.overrideWithValue(() => engine),
      readerEngineFactoryProvider.overrideWithValue(
        FakeReaderEngineController.new,
      ),
      readerBookSourceProvider.overrideWith(
        (ref, bookId) async => const ReaderBookSource(filePath: 'fake'),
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
      home: dispatcher
          ? const ReaderFormatDispatcher(bookId: 'book-1')
          : PdfReaderScreen(bookId: 'book-1', initialCfi: initialCfi),
    ),
  );
}

class _FakeLibraryRepository implements LibraryRepository {
  _FakeLibraryRepository(this.format);

  final BookFormat format;
  final openedBooks = <String>[];
  final savedProgress = <ReadingProgress>[];
  final upsertedBooks = <Book>[];
  ReadingProgress? progress;

  Book get book => Book(
    id: 'book-1',
    contentHash: 'hash-1',
    title: 'Собрание страниц',
    author: 'Автор',
    format: format,
    filePath: 'demo.pdf',
    addedAt: DateTime.utc(2026, 1, 1),
    isFavorite: false,
    rating: 0,
    totalLocations: 10,
    updatedAt: DateTime.utc(2026, 1, 1),
  );

  @override
  Stream<List<Book>> watchBooks() => Stream.value([book]);

  @override
  Stream<List<Book>> watchFavoriteBooks() => Stream.value(const []);

  @override
  Stream<List<Book>> watchRecentBooks({int limit = 8}) => Stream.value([book]);

  @override
  Stream<List<Book>> watchTrashedBooks() => Stream.value(const []);

  @override
  Stream<Book?> watchBook(String bookId) => Stream.value(book);

  @override
  Future<Book?> getBookByContentHash(String contentHash) async => null;

  @override
  Stream<List<ReadingProgress>> watchReadingProgress() =>
      Stream.value(const []);

  @override
  Future<ReadingProgress?> getReadingProgress(String bookId) async => progress;

  @override
  Future<void> upsertBook(Book book) async {
    upsertedBooks.add(book);
  }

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
  Future<void> markOpened(String bookId, DateTime openedAt) async {
    openedBooks.add(bookId);
  }

  @override
  Future<void> softDeleteBook(String bookId) async {}

  @override
  Future<void> restoreBook(String bookId) async {}

  @override
  Future<void> deleteBookForever(String bookId) async {}

  @override
  Future<void> upsertProgress(ReadingProgress progress) async {
    savedProgress.add(progress);
  }
}

class FakePdfEngineController implements PdfEngineController {
  final _relocations = StreamController<PdfRelocateEvent>.broadcast();
  final _readyEvents = StreamController<PdfReadyEvent>.broadcast();
  final _errors = StreamController<PdfEngineException>.broadcast();
  final _centerTaps = StreamController<void>.broadcast();
  final _selections = StreamController<PdfSelectionInfo?>.broadcast();
  final _highlightTaps = StreamController<String>.broadcast();

  String? openedPath;
  int? initialPage;
  List<PdfOutlineItem> outlineOverride = const [
    PdfOutlineItem(title: 'x', page: 1, depth: 0),
  ];
  final requestedPages = <int>[];
  final requestedFractions = <double>[];
  int clearSelectionCalls = 0;
  List<PdfHighlight> highlights = const [];
  ReaderThemeKind appliedTheme = ReaderThemeKind.light;
  String? appliedAppThemeId;

  void emitRelocate(PdfRelocateEvent event) => _relocations.add(event);
  void emitReady(PdfReadyEvent event) => _readyEvents.add(event);
  void emitCenterTap() => _centerTaps.add(null);
  void emitSelection(PdfSelectionInfo? info) => _selections.add(info);
  void emitHighlightTap(String id) => _highlightTaps.add(id);

  @override
  Stream<PdfRelocateEvent> get relocations => _relocations.stream;

  @override
  Stream<PdfReadyEvent> get readyEvents => _readyEvents.stream;

  @override
  Stream<PdfEngineException> get errors => _errors.stream;

  @override
  Stream<void> get centerTaps => _centerTaps.stream;

  @override
  Stream<PdfSelectionInfo?> get selections => _selections.stream;

  @override
  Stream<String> get highlightTaps => _highlightTaps.stream;

  @override
  Future<void> openBook(String filePath, {int initialPage = 1}) async {
    openedPath = filePath;
    this.initialPage = initialPage;
  }

  @override
  Future<void> applyThemeKind(
    ReaderThemeKind kind, {
    String? appThemeId,
  }) async {
    appliedTheme = kind;
    appliedAppThemeId = appThemeId;
  }

  @override
  Future<void> goToPage(int page) async {
    requestedPages.add(page);
  }

  @override
  Future<void> goToFraction(double fraction) async {
    requestedFractions.add(fraction);
  }

  @override
  Future<void> next() async {}

  @override
  Future<void> prev() async {}

  @override
  Future<void> setHighlights(List<PdfHighlight> items) async {
    highlights = items;
  }

  @override
  Future<void> flashHighlight(String bookmarkId) async {}

  @override
  Future<void> clearSelection() async {
    clearSelectionCalls++;
  }

  @override
  Widget buildView(BuildContext context) => const SizedBox.expand();

  final _searchResultsCtl = StreamController<List<PdfSearchItem>>.broadcast();
  final _searchDoneCtl = StreamController<bool>.broadcast();
  final searchQueries = <String>[];
  int cancelSearchCalls = 0;
  final searchJumps = <(int, String)>[];
  int clearSearchHighlightCalls = 0;

  void emitSearchBatch(List<PdfSearchItem> batch) =>
      _searchResultsCtl.add(batch);
  void emitSearchDone({bool capped = false}) => _searchDoneCtl.add(capped);

  @override
  Stream<List<PdfSearchItem>> get searchResults => _searchResultsCtl.stream;

  @override
  Stream<bool> get searchDoneEvents => _searchDoneCtl.stream;

  @override
  Future<void> startSearch(String query) async {
    searchQueries.add(query);
  }

  @override
  Future<void> cancelSearch() async {
    cancelSearchCalls++;
  }

  @override
  Future<void> goToSearchResult(int page, String match) async {
    searchJumps.add((page, match));
  }

  @override
  Future<void> clearSearchHighlight() async {
    clearSearchHighlightCalls++;
  }

  @override
  void dispose() {}
}
