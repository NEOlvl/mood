import 'package:drift/drift.dart';
import 'package:mood/data/database/app_database.dart';

/// Inserts the historical demo-library rows as a controlled test fixture.
/// Production code must not seed these rows anymore, but migration and
/// repository tests still need deterministic data shaped like installations
/// written by early development builds.
Future<void> seedTestLibrary(AppDatabase database) async {
  final now = DateTime.utc(2026, 2, 1, 12);

  final books = <BooksCompanion>[
    _book(
      id: 'demo-book-1',
      title: 'Шёпот бумажных домов',
      author: 'Мария Лебедева',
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
      addedAt: now.subtract(const Duration(days: 4)),
      totalLocations: 156,
      updatedAt: now.subtract(const Duration(days: 4)),
    ),
    _book(
      id: 'demo-book-8',
      title: 'Дом у спящей реки',
      author: 'Ева Ланская',
      addedAt: now.subtract(const Duration(days: 2)),
      lastOpenedAt: now.subtract(const Duration(days: 3)),
      totalLocations: 287,
      updatedAt: now.subtract(const Duration(days: 3)),
    ),
  ];

  final progress = <ReadingProgressEntriesCompanion>[
    for (final (bookId, chapterIndex, percent, age) in [
      ('demo-book-1', 2, 0.55, const Duration(hours: 3)),
      ('demo-book-2', 0, 0.12, const Duration(days: 1, hours: 2)),
      ('demo-book-3', 2, 0.71, const Duration(days: 2)),
      ('demo-book-4', 1, 0.39, const Duration(days: 4)),
      ('demo-book-5', 1, 0.38, const Duration(days: 6)),
      ('demo-book-6', 1, 0.27, const Duration(days: 8)),
      ('demo-book-8', 0, 0.04, const Duration(days: 3)),
    ])
      ReadingProgressEntriesCompanion.insert(
        bookId: bookId,
        location: 'epubcfi(/6/2!/4/2/1:0)',
        percent: Value(percent),
        chapterIndex: Value(chapterIndex),
        updatedAt: now.subtract(age),
      ),
  ];

  final bookmarks = <BookmarksCompanion>[
    _bookmark(
      id: 'demo-bookmark-1',
      bookId: 'demo-book-1',
      chapterIndex: 2,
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
      chapterIndex: 2,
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
      chapterIndex: 1,
      title: 'Сад после снега',
      quoteText:
          'Ветки стояли неподвижно, будто сад задумался о первом тёплом утре.',
      color: '#A96673',
      chapterTitle: 'Первый снег',
      page: 35,
      createdAt: now.subtract(const Duration(hours: 18)),
    ),
    _bookmark(
      id: 'demo-bookmark-4',
      bookId: 'demo-book-3',
      chapterIndex: 3,
      title: 'Площадь перед рассветом',
      quoteText: 'Город ещё спал, но окна уже собирали бледный свет, как обещание нового дня.',
      color: '#8F4E55',
      chapterTitle: 'Перелом',
      page: 218,
      createdAt: now.subtract(const Duration(days: 2, hours: 5)),
    ),
    _bookmark(
      id: 'demo-bookmark-5',
      bookId: 'demo-book-5',
      chapterIndex: 2,
      title: 'Созвездие над крышей',
      quoteText: 'Небо лежало над крышей тихим куполом, и каждая звезда казалась заметкой на полях.',
      color: '#D9A9A6',
      chapterTitle: 'Ночное небо',
      page: 161,
      createdAt: now.subtract(const Duration(days: 5, hours: 8)),
    ),
  ];

  await database.transaction(() async {
    for (final row in books) {
      await database.into(database.books).insert(row);
    }
    for (final row in progress) {
      await database.into(database.readingProgressEntries).insert(row);
    }
    for (final row in bookmarks) {
      await database.into(database.bookmarks).insert(row);
    }
    await database
        .into(database.bestQuotes)
        .insert(
          BestQuotesCompanion.insert(
            id: 'demo-quote-1',
            bookId: 'demo-book-1',
            bookmarkId: 'demo-bookmark-1',
            position: 0,
            updatedAt: now.subtract(const Duration(hours: 1)),
          ),
        );
    await database
        .into(database.bestQuotes)
        .insert(
          BestQuotesCompanion.insert(
            id: 'demo-quote-2',
            bookId: 'demo-book-1',
            bookmarkId: 'demo-bookmark-2',
            position: 1,
            updatedAt: now.subtract(const Duration(hours: 1)),
          ),
        );
  });
}

BooksCompanion _book({
  required String id,
  required String title,
  required String author,
  required DateTime addedAt,
  required DateTime updatedAt,
  String format = 'epub',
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
    filePath: 'demo://library/$id.$format',
    addedAt: addedAt,
    lastOpenedAt: Value(lastOpenedAt),
    isFavorite: Value(isFavorite),
    rating: Value(rating),
    totalLocations: Value(totalLocations),
    updatedAt: updatedAt,
  );
}

BookmarksCompanion _bookmark({
  required String id,
  required String bookId,
  required int chapterIndex,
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
    location: 'epubcfi(/6/2!/4/4/1:0)',
    quoteText: Value(quoteText),
    note: Value(note),
    title: Value(title),
    color: Value(color),
    chapterTitle: Value(chapterTitle),
    page: Value(page),
    createdAt: createdAt,
    updatedAt: createdAt,
  );
}
