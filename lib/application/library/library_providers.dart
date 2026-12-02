import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mood/application/database/database_provider.dart';
import 'package:mood/data/repositories/demo_data_seeder.dart';
import 'package:mood/data/repositories/drift_best_quote_repository.dart';
import 'package:mood/data/repositories/drift_bookmark_repository.dart';
import 'package:mood/data/repositories/drift_library_repository.dart';
import 'package:mood/domain/entities/book.dart';
import 'package:mood/domain/entities/best_quote.dart';
import 'package:mood/domain/entities/bookmark.dart';
import 'package:mood/domain/entities/reading_progress.dart';
import 'package:mood/domain/repositories/best_quote_repository.dart';
import 'package:mood/domain/repositories/bookmark_repository.dart';
import 'package:mood/domain/repositories/library_repository.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

final libraryRepositoryProvider = Provider<LibraryRepository>((ref) {
  return DriftLibraryRepository(ref.watch(appDatabaseProvider));
});

final bookmarkRepositoryProvider = Provider<BookmarkRepository>((ref) {
  return DriftBookmarkRepository(ref.watch(appDatabaseProvider));
});

final bestQuoteRepositoryProvider = Provider<BestQuoteRepository>((ref) {
  return DriftBestQuoteRepository(ref.watch(appDatabaseProvider));
});

final bestQuotesForBookProvider =
    StreamProvider.family<List<BestQuote>, String>((ref, bookId) {
      ref.watch(libraryBootstrapProvider);
      return ref.watch(bestQuoteRepositoryProvider).watchForBook(bookId);
    });

final libraryBootstrapProvider = FutureProvider<void>((ref) async {
  // Development builds used to seed a demo library. Never seed it now; just
  // remove rows/files left behind in upgraded installs. path_provider is not
  // available in some unit tests, so file cleanup is best-effort while the
  // database cleanup always runs.
  Directory? demoDirectory;
  try {
    final supportDirectory = await getApplicationSupportDirectory();
    demoDirectory = Directory(p.join(supportDirectory.path, 'demo'));
  } catch (_) {
    demoDirectory = null;
  }
  return DemoDataSeeder.cleanupDemoData(
    ref.watch(appDatabaseProvider),
    demoDirectory: demoDirectory,
  );
});

final booksProvider = StreamProvider<List<Book>>((ref) {
  ref.watch(libraryBootstrapProvider);
  return ref.watch(libraryRepositoryProvider).watchBooks();
});

// Favourites and recents are projections of the single library stream rather
// than independent Drift watches. This avoids two extra SQLite result-set
// rebuilds for every book row write (progress persistence already writes the
// books table often enough) while preserving the repository ordering rules.
final favoriteBooksProvider = Provider<AsyncValue<List<Book>>>((ref) {
  return ref.watch(booksProvider).whenData((books) {
    final favorites = books.where((book) => book.isFavorite).toList();
    favorites.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return favorites;
  });
});

final recentBooksProvider = Provider<AsyncValue<List<Book>>>((ref) {
  return ref.watch(booksProvider).whenData((books) {
    final recents = books.where((book) => book.lastOpenedAt != null).toList();
    recents.sort((a, b) => b.lastOpenedAt!.compareTo(a.lastOpenedAt!));
    return recents.take(8).toList();
  });
});

final trashedBooksProvider = StreamProvider<List<Book>>((ref) {
  ref.watch(libraryBootstrapProvider);
  return ref.watch(libraryRepositoryProvider).watchTrashedBooks();
});

final bookProvider = StreamProvider.family<Book?, String>((ref, bookId) {
  ref.watch(libraryBootstrapProvider);
  return ref.watch(libraryRepositoryProvider).watchBook(bookId);
});

final readingProgressProvider = StreamProvider<List<ReadingProgress>>((ref) {
  ref.watch(libraryBootstrapProvider);
  return ref.watch(libraryRepositoryProvider).watchReadingProgress();
});

