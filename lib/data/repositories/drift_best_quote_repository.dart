import 'package:drift/drift.dart';
import 'package:mood/data/database/app_database.dart' as db;
import 'package:mood/domain/entities/best_quote.dart';
import 'package:mood/domain/repositories/best_quote_repository.dart';
import 'package:uuid/uuid.dart';

class DriftBestQuoteRepository implements BestQuoteRepository {
  const DriftBestQuoteRepository(this._database);

  final db.AppDatabase _database;

  @override
  Stream<List<BestQuote>> watchForBook(String bookId) {
    final query = _database.select(_database.bestQuotes)
      ..where((table) => table.bookId.equals(bookId))
      ..orderBy([(table) => OrderingTerm.asc(table.position)]);
    return query.watch().map((rows) => rows.map(_map).toList());
  }

  @override
  Future<void> replaceForBook(String bookId, List<String> bookmarkIds) {
    final ids = bookmarkIds.toSet().take(BestQuote.maxPerBook).toList();
    return _database.transaction(() async {
      await (_database.delete(
        _database.bestQuotes,
      )..where((table) => table.bookId.equals(bookId))).go();
      final now = DateTime.now().toUtc();
      for (var index = 0; index < ids.length; index++) {
        await _database
            .into(_database.bestQuotes)
            .insert(
              db.BestQuotesCompanion(
                id: Value(const Uuid().v7()),
                bookId: Value(bookId),
                bookmarkId: Value(ids[index]),
                position: Value(index),
                updatedAt: Value(now),
              ),
            );
      }
    });
  }

  @override
  Future<void> removeByBookmarkId(String bookmarkId) {
    return (_database.delete(
      _database.bestQuotes,
    )..where((table) => table.bookmarkId.equals(bookmarkId))).go();
  }

  BestQuote _map(db.BestQuote row) {
    return BestQuote(
      id: row.id,
      bookId: row.bookId,
      bookmarkId: row.bookmarkId,
      position: row.position,
      updatedAt: row.updatedAt,
    );
  }
}
