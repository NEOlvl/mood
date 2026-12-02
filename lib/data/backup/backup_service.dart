import 'dart:convert';

import 'package:mood/domain/entities/best_quote.dart';
import 'package:mood/domain/entities/bookmark.dart';
import 'package:mood/domain/entities/reading_progress.dart';
import 'package:mood/domain/repositories/best_quote_repository.dart';
import 'package:mood/domain/repositories/bookmark_repository.dart';
import 'package:mood/domain/repositories/library_repository.dart';

/// Pure-Dart serialisation of user reading data (no book files).
///
/// Format `mood-backup-YYYYMMDD.json`:
/// ```json
/// {
///   "schemaVersion": 1,
///   "exportedAt": "<iso>",
///   "books": [
///     {
///       "contentHash": "...", "title": "...", "author": "...",
///       "bookUpdatedAt": "<iso>", "rating": 0, "isFavorite": false,
///       "progress": {...} | null,
///       "bookmarks": [ {...} ],
///       "bestQuotes": [ {"bookmarkId": "...", "position": 0} ]
///     }
///   ]
/// }
/// ```
class BackupService {
  const BackupService({
    required this._libraryRepository,
    required this._bookmarkRepository,
    required this._bestQuoteRepository,
  });

  static const schemaVersion = 1;

  final LibraryRepository _libraryRepository;
  final BookmarkRepository _bookmarkRepository;
  final BestQuoteRepository _bestQuoteRepository;

  Future<String> exportToJson() async {
    final books = await _libraryRepository.watchBooks().first;
    final entries = <Map<String, Object?>>[];
    for (final book in books) {
      final progress = await _libraryRepository.getReadingProgress(book.id);
      final bookmarks = await _bookmarkRepository
          .watchBookmarksForBook(book.id)
          .first;
      final quotes = await _bestQuoteRepository.watchForBook(book.id).first;
      entries.add({
        'contentHash': book.contentHash,
        'title': book.title,
        'author': book.author,
        'bookUpdatedAt': book.updatedAt.toUtc().toIso8601String(),
        'rating': book.rating,
        'isFavorite': book.isFavorite,
        'progress': progress == null
            ? null
            : {
                'location': progress.location,
                'percent': progress.percent,
                'chapterIndex': progress.chapterIndex,
                'updatedAt': progress.updatedAt.toUtc().toIso8601String(),
              },
        'bookmarks': [
          for (final bookmark in bookmarks) _bookmarkToJson(bookmark),
        ],
        'bestQuotes': [
          for (final quote in quotes)
            {'bookmarkId': quote.bookmarkId, 'position': quote.position},
        ],
      });
    }
    return const JsonEncoder.withIndent('  ').convert({
      'schemaVersion': schemaVersion,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'books': entries,
    });
  }

  Map<String, Object?> _bookmarkToJson(Bookmark bookmark) {
    return {
      'id': bookmark.id,
      'chapterIndex': bookmark.chapterIndex,
      'location': bookmark.location,
      'quoteText': bookmark.quoteText,
      'note': bookmark.note,
      'title': bookmark.title,
      'color': bookmark.colorOrNull,
      'page': bookmark.page,
      'chapterTitle': bookmark.chapterTitle,
      'createdAt': bookmark.createdAt.toUtc().toIso8601String(),
      'updatedAt': bookmark.updatedAt.toUtc().toIso8601String(),
    };
  }

  /// Validates the payload structure. Throws [BackupFormatException] with a
  /// machine-readable [BackupError] for invalid or newer-version files.
  Map<String, Object?> parse(String jsonText) {
    Object? decoded;
    try {
      decoded = jsonDecode(jsonText);
    } catch (_) {
      throw const BackupFormatException(BackupError.invalidFile);
    }
    if (decoded is! Map<String, Object?>) {
      throw const BackupFormatException(BackupError.invalidFile);
    }
    final version = decoded['schemaVersion'];
    if (version is! int) {
      throw const BackupFormatException(BackupError.invalidFile);
    }
    if (version > schemaVersion) {
      throw const BackupFormatException(BackupError.newerVersion);
    }
    if (decoded['books'] is! List) {
      throw const BackupFormatException(BackupError.invalidFile);
    }
    return decoded;
  }