final progressForBookProvider =
    Provider.family<AsyncValue<ReadingProgress?>, String>((ref, bookId) {
      final progress = ref.watch(readingProgressProvider);
      return progress.whenData((entries) {
        for (final entry in entries) {
          if (entry.bookId == bookId) {
            return entry;
          }
        }
        return null;
      });
    });

final librarySearchQueryProvider =
    NotifierProvider<LibrarySearchQueryNotifier, String>(
      LibrarySearchQueryNotifier.new,
    );

class LibrarySearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setQuery(String value) {
    state = value;
  }
}

final filteredBooksProvider = Provider<AsyncValue<List<Book>>>((ref) {
  final query = ref.watch(librarySearchQueryProvider).trim().toLowerCase();
  return ref.watch(booksProvider).whenData((books) {
    if (query.isEmpty) {
      return books;
    }
    return books.where((book) {
      return book.title.toLowerCase().contains(query) ||
          book.author.toLowerCase().contains(query);
    }).toList();
  });
});

final continueReadingProvider = Provider<AsyncValue<ContinueReading?>>((ref) {
  final books = ref.watch(booksProvider);
  final progress = ref.watch(readingProgressProvider);

  if (books.isLoading || progress.isLoading) {
    return const AsyncValue.loading();
  }
  final booksError = books.error;
  if (booksError != null) {
    return AsyncValue.error(booksError, books.stackTrace ?? StackTrace.current);
  }
  final progressError = progress.error;
  if (progressError != null) {
    return AsyncValue.error(
      progressError,
      progress.stackTrace ?? StackTrace.current,
    );
  }

  final bookList = books.value ?? const <Book>[];
  final progressList = progress.value ?? const <ReadingProgress>[];
  for (final entry in progressList) {
    final book = _bookById(bookList, entry.bookId);
    if (book != null) {
      return AsyncValue.data(ContinueReading(book: book, progress: entry));
    }
  }
  return const AsyncValue.data(null);
});

final bookmarksProvider = StreamProvider<List<Bookmark>>((ref) {
  ref.watch(libraryBootstrapProvider);
  return ref.watch(bookmarkRepositoryProvider).watchBookmarks();
});

final bookmarksForBookProvider = StreamProvider.family<List<Bookmark>, String>((
  ref,
  bookId,
) {
  ref.watch(libraryBootstrapProvider);
  return ref.watch(bookmarkRepositoryProvider).watchBookmarksForBook(bookId);
});

final bookmarkGroupsProvider = Provider<AsyncValue<List<BookmarkGroup>>>((ref) {
  final books = ref.watch(booksProvider);
  final bookmarks = ref.watch(bookmarksProvider);

  if (books.isLoading || bookmarks.isLoading) {
    return const AsyncValue.loading();
  }
  final booksError = books.error;
  if (booksError != null) {
    return AsyncValue.error(booksError, books.stackTrace ?? StackTrace.current);
  }
  final bookmarksError = bookmarks.error;
  if (bookmarksError != null) {
    return AsyncValue.error(
      bookmarksError,
      bookmarks.stackTrace ?? StackTrace.current,
    );
  }

  final grouped = <String, List<Bookmark>>{};
  for (final bookmark in bookmarks.value ?? const <Bookmark>[]) {
    grouped.putIfAbsent(bookmark.bookId, () => <Bookmark>[]).add(bookmark);
  }

  final groups = <BookmarkGroup>[];
  for (final book in books.value ?? const <Book>[]) {
    final items = grouped[book.id];
    if (items != null && items.isNotEmpty) {
      items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      groups.add(BookmarkGroup(book: book, bookmarks: items));
    }
  }
  return AsyncValue.data(groups);
});

Book? _bookById(List<Book> books, String id) {
  for (final book in books) {
    if (book.id == id) {
      return book;
    }
  }
  return null;
}

class ContinueReading {
  const ContinueReading({required this.book, required this.progress});

  final Book book;
  final ReadingProgress progress;
}

class BookmarkGroup {
  const BookmarkGroup({required this.book, required this.bookmarks});

  final Book book;
  final List<Bookmark> bookmarks;
}
