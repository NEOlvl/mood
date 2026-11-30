import 'package:drift/drift.dart';
import 'package:mood/data/database/app_database.dart';

class DemoDataSeeder {
  const DemoDataSeeder._();

  /// Seeds the demo library. [demoFiles] maps the demo asset keys
  /// (`epub-a`, `epub-b`, `fb2`, `pdf` — see `DemoBookLibrary`) to real
  /// files copied onto the device; entries missing from the map fall back
  /// to the legacy inert `demo://` paths so seeding never fails outright.
  static Future<void> seedIfEmpty(
    AppDatabase database, {
    Map<String, String> demoFiles = const {},
  }) async {
    final existing = await database.select(database.books).get();
    if (existing.isNotEmpty) {
      return;
    }

    String filePathFor(String id, String format, String key) {
      return demoFiles[key] ?? 'demo://library/$id.$format';
    }

    final now = DateTime.now().toUtc();

    await database.batch((batch) {
      batch.insertAll(database.books, <BooksCompanion>[
        _book(
          id: 'demo-book-1',
          title: 'Шёпот бумажных домов',
          author: 'Мария Лебедева',
          filePath: filePathFor('demo-book-1', 'epub', 'epub-a'),
          addedAt: now.subtract(const Duration(days: 21)),
          lastOpenedAt: now.subtract(const Duration(hours: 3)),
          isFavorite: true,
          rating: 5,
          totalLocations: 320,
          updatedAt: now.subtract(const Duration(hours: 3)),
        ),
        _book(
          id: 'demo-book-2',
          title: 'Северный сад',
          author: 'Антон Ветров',
          filePath: filePathFor('demo-book-2', 'epub', 'epub-b'),
          addedAt: now.subtract(const Duration(days: 18)),
          lastOpenedAt: now.subtract(const Duration(days: 1, hours: 2)),
          rating: 4,
          totalLocations: 268,
          updatedAt: now.subtract(const Duration(days: 1)),
        ),
        _book(
          id: 'demo-book-3',
          title: 'Город на переломе',
          author: 'Ирина Соколова',
          filePath: filePathFor('demo-book-3', 'epub', 'epub-a'),
          addedAt: now.subtract(const Duration(days: 15)),
          lastOpenedAt: now.subtract(const Duration(days: 2)),
          isFavorite: true,
          totalLocations: 301,
          updatedAt: now.subtract(const Duration(days: 2)),
        ),
        _book(
          id: 'demo-book-4',
          title: 'Тихая механика',
          author: 'Лев Гарин',
          filePath: filePathFor('demo-book-4', 'epub', 'epub-b'),
          addedAt: now.subtract(const Duration(days: 12)),
          lastOpenedAt: now.subtract(const Duration(days: 4)),
          totalLocations: 244,
          updatedAt: now.subtract(const Duration(days: 4)),
        ),
        _book(
          id: 'demo-book-5',
          title: 'Карты ночного неба',
          author: 'Ольга Мирная',
          format: 'fb2',
          filePath: filePathFor('demo-book-5', 'fb2', 'fb2'),
          addedAt: now.subtract(const Duration(days: 9)),
          lastOpenedAt: now.subtract(const Duration(days: 6)),
          isFavorite: true,
          rating: 4,
          totalLocations: 410,
          updatedAt: now.subtract(const Duration(days: 6)),
        ),
        _book(
          id: 'demo-book-6',
          title: 'Письма из тёплого дома',
          author: 'Нина Арская',
          filePath: filePathFor('demo-book-6', 'epub', 'epub-a'),
          addedAt: now.subtract(const Duration(days: 7)),
          lastOpenedAt: now.subtract(const Duration(days: 8)),
          rating: 3,
          totalLocations: 198,
          updatedAt: now.subtract(const Duration(days: 8)),
        ),
        _book(
          id: 'demo-book-7',
          title: 'Линии воды',
          author: 'Павел Реутов',
          format: 'pdf',
          filePath: filePathFor('demo-book-7', 'pdf', 'pdf'),
          addedAt: now.subtract(const Duration(days: 4)),
          totalLocations: 156,
          updatedAt: now.subtract(const Duration(days: 4)),
        ),
        _book(
          id: 'demo-book-8',
          title: 'Дом у спящей реки',
          author: 'Ева Ланская',
          filePath: filePathFor('demo-book-8', 'epub', 'epub-b'),
          addedAt: now.subtract(const Duration(days: 2)),
          lastOpenedAt: now.subtract(const Duration(days: 3)),
          totalLocations: 287,
          updatedAt: now.subtract(const Duration(days: 3)),
        ),
      ]);

      batch.insertAll(
        database.readingProgressEntries,
        <ReadingProgressEntriesCompanion>[
          _progress(
            bookId: 'demo-book-1',
            location: 'demo-page-176',
            percent: 0.55,
            chapterIndex: 7,
            updatedAt: now.subtract(const Duration(hours: 3)),
          ),
          _progress(
            bookId: 'demo-book-2',
            location: 'demo-page-31',
            percent: 0.12,
            chapterIndex: 2,
            updatedAt: now.subtract(const Duration(days: 1, hours: 2)),
          ),
          _progress(
            bookId: 'demo-book-3',
            location: 'demo-page-214',
            percent: 0.71,
            chapterIndex: 12,
            updatedAt: now.subtract(const Duration(days: 2)),
          ),
          _progress(
            bookId: 'demo-book-4',
            location: 'demo-page-96',
            percent: 0.39,
            chapterIndex: 5,
            updatedAt: now.subtract(const Duration(days: 4)),
          ),
          _progress(
            bookId: 'demo-book-5',
            location: 'demo-page-158',
            percent: 0.38,
            chapterIndex: 9,
            updatedAt: now.subtract(const Duration(days: 6)),
          ),
          _progress(
            bookId: 'demo-book-6',
            location: 'demo-page-54',
            percent: 0.27,
            chapterIndex: 3,
            updatedAt: now.subtract(const Duration(days: 8)),
          ),
          _progress(
            bookId: 'demo-book-8',
            location: 'demo-page-12',
            percent: 0.04,
            chapterIndex: 1,
            updatedAt: now.subtract(const Duration(days: 3)),
          ),
        ],
      );

      batch.insertAll(database.bookmarks, <BookmarksCompanion>[
        _bookmark(
          id: 'demo-bookmark-1',
          bookId: 'demo-book-1',
          chapterIndex: 7,
          location: 'demo-page-178',
          title: 'Про окно и ветер',
          quoteText: 'Дом слушал улицу, и каждая страница отвечала ей тихим шорохом бумаги.',
          note: 'Вернуться к описанию старого дома.',
          color: '#D9A9A6',
          chapterTitle: 'Окно в переулок',
          page: 178,
          createdAt: now.subtract(const Duration(days: 1, hours: 4)),
        ),
        _bookmark(
          id: 'demo-bookmark-2',
          bookId: 'demo-book-1',
          chapterIndex: 7,
          location: 'demo-page-184',
          title: 'Комната с картами',
          quoteText: 'Она разложила на полу карты улиц, словно собирала из города тихую мозаику.',
          color: '#F0CBA0',
          chapterTitle: 'Окно в переулок',
          page: 184,
          createdAt: now.subtract(const Duration(days: 1, hours: 2)),
        ),
        _bookmark(
          id: 'demo-bookmark-3',
          bookId: 'demo-book-2',
          chapterIndex: 2,
          location: 'demo-page-35',
          title: 'Сад после снега',
          quoteText: 'Ветки стояли неподвижно, будто сад задумался о первом тёплом утре.',
          color: '#A96673',
          chapterTitle: 'Первый снег',
          page: 35,
          createdAt: now.subtract(const Duration(hours: 18)),
        ),
        _bookmark(
          id: 'demo-bookmark-4',
          bookId: 'demo-book-3',
          chapterIndex: 12,
          location: 'demo-page-218',
          title: 'Площадь перед рассветом',
          quoteText: 'Город ещё спал, но окна уже собирали бледный свет, как обещание нового дня.',
          note: 'Красивая сцена перехода.',
          color: '#8F4E55',
          chapterTitle: 'Перелом',
          page: 218,
          createdAt: now.subtract(const Duration(days: 2, hours: 5)),
        ),
        _bookmark(
          id: 'demo-bookmark-5',
          bookId: 'demo-book-5',
          chapterIndex: 9,
          location: 'demo-page-161',
          title: 'Созвездие над крышей',
          quoteText: 'Небо лежало над крышей тихим куполом, и каждая звезда казалась заметкой на полях.',
          color: '#D9A9A6',
          chapterTitle: 'Ночное небо',
          page: 161,
          createdAt: now.subtract(const Duration(days: 5, hours: 8)),
        ),
      ]);

      batch.insertAll(database.bestQuotes, <BestQuotesCompanion>[
        BestQuotesCompanion.insert(
          id: 'demo-quote-1',
          bookId: 'demo-book-1',
          bookmarkId: 'demo-bookmark-1',
          position: 0,
          updatedAt: now.subtract(const Duration(hours: 1)),
        ),
        BestQuotesCompanion.insert(
          id: 'demo-quote-2',
          bookId: 'demo-book-1',
          bookmarkId: 'demo-bookmark-2',
          position: 1,
          updatedAt: now.subtract(const Duration(hours: 1)),
        ),
      ]);
    });
  }

