import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/application/library/library_providers.dart';
import 'package:mood/domain/entities/book.dart';
import 'package:mood/domain/entities/reading_progress.dart';
import 'package:mood/domain/repositories/library_repository.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/screens/settings/trash_screen.dart';
import 'package:mood/presentation/theme/mood_theme_factory.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('trash restores a book from its row', (tester) async {
    final repository = FakeTrashLibraryRepository();
    await pumpTrashScreen(tester, repository);

    expect(find.text('Корзина'), findsOneWidget);
    expect(find.text('Шёпот бумажных домов'), findsWidgets);
    expect(find.textContaining('Удалена 03.02.2026'), findsOneWidget);

    await tester.tap(find.byKey(const Key('trash-restore-book-1')));
    await tester.pump();
    await tester.pump();

    expect(repository.restored, ['book-1']);
    expect(find.text('Книга восстановлена'), findsOneWidget);
  });

  testWidgets('delete forever requires the irreversible confirmation', (
    tester,
  ) async {
    final repository = FakeTrashLibraryRepository();
    await pumpTrashScreen(tester, repository);

    await tester.tap(find.byKey(const Key('trash-delete-book-1')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Удалить навсегда?'), findsOneWidget);
    expect(find.text('Это действие необратимо'), findsOneWidget);
    expect(repository.deletedForever, isEmpty);

    await tester.tap(find.byKey(const Key('trash-delete-forever-confirm')));
    await tester.pump();
    await tester.pump();

    expect(repository.deletedForever, ['book-1']);
    expect(find.text('Книга удалена навсегда'), findsOneWidget);
  });

  testWidgets('empty trash uses the app empty state', (tester) async {
    final repository = FakeTrashLibraryRepository()..books.clear();
    await pumpTrashScreen(tester, repository);

    expect(find.text('Корзина пуста'), findsOneWidget);
    expect(
      find.text(
        'Удалённые книги появятся здесь, и их можно будет восстановить.',
      ),
      findsOneWidget,
    );
  });
}

Future<void> pumpTrashScreen(
  WidgetTester tester,
  FakeTrashLibraryRepository repository,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        libraryBootstrapProvider.overrideWith((ref) async {}),
        libraryRepositoryProvider.overrideWithValue(repository),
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
        home: const TrashScreen(),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
}

class FakeTrashLibraryRepository implements LibraryRepository {
  FakeTrashLibraryRepository();

  final books = <Book>[
    Book(
      id: 'book-1',
      contentHash: 'hash-1',
      title: 'Шёпот бумажных домов',
      author: 'Мария Лебедева',
      format: BookFormat.epub,
      filePath: 'book.epub',
      addedAt: DateTime.utc(2026, 1, 1),
      deletedAt: DateTime.utc(2026, 2, 3, 12),
      isFavorite: false,
      rating: 0,
      totalLocations: 320,
      updatedAt: DateTime.utc(2026, 2, 3, 12),
    ),
  ];
  final restored = <String>[];
  final deletedForever = <String>[];
  final _updates = StreamController<void>.broadcast();

  @override
  Stream<List<Book>> watchBooks() => Stream.value(const []);

  @override
  Stream<List<Book>> watchFavoriteBooks() => Stream.value(const []);

  @override
  Stream<List<Book>> watchRecentBooks({int limit = 8}) =>
      Stream.value(const []);

  @override
  Stream<List<Book>> watchTrashedBooks() async* {
    yield List.of(books);
    yield* _updates.stream.map((_) => List.of(books));
  }

  @override
  Stream<Book?> watchBook(String bookId) => Stream.value(null);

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
  Future<void> restoreBook(String bookId) async {
    restored.add(bookId);
    books.removeWhere((book) => book.id == bookId);
    _updates.add(null);
  }

  @override
  Future<void> deleteBookForever(String bookId) async {
    deletedForever.add(bookId);
    books.removeWhere((book) => book.id == bookId);
    _updates.add(null);
  }

  @override
  Future<void> upsertProgress(ReadingProgress progress) async {}
}
