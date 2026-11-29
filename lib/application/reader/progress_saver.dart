import 'dart:async';

import 'package:mood/domain/entities/reading_progress.dart';
import 'package:mood/domain/repositories/library_repository.dart';

class ReadingProgressSaver {
  ReadingProgressSaver({
    required this.bookId,
    required this.repository,
    this.debounce = const Duration(milliseconds: 700),
  });

  final String bookId;
  final LibraryRepository repository;
  final Duration debounce;

  Timer? _timer;
  ReadingProgress? _pending;

  void schedule({
    required String location,
    required double percent,
    required int chapterIndex,
  }) {
    _pending = ReadingProgress(
      bookId: bookId,
      location: location,
      percent: percent,
      chapterIndex: chapterIndex,
      updatedAt: DateTime.now().toUtc(),
    );
    _timer?.cancel();
    _timer = Timer(debounce, flush);
  }

  void flush() {
    _timer?.cancel();
    _timer = null;
    final pending = _pending;
    if (pending == null) {
      return;
    }
    _pending = null;
    unawaited(repository.upsertProgress(pending));
  }

  void dispose() {
    flush();
  }
}