  static BooksCompanion _book({
    required String id,
    required String title,
    required String author,
    required DateTime addedAt,
    required DateTime updatedAt,
    String format = 'epub',
    String? filePath,
    DateTime? lastOpenedAt,
    bool isFavorite = false,
    int rating = 0,
    int totalLocations = 0,
  }) {
    return BooksCompanion.insert(
      id: id,
      contentHash: 'demo-$id',
      title: title,
      author: author,
      format: format,
      filePath: filePath ?? 'demo://library/$id.$format',
      addedAt: addedAt,
      lastOpenedAt: Value(lastOpenedAt),
      isFavorite: Value(isFavorite),
      rating: Value(rating),
      totalLocations: Value(totalLocations),
      updatedAt: updatedAt,
    );
  }

  static ReadingProgressEntriesCompanion _progress({
    required String bookId,
    required String location,
    required double percent,
    required int chapterIndex,
    required DateTime updatedAt,
  }) {
    return ReadingProgressEntriesCompanion.insert(
      bookId: bookId,
      location: location,
      percent: Value(percent),
      chapterIndex: Value(chapterIndex),
      updatedAt: updatedAt,
    );
  }

  static BookmarksCompanion _bookmark({
    required String id,
    required String bookId,
    required int chapterIndex,
    required String location,
    required String title,
    required String quoteText,
    required String color,
    required DateTime createdAt,
    String? note,
    String? chapterTitle,
    int? page,
  }) {
    return BookmarksCompanion.insert(
      id: id,
      bookId: bookId,
      chapterIndex: chapterIndex,
      location: location,
      quoteText: Value(quoteText),
      note: Value(note),
      title: Value(title),
      color: color,
      chapterTitle: Value(chapterTitle),
      page: Value(page),
      createdAt: createdAt,
      updatedAt: createdAt,
    );
  }
}
