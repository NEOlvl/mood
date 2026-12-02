import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mood/application/reader/progress_saver.dart';
import 'package:mood/domain/entities/book.dart';
import 'package:mood/domain/entities/reading_progress.dart';
import 'package:mood/domain/repositories/library_repository.dart';

void main() {
  test('debounces rapid updates into a single save', () {
    fakeAsync((async) {
      final repository = _RecordingLibraryRepository();
      final saver = ReadingProgressSaver(
        bookId: 'book-1',
        repository: repository,
      );

      saver.schedule(location: 'cfi-1', percent: 0.1, chapterIndex: 0);
      async.elapse(const Duration(milliseconds: 300));
      saver.schedule(location: 'cfi-2', percent: 0.2, chapterIndex: 0);
      async.elapse(const Duration(milliseconds: 300));
      saver.schedule(location: 'cfi-3', percent: 0.3, chapterIndex: 1);
      expect(repository.saved, isEmpty);

      async.elapse(const Duration(milliseconds: 701));
      expect(repository.saved, hasLength(1));
      expect(repository.saved.single.location, 'cfi-3');
      expect(repository.saved.single.percent, 0.3);
      expect(repository.saved.single.chapterIndex, 1);
      expect(repository.saved.single.bookId, 'book-1');
      saver.dispose();
    });
  });

  test('flush on dispose persists the pending progress immediately', () {
    fakeAsync((async) {
      final repository = _RecordingLibraryRepository();
      final saver = ReadingProgressSaver(
        bookId: 'book-1',
        repository: repository,
      );

      saver.schedule(location: 'cfi-9', percent: 0.9, chapterIndex: 4);
      saver.dispose();

      expect(repository.saved, hasLength(1));
      expect(repository.saved.single.location, 'cfi-9');
    });
  });

  test('does not save when nothing was scheduled', () {
    fakeAsync((async) {
      final repository = _RecordingLibraryRepository();
      final saver = ReadingProgressSaver(
        bookId: 'book-1',
        repository: repository,
      );

      saver.dispose();
      async.elapse(const Duration(seconds: 2));

      expect(repository.saved, isEmpty);
    });
  });
}

class _RecordingLibraryRepository implements LibraryRepository {
  final saved = <ReadingProgress>[];

  @override
  Future<void> upsertProgress(ReadingProgress progress) async {
    saved.add(progress);
  }

  @override
  Stream<List<Book>> watchBooks() => Stream.value(const []);

  @override
  Stream<List<Book>> watchFavoriteBooks() => Stream.value(const []);

  @override
  Stream<List<Book>> watchRecentBooks({int limit = 8}) =>
      Stream.value(const []);

  @override
  Stream<List<Book>> watchTrashedBooks() => Stream.value(const []);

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
  Future<void> restoreBook(String bookId) async {}

  @override
  Future<void> deleteBookForever(String bookId) async {}
}
