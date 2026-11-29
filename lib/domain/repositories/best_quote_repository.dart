import 'package:mood/domain/entities/best_quote.dart';

abstract interface class BestQuoteRepository {
  Stream<List<BestQuote>> watchForBook(String bookId);

  Future<void> replaceForBook(String bookId, List<String> bookmarkIds);

  Future<void> removeByBookmarkId(String bookmarkId);
}
