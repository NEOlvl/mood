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
    this.tocItemId,
    this.chapterPage,
    this.chapterTotalPages,
  });

  final String cfi;
  final double fraction;
  final int chapterIndex;
  final int chapterCount;
  final String chapterTitle;

  /// Stable pre-order identifier of the single TOC item resolved by foliate
  /// for this location. This is intentionally separate from [chapterIndex],
  /// which is the spine section index and cannot be used as a TOC row index.
  final int? tocItemId;
  final int page;
  final int totalPages;

  /// Best-effort 1-based page coordinates inside the current chapter.
  /// EPUB pagination is synthesized by the renderer, so these can be absent
  /// when the engine cannot estimate them.
  final int? chapterPage;
  final int? chapterTotalPages;
}

class ReaderTocItem {
  const ReaderTocItem({
    required this.label,
    required this.href,
    required this.depth,
    this.id,
  });

  final String label;
  final String href;
  final int depth;

  /// Pre-order identifier assigned by foliate while preparing TOC progress.
  /// Ids are stable for one opened book and match the flattened row order.
  final int? id;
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

class ReaderSelectionRect {
  const ReaderSelectionRect({
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });

  final double left;
  final double top;
  final double right;
  final double bottom;

  double get width => right - left;
  double get height => bottom - top;
}

class ReaderSelection {
  const ReaderSelection({
    required this.cfi,
    required this.text,
    required this.chapterIndex,
    this.chapterTitle,
    this.tocItemId,
    this.rect,
  });

  final String cfi;
  final String text;
  final int chapterIndex;

  /// Chapter label resolved from the selection range itself. The currently
  /// visible page can belong to a parent or neighbouring TOC entry, so the
  /// bookmark editor must prefer this range-accurate label when present.
  final String? chapterTitle;

  /// Pre-order identifier of the TOC item resolved for the selection range.
  final int? tocItemId;

  /// Host-coordinate bounding box of the selected range inside the reader
  /// WebView, when the bridge was able to measure it.
  final ReaderSelectionRect? rect;
}

class ReaderHighlight {
  const ReaderHighlight({required this.id, required this.cfi, this.color});

  final String id;
  final String cfi;

  /// Nullable persisted bookmark color. Null means the classic highlight.
  final String? color;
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
