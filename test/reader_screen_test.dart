import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/application/library/library_providers.dart';
import 'package:mood/application/reader/reader_engine.dart';
import 'package:mood/application/reader/reader_providers.dart';
import 'package:mood/domain/entities/book.dart';
import 'package:mood/domain/entities/reading_progress.dart';
import 'package:mood/domain/entities/reader_settings.dart';
import 'package:mood/domain/repositories/library_repository.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/screens/reader/reader_screen.dart';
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
          libraryRepositoryProvider.overrideWithValue(repository),
          readerEngineFactoryProvider.overrideWithValue(() => engine),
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
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Глава вторая'), findsOneWidget);
    expect(find.text('Стр. 5 из 100'), findsOneWidget);

    AnimatedOpacity topBarOpacity() {
      return tester
          .widgetList<AnimatedOpacity>(find.byType(AnimatedOpacity))
          .first;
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
          libraryRepositoryProvider.overrideWithValue(_FakeLibraryRepository()),
          readerEngineFactoryProvider.overrideWithValue(() => engine),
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
  }) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final engine = FakeReaderEngineController();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          libraryRepositoryProvider.overrideWithValue(
            repository ?? _FakeLibraryRepository(),
          ),
          readerEngineFactoryProvider.overrideWithValue(() => engine),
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
          ReaderTocItem(label: 'Глава первая', href: 'ch1.xhtml', depth: 0),
          ReaderTocItem(label: 'Глава вторая', href: 'ch2.xhtml', depth: 0),
          ReaderTocItem(label: 'Глава третья', href: 'ch3.xhtml', depth: 1),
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
        page: 30,
        totalPages: 100,
      ),
    );
  }

  testWidgets('bottom bar shows four action buttons', (tester) async {
    await pumpReader(tester);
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
    expect(rowMaterial(0).color, ReaderThemeTokens.light.surface);

    await tester.tap(find.byKey(const Key('reader-toc-row-2')));
    await tester.pump();
    await tester.pump();

    expect(engine.requestedHrefs, ['ch3.xhtml']);
    expect(find.byKey(const Key('reader-toc-row-0')), findsNothing);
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
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, ReaderThemeTokens.dark.background);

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

  testWidgets('search and bookmarks buttons show coming-soon toast', (
    tester,
  ) async {
    await pumpReader(tester);

    await tester.tap(find.byKey(const Key('reader-search-button')));
    await tester.pump();
    expect(
      find.text('Поиск по тексту появится на следующих этапах'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('reader-bookmarks-button')));
    await tester.pump();
    expect(find.text('Закладки появятся на следующих этапах'), findsOneWidget);
  });
}

class FakeReaderEngineController implements ReaderEngineController {
  final _relocations = StreamController<ReaderRelocateEvent>.broadcast();
  final _readyEvents = StreamController<ReaderReadyEvent>.broadcast();
  final _errors = StreamController<ReaderEngineException>.broadcast();
  final _centerTaps = StreamController<void>.broadcast();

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
  Future<void> goToCfi(String cfi) async {}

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

  @override
  void dispose() {}
}

class _FakeLibraryRepository implements LibraryRepository {
  final openedBooks = <String>[];
  final savedProgress = <ReadingProgress>[];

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
  Stream<Book?> watchBook(String bookId) => Stream.value(book);

  @override
  Future<Book?> getBookByContentHash(String contentHash) async => null;

  @override
  Stream<List<ReadingProgress>> watchReadingProgress() =>
      Stream.value(const []);

  @override
  Future<ReadingProgress?> getReadingProgress(String bookId) async => null;

  @override
  Future<void> upsertBook(Book book) async {}

  @override
  Future<void> setFavorite(String bookId, bool isFavorite) async {}

  @override
  Future<void> setRating(String bookId, int rating) async {}

  @override
  Future<void> markOpened(String bookId, DateTime openedAt) async {
    openedBooks.add(bookId);
  }

  @override
  Future<void> upsertProgress(ReadingProgress progress) async {
    savedProgress.add(progress);
  }
}