  Future<BackupImportResult> importFromJson(String jsonText) async {
    final data = parse(jsonText);
    final books = (data['books']! as List).whereType<Map<String, Object?>>();
    var importedBookmarks = 0;
    var skippedBooks = 0;
    var matchedBooks = 0;

    for (final entry in books) {
      final contentHash = entry['contentHash'];
      if (contentHash is! String) {
        continue;
      }
      final book = await _libraryRepository.getBookByContentHash(contentHash);
      if (book == null) {
        skippedBooks++;
        continue;
      }
      matchedBooks++;

      // rating / favorite: newer backup book wins (or local unset)
      final backupBookUpdatedAt =
          DateTime.tryParse('${entry['bookUpdatedAt'] ?? ''}') ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
      if (backupBookUpdatedAt.isAfter(book.updatedAt) ||
          backupBookUpdatedAt.isAtSameMomentAs(book.updatedAt)) {
        final rating = entry['rating'];
        if (rating is int && rating != book.rating) {
          await _libraryRepository.setRating(book.id, rating);
        }
        final isFavorite = entry['isFavorite'];
        if (isFavorite is bool && isFavorite != book.isFavorite) {
          await _libraryRepository.setFavorite(book.id, isFavorite);
        }
      }

      // progress: newer wins, or local unset
      final progressEntry = entry['progress'];
      if (progressEntry is Map<String, Object?>) {
        final backupProgressAt =
            DateTime.tryParse('${progressEntry['updatedAt'] ?? ''}') ??
            DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
        final local = await _libraryRepository.getReadingProgress(book.id);
        if (local == null || backupProgressAt.isAfter(local.updatedAt)) {
          final location = progressEntry['location'];
          final percent = progressEntry['percent'];
          final chapterIndex = progressEntry['chapterIndex'];
          if (location is String && percent is num && chapterIndex is int) {
            await _libraryRepository.upsertProgress(
              ReadingProgress(
                bookId: book.id,
                location: location,
                percent: percent.toDouble(),
                chapterIndex: chapterIndex,
                updatedAt: backupProgressAt,
              ),
            );
          }
        }
      }

      // bookmarks: upsert by id, newer updatedAt wins
      final bookmarksEntry = entry['bookmarks'];
      final importedIds = <String>{};
      if (bookmarksEntry is List) {
        final existing = await _bookmarkRepository
            .watchBookmarksForBook(book.id)
            .first;
        final byId = {for (final item in existing) item.id: item};
        for (final raw in bookmarksEntry.whereType<Map<String, Object?>>()) {
          final bookmark = _bookmarkFromJson(raw, book.id);
          if (bookmark == null) {
            continue;
          }
          importedIds.add(bookmark.id);
          final local = byId[bookmark.id];
          if (local == null ||
              bookmark.updatedAt.isAfter(local.updatedAt) ||
              bookmark.updatedAt.isAtSameMomentAs(local.updatedAt)) {
            await _bookmarkRepository.upsertBookmark(bookmark);
            importedBookmarks++;
          }
        }
      }

      // best quotes: merge backup + existing, max 3, backup order first
      final quotesEntry = entry['bestQuotes'];
      if (quotesEntry is List) {
        final existingQuotes = await _bestQuoteRepository
            .watchForBook(book.id)
            .first;
        final merged = <String>[];
        final quotePairs =
            quotesEntry.whereType<Map<String, Object?>>().toList()..sort(
              (a, b) => ((a['position'] as num?) ?? 0).compareTo(
                (b['position'] as num?) ?? 0,
              ),
            );
        for (final pair in quotePairs) {
          final bookmarkId = pair['bookmarkId'];
          if (bookmarkId is String &&
              importedIds.contains(bookmarkId) &&
              !merged.contains(bookmarkId) &&
              merged.length < BestQuote.maxPerBook) {
            merged.add(bookmarkId);
          }
        }
        for (final quote in existingQuotes) {
          if (!merged.contains(quote.bookmarkId) &&
              merged.length < BestQuote.maxPerBook) {
            merged.add(quote.bookmarkId);
          }
        }
        if (merged.isNotEmpty) {
          await _bestQuoteRepository.replaceForBook(book.id, merged);
        }
      }
    }
    return BackupImportResult(
      matchedBooks: matchedBooks,
      skippedBooks: skippedBooks,
      importedBookmarks: importedBookmarks,
    );
  }

  Bookmark? _bookmarkFromJson(Map<String, Object?> raw, String bookId) {
    final id = raw['id'];
    final location = raw['location'];
    final chapterIndex = raw['chapterIndex'];
    final color = raw['color'];
    final createdAt = DateTime.tryParse('${raw['createdAt'] ?? ''}');
    final updatedAt = DateTime.tryParse('${raw['updatedAt'] ?? ''}');
    if (id is! String ||
        location is! String ||
        chapterIndex is! int ||
        (color != null && color is! String) ||
        createdAt == null ||
        updatedAt == null) {
      return null;
    }
    return Bookmark(
      id: id,
      bookId: bookId,
      chapterIndex: chapterIndex,
      location: location,
      color: color as String?,
      createdAt: createdAt.toUtc(),
      updatedAt: updatedAt.toUtc(),
      quoteText: raw['quoteText'] as String?,
      note: raw['note'] as String?,
      title: raw['title'] as String?,
      page: (raw['page'] as num?)?.toInt(),
      chapterTitle: raw['chapterTitle'] as String?,
    );
  }
}

enum BackupError { invalidFile, newerVersion }

class BackupFormatException implements Exception {
  const BackupFormatException(this.error);

  final BackupError error;
}

class BackupImportResult {
  const BackupImportResult({
    required this.matchedBooks,
    required this.skippedBooks,
    required this.importedBookmarks,
  });

  final int matchedBooks;
  final int skippedBooks;
  final int importedBookmarks;
}
