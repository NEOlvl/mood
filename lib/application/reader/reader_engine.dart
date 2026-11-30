import 'package:flutter/widgets.dart';
import 'package:mood/domain/entities/reader_settings.dart';
import 'package:mood/presentation/theme/reader_theme_tokens.dart';

class ReaderBookSource {
  const ReaderBookSource({required this.filePath});

  final String filePath;
}

class ReaderRelocateEvent {
  const ReaderRelocateEvent({
    required this.cfi,
    required this.fraction,
    required this.chapterIndex,
    required this.chapterCount,
    required this.chapterTitle,
    required this.page,
    required this.totalPages,
  });

  final String cfi;
  final double fraction;
  final int chapterIndex;
  final int chapterCount;
  final String chapterTitle;
  final int page;
  final int totalPages;
}

class ReaderTocItem {
  const ReaderTocItem({
    required this.label,
    required this.href,
    required this.depth,
  });

  final String label;
  final String href;
  final int depth;
}

class ReaderReadyEvent {
  const ReaderReadyEvent({
    required this.title,
    required this.author,
    required this.sectionCount,
    required this.toc,
  });

  final String title;
  final String author;
  final int sectionCount;
  final List<ReaderTocItem> toc;
}

class ReaderSelection {
  const ReaderSelection({
    required this.cfi,
    required this.text,
    required this.chapterIndex,
  });

  final String cfi;
  final String text;
  final int chapterIndex;
}

class ReaderHighlight {
  const ReaderHighlight({
    required this.id,
    required this.cfi,
    required this.color,
  });

  final String id;
  final String cfi;
  final String color;
}

class ReaderSearchItem {
  const ReaderSearchItem({
    required this.cfi,
    required this.pre,
    required this.match,
    required this.post,
  });

  final String cfi;
  final String pre;
  final String match;
  final String post;
}

class ReaderSearchResultBatch {
  const ReaderSearchResultBatch({
    required this.sectionIndex,
    required this.chapterTitle,
    required this.items,
  });

  final int sectionIndex;
  final String chapterTitle;
  final List<ReaderSearchItem> items;
}

class ReaderSearchDone {
  const ReaderSearchDone({required this.count, required this.capped});

  final int count;

  /// True when results were truncated at the cap.
  final bool capped;
}

class ReaderEngineException implements Exception {
  const ReaderEngineException(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract interface class ReaderEngineController {
  Stream<ReaderRelocateEvent> get relocations;

  Stream<ReaderReadyEvent> get readyEvents;

  Stream<ReaderEngineException> get errors;

  Stream<void> get centerTaps;

  Stream<ReaderSelection?> get selections;

  Stream<String> get highlightTaps;

  Future<void> openBook(
    ReaderBookSource source, {
    String? initialCfi,
    required ReaderSettings settings,
    required ReaderThemeTokens theme,
  });

  Future<void> applySettings(ReaderSettings settings, ReaderThemeTokens theme);

  Future<void> next();

  Future<void> prev();

  Future<void> goToCfi(String cfi);

  Future<void> goToHref(String href);

  Future<void> goToFraction(double fraction);

  Future<void> setHighlights(List<ReaderHighlight> highlights);

  Future<void> clearSelection();

  Stream<ReaderSearchResultBatch> get searchResults;

  Stream<ReaderSearchDone> get searchDoneEvents;

  /// Starts a case-insensitive full-book search. Streams result batches and
  /// finishes with a [ReaderSearchDone] event. A new call cancels the previous.
  Future<void> startSearch(String query);

  Future<void> cancelSearch();

  /// Navigates to the result and draws a temporary distinct highlight.
  Future<void> goToSearchResult(String cfi);

  Future<void> clearSearchHighlight();

  Widget buildView(BuildContext context);

  void dispose();
}
