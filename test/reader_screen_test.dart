import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/application/library/library_providers.dart';
import 'package:mood/application/reader/reader_engine.dart';
import 'package:mood/application/reader/reader_providers.dart';
import 'package:mood/domain/entities/book.dart';
import 'package:mood/domain/entities/bookmark.dart';
import 'package:mood/domain/entities/reading_progress.dart';
import 'package:mood/domain/repositories/bookmark_repository.dart';
import 'package:mood/domain/entities/reader_settings.dart';
import 'package:mood/domain/repositories/library_repository.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/screens/reader/reader_screen.dart';
import 'package:mood/presentation/screens/reader/reader_sheets.dart';
import 'package:mood/presentation/theme/mood_theme_factory.dart';
import 'package:mood/presentation/theme/reader_theme_tokens.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('reader opens book, shows chapter and pages, toggles bars', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final engine = FakeReaderEngineController();
    final repository = _FakeLibraryRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          libraryBootstrapProvider.overrideWith((ref) async {}),
          libraryRepositoryProvider.overrideWithValue(repository),
          bookmarkRepositoryProvider.overrideWithValue(
            FakeBookmarkRepository(),
          ),
          readerEngineFactoryProvider.overrideWithValue(() => engine),
          readerBookSourceProvider.overrideWith(
            (ref, bookId) async => const ReaderBookSource(filePath: 'fake'),
          ),
        ],
        child: MaterialApp(
          theme: MoodThemeFactory.resolve(
            themeId: 'ice',
            brightness: Brightness.light,
          ),
          localizationsDelegates: <LocalizationsDelegate<dynamic>>[
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: const ReaderScreen(bookId: 'book-1'),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(engine.openedSource, isNotNull);
    expect(repository.openedBooks, contains('book-1'));

    engine.emitReady(
      const ReaderReadyEvent(
        title: 'Шёпот бумажных домов',
        author: 'Мария Лебедева',
        sectionCount: 12,
        toc: [],
      ),
    );
    engine.emitRelocate(
      const ReaderRelocateEvent(
        cfi: 'epubcfi(/6/4!/2)',
        fraction: 0.05,
        chapterIndex: 1,
        chapterCount: 12,
        chapterTitle: 'Глава вторая',
        page: 5,
        totalPages: 100,
        chapterPage: 2,
        chapterTotalPages: 8,
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Глава 2 · Глава вторая'), findsOneWidget);
    expect(find.text('Стр. 5 из 100'), findsOneWidget);
    expect(find.textContaining('в главе'), findsNothing);
    expect(
      tester.widget<Scaffold>(find.byType(Scaffold)).resizeToAvoidBottomInset,
      isFalse,
    );

    AnimatedOpacity topBarOpacity() {
      return tester.widget<AnimatedOpacity>(
        find.byKey(const Key('reader-top-opacity')),
      );
    }

    expect(topBarOpacity().opacity, 1);

    engine.emitCenterTap();
    await tester.pump();
    await tester.pump();
    expect(topBarOpacity().opacity, 0);

    engine.emitCenterTap();
    await tester.pump();
    await tester.pump();
    expect(topBarOpacity().opacity, 1);

    // progress is saved debounced
    await tester.pump(const Duration(milliseconds: 800));
    expect(repository.savedProgress, isNotEmpty);
    expect(repository.savedProgress.last.location, 'epubcfi(/6/4!/2)');
    expect(repository.savedProgress.last.chapterIndex, 1);
    expect(repository.upsertedBooks, hasLength(1));
    expect(repository.upsertedBooks.single.totalLocations, 100);

    // newer relocation updates the page counter and keeps a single debounce
    engine.emitRelocate(
      const ReaderRelocateEvent(
        cfi: 'epubcfi(/6/6!/2)',
        fraction: 0.08,
        chapterIndex: 2,
        chapterCount: 12,
        chapterTitle: 'Глава третья',
        page: 9,
        totalPages: 100,
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('Стр. 9 из 100'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(repository.savedProgress.last.location, 'epubcfi(/6/6!/2)');
  });

  testWidgets('reader shows error state when the book fails to open', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final engine = FakeReaderEngineController();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          libraryBootstrapProvider.overrideWith((ref) async {}),
          libraryRepositoryProvider.overrideWithValue(_FakeLibraryRepository()),
          bookmarkRepositoryProvider.overrideWithValue(
            FakeBookmarkRepository(),
          ),
          readerEngineFactoryProvider.overrideWithValue(() => engine),
          readerBookSourceProvider.overrideWith(
            (ref, bookId) async => const ReaderBookSource(filePath: 'fake'),
          ),
        ],
        child: MaterialApp(
          theme: MoodThemeFactory.resolve(
            themeId: 'ice',
            brightness: Brightness.light,
          ),
          localizationsDelegates: <LocalizationsDelegate<dynamic>>[
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: const ReaderScreen(bookId: 'book-1'),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    engine.emitError(const ReaderEngineException('corrupted'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Не удалось открыть книгу'), findsOneWidget);
  });
  Future<FakeReaderEngineController> pumpReader(
    WidgetTester tester, {
    _FakeLibraryRepository? repository,
    FakeBookmarkRepository? bookmarkRepository,
  }) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final engine = FakeReaderEngineController();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          libraryBootstrapProvider.overrideWith((ref) async {}),
          libraryRepositoryProvider.overrideWithValue(
            repository ?? _FakeLibraryRepository(),
          ),
          bookmarkRepositoryProvider.overrideWithValue(
            bookmarkRepository ?? FakeBookmarkRepository(),
          ),
          readerEngineFactoryProvider.overrideWithValue(() => engine),
          readerBookSourceProvider.overrideWith(
            (ref, bookId) async => const ReaderBookSource(filePath: 'fake'),
          ),
        ],
        child: MaterialApp(
          theme: MoodThemeFactory.resolve(
            themeId: 'ice',
            brightness: Brightness.light,
          ),
          localizationsDelegates: <LocalizationsDelegate<dynamic>>[
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: const ReaderScreen(bookId: 'book-1'),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    return engine;
  }

  void emitBook(FakeReaderEngineController engine) {
    engine.emitReady(
      const ReaderReadyEvent(
        title: 'Шёпот бумажных домов',
        author: 'Мария Лебедева',
        sectionCount: 3,
        toc: [
          ReaderTocItem(
            id: 0,
            label: 'Глава первая',
            href: 'ch1.xhtml',
            depth: 0,
          ),
          ReaderTocItem(
            id: 1,
            label: 'Глава вторая',
            href: 'ch2.xhtml',
            depth: 0,
          ),
          ReaderTocItem(
            id: 2,
            label: 'Глава третья',
            href: 'ch3.xhtml',
            depth: 1,
          ),
        ],
      ),
    );
    engine.emitRelocate(
      const ReaderRelocateEvent(
        cfi: 'epubcfi(/6/4!/2)',
        fraction: 0.3,
        chapterIndex: 1,
        chapterCount: 3,
        chapterTitle: 'Глава вторая',
        tocItemId: 1,
        page: 30,
        totalPages: 100,
      ),
    );
  }

  testWidgets('bottom bar shows four action buttons', (tester) async {
    await pumpReader(tester);
    final topSurface = tester.widget<Container>(
      find.byKey(const Key('reader-top-surface')),
    );
    final topDecoration = topSurface.decoration! as BoxDecoration;
    final chromeTokens = ReaderThemeTokens.forKind(ReaderThemeKind.light, appThemeId: 'ice');
    expect(topDecoration.color, chromeTokens.surface);
    expect(topDecoration.border?.bottom.color, chromeTokens.border);
    expect(find.byKey(const Key('reader-toc-button')), findsOneWidget);
    expect(find.byKey(const Key('reader-view-button')), findsOneWidget);
    expect(find.byKey(const Key('reader-search-button')), findsOneWidget);
    expect(find.byKey(const Key('reader-bookmarks-button')), findsOneWidget);
  });

  testWidgets('toc sheet lists items, highlights current, navigates on tap', (
    tester,
  ) async {
    final engine = await pumpReader(tester);
    emitBook(engine);
    await tester.pump();
    await tester.pump();

    await tester.tap(find.byKey(const Key('reader-toc-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byKey(const Key('reader-toc-row-0')), findsOneWidget);
    expect(find.byKey(const Key('reader-toc-row-1')), findsOneWidget);
    expect(find.byKey(const Key('reader-toc-row-2')), findsOneWidget);
    expect(find.text('Глава третья'), findsOneWidget);

    final chapterText = tester.widget<Text>(find.text('Глава вторая'));
    final nestedText = tester.widget<Text>(find.text('Глава третья'));
    expect(chapterText.style?.fontFamily, 'Literata');
    expect(chapterText.style?.fontWeight, FontWeight.w600);
    expect(nestedText.style?.fontFamily, 'Inter');
    expect(nestedText.style?.fontSize, 14);
    expect(find.text('3'), findsNothing);

    Material rowMaterial(int index) {
      return tester.widget<Material>(
        find
            .ancestor(
              of: find.byKey(Key('reader-toc-row-$index')),
              matching: find.byType(Material),
            )
            .first,
      );
    }

    expect(rowMaterial(1).color, isNot(rowMaterial(0).color));
    expect(
      rowMaterial(0).color,
      ReaderThemeTokens.forKind(ReaderThemeKind.light, appThemeId: 'ice').surface,
    );

    await tester.tap(find.byKey(const Key('reader-toc-row-2')));
    await tester.pump();
    await tester.pump();

    expect(engine.requestedHrefs, ['ch3.xhtml']);
    expect(find.byKey(const Key('reader-toc-row-0')), findsNothing);
  });

  testWidgets('toc sheet resolves duplicate nested labels to exactly one row', (
    tester,
  ) async {
    const items = [
      ReaderTocItem(
        id: 0,
        label: 'Повторяющаяся глава',
        href: 'ch1.xhtml',
        depth: 0,
      ),
      ReaderTocItem(
        id: 1,
        label: 'Повторяющаяся глава',
        href: 'ch1.xhtml#section-2',
        depth: 1,
      ),
      ReaderTocItem(id: 2, label: 'Другая глава', href: 'ch2.xhtml', depth: 0),
    ];
    await tester.pumpWidget(
      MaterialApp(
        theme: MoodThemeFactory.resolve(
          themeId: 'ice',
          brightness: Brightness.light,
        ),
        localizationsDelegates: <LocalizationsDelegate<dynamic>>[
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: TocSheetContent(
            items: items,
            currentChapterIndex: 0,
            currentChapterTitle: 'Повторяющаяся глава',
            currentTocItemId: 1,
            tokens: ReaderThemeTokens.forKind(ReaderThemeKind.light, appThemeId: 'ice'),
            onItemTap: (_) {},
          ),
        ),
      ),
    );
    await tester.pump();

    Color? rowColor(int index) {
      return tester
          .widget<Material>(
            find
                .ancestor(
                  of: find.byKey(Key('reader-toc-row-$index')),
                  matching: find.byType(Material),
                )
                .first,
          )
          .color;
    }

    final selectedColor = ReaderThemeTokens.forKind(ReaderThemeKind.light, appThemeId: 'ice').primary.withValues(
      alpha: 0.08,
    );
    expect(rowColor(0), ReaderThemeTokens.forKind(ReaderThemeKind.light, appThemeId: 'ice').surface);
    expect(rowColor(1), selectedColor);
    expect(rowColor(2), ReaderThemeTokens.forKind(ReaderThemeKind.light, appThemeId: 'ice').surface);
  });

  testWidgets('view sheet updates settings live and closes on scrim tap', (
    tester,
  ) async {
    final engine = await pumpReader(tester);
    emitBook(engine);
    await tester.pump();
    await tester.pump();

    await tester.tap(find.byKey(const Key('reader-view-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Оформление'), findsOneWidget);

    await tester.drag(
      find.byKey(const Key('reader-font-size-slider')),
      const Offset(80, 0),
    );
    await tester.pump();
    await tester.pump();
    expect(engine.appliedSettings, isNotNull);
    expect(engine.appliedSettings!.fontSize, isNot(18));

    await tester.tap(find.byKey(const Key('reader-font-family-inter')));
    await tester.pump();
    await tester.pump();
    expect(engine.appliedSettings!.fontFamily, ReaderFontFamily.inter);

    await tester.tap(find.byKey(const Key('reader-theme-dark')));
    await tester.pump();
    await tester.pump();
    expect(engine.appliedSettings!.themeKind, ReaderThemeKind.dark);
    // The reading theme is unified: canvas and surrounding reader chrome both
    // switch to the selected reader palette.
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, ReaderThemeTokens.forKind(ReaderThemeKind.dark, appThemeId: 'ice').background);

    await tester.tap(find.byKey(const Key('reader-line-height-loose')));
    await tester.pump();
    await tester.pump();
    expect(engine.appliedSettings!.lineHeight, ReaderLineHeight.loose);

    await tester.tapAt(const Offset(400, 60));
    await tester.pump();
    await tester.pump();
    expect(find.text('Оформление'), findsNothing);
  });

  testWidgets('progress slider drag end calls goToFraction', (tester) async {
    final engine = await pumpReader(tester);
    emitBook(engine);
    await tester.pump();
    await tester.pump();

    await tester.drag(
      find.byKey(const Key('reader-progress-slider')),
      const Offset(120, 0),
    );
    await tester.pump();
    await tester.pump();

    expect(engine.requestedFractions, isNotEmpty);
    expect(engine.requestedFractions.last, greaterThan(0.3));
  });

  testWidgets('search: sheet, debounce, results, jump and back-to-origin', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final engine = await pumpReader(tester);
    emitBook(engine);
    await tester.pump();
    await tester.pump();

    await tester.tap(find.byKey(const Key('reader-search-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('search-field')), findsOneWidget);

    // one char — below the minimum, no search starts
    await tester.enterText(find.byKey(const Key('search-field')), 'г');
    await tester.pump(const Duration(milliseconds: 400));
    expect(engine.searchQueries, isEmpty);
    expect(find.text('Введите минимум 2 символа'), findsOneWidget);

    // two chars — debounced search fires once
    await tester.enterText(find.byKey(const Key('search-field')), 'гл');
    await tester.pump(const Duration(milliseconds: 400));
    expect(engine.searchQueries, ['гл']);

    // results stream in with highlighted match and chapter title
    engine.emitSearchBatch(
      const ReaderSearchResultBatch(
        sectionIndex: 1,
        chapterTitle: 'Глава вторая',
        items: [
          ReaderSearchItem(
            cfi: 'epubcfi(/6/4!/4/2,/1:5,/1:7)',
            pre: '…тихо в ',
            match: 'гл',
            post: 'уше сада…',
          ),
        ],
      ),
    );
    engine.emitSearchDone(const ReaderSearchDone(count: 1, capped: false));
    await tester.pump();
    expect(find.text('Глава вторая'), findsWidgets);

    // jump: navigates, sheet closes, return bar appears
    await tester.tap(find.byKey(const Key('search-result-0')));
    await tester.pump();
    await tester.pump();
    expect(engine.searchResultCfiJumps, ['epubcfi(/6/4!/4/2,/1:5,/1:7)']);
    expect(find.byKey(const Key('search-return-bar')), findsOneWidget);

    // back-to-origin returns to the page and clears the highlight
    await tester.tap(find.byKey(const Key('search-back-to-origin')));
    await tester.pump();
    await tester.pump();
    expect(engine.goToCfiCalls, isNotEmpty);
    expect(engine.clearSearchHighlightCalls, 1);
    expect(find.byKey(const Key('search-return-bar')), findsNothing);

    // empty state after a done event with no results
    await tester.tap(find.byKey(const Key('reader-search-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(find.byKey(const Key('search-field')), 'zz');
    await tester.pump(const Duration(milliseconds: 400));
    engine.emitSearchDone(const ReaderSearchDone(count: 0, capped: false));
    await tester.pump();
    expect(find.text('Ничего не найдено'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  Bookmark makeBookmark({
    String id = 'bm-1',
    String location = 'epubcfi(/6/4!/4/2,/1:0,/1:20)',
    String? quoteText = 'Выделенный фрагмент',
    int chapterIndex = 1,
    String? title = 'Закладка одна',
    int? page = 30,
    String? color = '#D9A9A6',
  }) {
    final now = DateTime.utc(2026, 1, 1);
    return Bookmark(
      id: id,
      bookId: 'book-1',
      chapterIndex: chapterIndex,
      location: location,
      color: color,
      createdAt: now,
      updatedAt: now,
      quoteText: quoteText,
      title: title,
      page: page,
    );
  }

  testWidgets('selection pill opens editor and save creates bookmark', (
    tester,
  ) async {
    final repository = FakeBookmarkRepository();
    final engine = await pumpReader(tester, bookmarkRepository: repository);
    emitBook(engine);
    await tester.pump();
    await tester.pump();

    engine.emitSelection(
      const ReaderSelection(
        cfi: 'epubcfi(/6/4!/4/2,/1:0,/1:20)',
        text: 'Выделенный фрагмент',
        chapterIndex: 1,
        chapterTitle: 'Глава вторая — точный подраздел',
        tocItemId: 1,
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.byKey(const Key('selection-pill')), findsOneWidget);

    await tester.tap(find.byKey(const Key('selection-pill')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Новая закладка'), findsOneWidget);
    expect(find.text('Выделенный фрагмент'), findsWidgets);
    expect(engine.selectionClearedByDart, isTrue);

    // Opening the sheet commonly collapses the browser selection. The editor
    // must keep the snapshot captured by the pill instead of dropping quote,
    // CFI and chapter metadata on the floor.
    engine.emitSelection(null);
    await tester.pump();
    expect(find.text('Выделенный фрагмент'), findsWidgets);

    expect(find.text('Цвет выделения'), findsOneWidget);
    await tester.tap(find.byKey(const Key('bookmark-color-copper')));
    await tester.pump();

    await tester.tap(find.byKey(const Key('bookmark-editor-save')));
    await tester.pump();
    await tester.pump();

    expect(repository.bookmarks, hasLength(1));
    final bookmark = repository.bookmarks.first;
    expect(bookmark.location, 'epubcfi(/6/4!/4/2,/1:0,/1:20)');
    expect(bookmark.quoteText, 'Выделенный фрагмент');
    expect(bookmark.chapterIndex, 1);
    expect(bookmark.chapterTitle, 'Глава вторая — точный подраздел');
    expect(bookmark.title, isNotEmpty);
    expect(bookmark.colorOrNull, '#A75F37');
    expect(bookmark.usesClassicColor, isFalse);
    expect(engine.selectionClearedByDart, isTrue);
    expect(find.text('Закладка сохранена'), findsOneWidget);

    await tester.pump();
    expect(engine.lastHighlights, hasLength(1));
    expect(engine.lastHighlights.first.cfi, bookmark.location);
    expect(engine.lastHighlights.first.color, '#A75F37');
  });

  testWidgets('pill uses the latched selection after the DOM selection drops', (
    tester,
  ) async {
    final repository = FakeBookmarkRepository();
    final engine = await pumpReader(tester, bookmarkRepository: repository);
    emitBook(engine);
    await tester.pump();
    await tester.pump();

    engine.emitSelection(
      const ReaderSelection(
        cfi: 'epubcfi(/6/4!/4/2,/1:0,/1:20)',
        text: 'Фрагмент',
        chapterIndex: 1,
      ),
    );
    await tester.pump();
    engine.emitSelection(null);
    await tester.pump();

    // The pill is deliberately latched: Android/WebView can collapse the DOM
    // selection as part of the same tap that activates the pill. That collapse
    // must not destroy the only copy of the quote the user asked to save.
    expect(find.byKey(const Key('selection-pill')), findsOneWidget);

    await tester.tap(find.byKey(const Key('selection-pill')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Новая закладка'), findsOneWidget);
    expect(find.text('Фрагмент'), findsWidgets);

    await tester.tap(find.byKey(const Key('bookmark-editor-save')));
    await tester.pump();
    await tester.pump();

    expect(repository.bookmarks, hasLength(1));
    expect(repository.bookmarks.single.quoteText, 'Фрагмент');
    expect(
      repository.bookmarks.single.location,
      'epubcfi(/6/4!/4/2,/1:0,/1:20)',
    );
  });

  testWidgets('quick page bookmark toggles create and delete', (tester) async {
    final repository = FakeBookmarkRepository();
    final engine = await pumpReader(tester, bookmarkRepository: repository);
    emitBook(engine);
    await tester.pump();
    await tester.pump();

    await tester.tap(find.byKey(const Key('reader-quick-bookmark')));
    await tester.pump();
    await tester.pump();

    expect(repository.bookmarks, hasLength(1));
    final created = repository.bookmarks.first;
    expect(created.quoteText, isNull);
    expect(created.location, 'epubcfi(/6/4!/2)');
    expect(created.page, 30);
    expect(created.colorOrNull, isNull);
    expect(find.text('Страница добавлена в закладки'), findsOneWidget);

    await tester.tap(find.byKey(const Key('reader-quick-bookmark')));
    await tester.pump();
    await tester.pump();

    expect(repository.bookmarks, isEmpty);
    expect(find.text('Закладка страницы удалена'), findsOneWidget);
  });

  testWidgets('ready event replays current bookmark highlights', (
    tester,
  ) async {
    final repository = FakeBookmarkRepository();
    repository.bookmarks.add(makeBookmark());
    final engine = await pumpReader(tester, bookmarkRepository: repository);
    await tester.pump();
    await tester.pump();
    final callsBeforeReady = engine.setHighlightsCallCount;

    engine.emitReady(
      const ReaderReadyEvent(
        title: 'Шёпот бумажных домов',
        author: 'Мария Лебедева',
        sectionCount: 3,
        toc: [],
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(engine.setHighlightsCallCount, greaterThan(callsBeforeReady));
    expect(engine.lastHighlights.single.id, 'bm-1');
  });

  testWidgets('bookmarks sheet lists, jumps, edits and deletes', (
    tester,
  ) async {
    final repository = FakeBookmarkRepository();
    repository.bookmarks.add(makeBookmark());
    final engine = await pumpReader(tester, bookmarkRepository: repository);
    emitBook(engine);
    await tester.pump();
    await tester.pump();

    await tester.tap(find.byKey(const Key('reader-bookmarks-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Закладки · глава 2'), findsOneWidget);
    expect(find.byKey(const Key('reader-bookmark-row-bm-1')), findsOneWidget);
    expect(find.text('Закладка одна'), findsOneWidget);

    // jump
    await tester.tap(find.byKey(const Key('reader-bookmark-row-bm-1')));
    await tester.pump();
    await tester.pump();
    expect(engine.goToCfiCalls, contains('epubcfi(/6/4!/4/2,/1:0,/1:20)'));

    // edit -> editor opens
    await tester.tap(find.byKey(const Key('reader-bookmarks-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const Key('reader-bookmark-edit-bm-1')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Редактировать закладку'), findsOneWidget);

    // save updated title
    await tester.enterText(
      find.byKey(const Key('bookmark-editor-title')),
      'Новое название',
    );
    await tester.tap(find.byKey(const Key('bookmark-editor-save')));
    await tester.pump();
    await tester.pump();
    expect(repository.bookmarks.first.title, 'Новое название');
    expect(find.text('Закладка обновлена'), findsOneWidget);
  });

  testWidgets('editing bookmark color propagates to repository and engine', (
    tester,
  ) async {
    final repository = FakeBookmarkRepository();
    repository.bookmarks.add(makeBookmark(color: null));
    final engine = await pumpReader(tester, bookmarkRepository: repository);
    emitBook(engine);
    await tester.pump();
    await tester.pump();

    engine.emitHighlightTap('bm-1');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Цвет выделения'), findsOneWidget);
    expect(find.byKey(const Key('bookmark-color-black')), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('bookmark-color-copper')));
    await tester.tap(find.byKey(const Key('bookmark-color-copper')));
    await tester.pump();

    await tester.ensureVisible(find.byKey(const Key('bookmark-editor-save')));
    await tester.tap(find.byKey(const Key('bookmark-editor-save')));
    await tester.pump();
    await tester.pump();

    expect(repository.bookmarks.first.colorOrNull, '#A75F37');
    expect(engine.lastHighlights, hasLength(1));
    expect(engine.lastHighlights.first.id, 'bm-1');
    expect(engine.lastHighlights.first.color, '#A75F37');
  });

  testWidgets('highlight tap opens the bookmark editor', (tester) async {
    final repository = FakeBookmarkRepository();
    repository.bookmarks.add(makeBookmark());
    final engine = await pumpReader(tester, bookmarkRepository: repository);
    emitBook(engine);
    await tester.pump();
    await tester.pump();

    engine.emitHighlightTap('bm-1');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Редактировать закладку'), findsOneWidget);
  });

  testWidgets('editor delete removes bookmark with two-tap arm', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final repository = FakeBookmarkRepository();
    repository.bookmarks.add(makeBookmark());
    final engine = await pumpReader(tester, bookmarkRepository: repository);
    emitBook(engine);
    await tester.pump();
    await tester.pump();

    engine.emitHighlightTap('bm-1');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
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
    await tester.pump();
    expect(repository.bookmarks, isEmpty);
    expect(find.text('Закладка удалена'), findsOneWidget);
  });
}

class FakeReaderEngineController implements ReaderEngineController {
  final _relocations = StreamController<ReaderRelocateEvent>.broadcast();
  final _readyEvents = StreamController<ReaderReadyEvent>.broadcast();
  final _errors = StreamController<ReaderEngineException>.broadcast();
  final _centerTaps = StreamController<void>.broadcast();
  final _selections = StreamController<ReaderSelection?>.broadcast();
  final _highlightTaps = StreamController<String>.broadcast();

  List<ReaderHighlight> lastHighlights = const [];
  int setHighlightsCallCount = 0;
  bool selectionClearedByDart = false;
  final goToCfiCalls = <String>[];

  void emitSelection(ReaderSelection? selection) => _selections.add(selection);

  void emitHighlightTap(String id) => _highlightTaps.add(id);

  @override
  Stream<ReaderSelection?> get selections => _selections.stream;

  @override
  Stream<String> get highlightTaps => _highlightTaps.stream;

  @override
  Future<void> setHighlights(List<ReaderHighlight> highlights) async {
    setHighlightsCallCount++;
    lastHighlights = highlights;
  }

  @override
  Future<void> clearSelection() async {
    selectionClearedByDart = true;
  }

  ReaderBookSource? openedSource;
  String? openedCfi;
  ReaderSettings? appliedSettings;

  void emitRelocate(ReaderRelocateEvent event) => _relocations.add(event);

  void emitReady(ReaderReadyEvent event) => _readyEvents.add(event);

  void emitError(ReaderEngineException error) => _errors.add(error);

  void emitCenterTap() => _centerTaps.add(null);

  @override
  Stream<ReaderRelocateEvent> get relocations => _relocations.stream;

  @override
  Stream<ReaderReadyEvent> get readyEvents => _readyEvents.stream;

  @override
  Stream<ReaderEngineException> get errors => _errors.stream;

  @override
  Stream<void> get centerTaps => _centerTaps.stream;

  @override
  Future<void> openBook(
    ReaderBookSource source, {
    String? initialCfi,
    required ReaderSettings settings,
    required ReaderThemeTokens theme,
  }) async {
    openedSource = source;
    openedCfi = initialCfi;
    appliedSettings = settings;
  }

  @override
  Future<void> applySettings(
    ReaderSettings settings,
    ReaderThemeTokens theme,
  ) async {
    appliedSettings = settings;
  }

  final requestedHrefs = <String>[];
  final requestedFractions = <double>[];

  @override
  Future<void> next() async {}

  @override
  Future<void> prev() async {}

  @override
  Future<void> goToCfi(String cfi) async {
    goToCfiCalls.add(cfi);
  }

  @override
  Future<void> goToHref(String href) async {
    requestedHrefs.add(href);
  }

  @override
  Future<void> goToFraction(double fraction) async {
    requestedFractions.add(fraction);
  }

  @override
  Widget buildView(BuildContext context) {
    return const SizedBox.expand();
  }

  final _searchResultsCtl =
      StreamController<ReaderSearchResultBatch>.broadcast();
  final _searchDoneCtl = StreamController<ReaderSearchDone>.broadcast();
  final searchQueries = <String>[];
  int cancelSearchCalls = 0;
  final searchResultCfiJumps = <String>[];
  int clearSearchHighlightCalls = 0;

  void emitSearchBatch(ReaderSearchResultBatch batch) =>
      _searchResultsCtl.add(batch);
  void emitSearchDone(ReaderSearchDone done) => _searchDoneCtl.add(done);

  @override
  Stream<ReaderSearchResultBatch> get searchResults => _searchResultsCtl.stream;

  @override
  Stream<ReaderSearchDone> get searchDoneEvents => _searchDoneCtl.stream;

  @override
  Future<void> startSearch(String query) async {
    searchQueries.add(query);
  }

  @override
  Future<void> cancelSearch() async {
    cancelSearchCalls++;
  }

  @override
  Future<void> goToSearchResult(String cfi) async {
    searchResultCfiJumps.add(cfi);
  }

  @override
  Future<void> clearSearchHighlight() async {
    clearSearchHighlightCalls++;
  }

  @override
  void dispose() {}
}

class _FakeLibraryRepository implements LibraryRepository {
  final openedBooks = <String>[];
  final savedProgress = <ReadingProgress>[];
  final upsertedBooks = <Book>[];

  static final book = Book(
    id: 'book-1',
    contentHash: 'hash-1',
    title: 'Шёпот бумажных домов',
    author: 'Мария Лебедева',
    format: BookFormat.epub,
    filePath: 'demo.epub',
    addedAt: DateTime.utc(2026, 1, 1),
    lastOpenedAt: DateTime.utc(2026, 1, 2),
    isFavorite: false,
    rating: 0,
    totalLocations: 320,
    updatedAt: DateTime.utc(2026, 1, 2),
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
  Future<ReadingProgress?> getReadingProgress(String bookId) async => null;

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

class FakeBookmarkRepository implements BookmarkRepository {
  final bookmarks = <Bookmark>[];
  final _updates = StreamController<List<Bookmark>>.broadcast();

  void _emit() {
    _updates.add(List.of(bookmarks));
  }

  List<Bookmark> _forBook(String bookId) {
    return bookmarks.where((item) => item.bookId == bookId).toList();
  }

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
