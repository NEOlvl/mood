import 'package:flutter/widgets.dart';
import 'package:mood/application/reader/pdf_location.dart';
import 'package:mood/domain/entities/reader_settings.dart';

class PdfRelocateEvent {
  const PdfRelocateEvent({
    required this.page,
    required this.pageCount,
    required this.chapterIndex,
    required this.chapterTitle,
  });

  /// 1-based current page.
  final int page;
  final int pageCount;

  /// Outline entry index the current page belongs to, 0 when unknown.
  final int chapterIndex;
  final String chapterTitle;
}

class PdfOutlineItem {
  const PdfOutlineItem({
    required this.title,
    required this.page,
    required this.depth,
  });

  final String title;

  /// 1-based target page.
  final int page;
  final int depth;
}

class PdfReadyEvent {
  const PdfReadyEvent({
    required this.title,
    required this.pageCount,
    required this.outline,
    required this.hasTextLayer,
  });

  final String title;
  final int pageCount;
  final List<PdfOutlineItem> outline;

  /// False when no text could be extracted (scanned document).
  final bool hasTextLayer;
}

class PdfSelectionInfo {
  const PdfSelectionInfo({
    required this.text,
    required this.page,
    required this.rects,
  });

  final String text;

  /// 1-based page the selection starts on.
  final int page;

  /// Selection rectangles normalized to 0..1 page coordinates.
  final List<PdfNormRect> rects;

  PdfLocation toLocation() => PdfLocation(page: page, rects: rects);
}

class PdfHighlight {
  const PdfHighlight({
    required this.id,
    required this.location,
    required this.color,
  });

  final String id;
  final PdfLocation location;
  final String color;
}

class PdfEngineException implements Exception {
  const PdfEngineException(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract interface class PdfEngineController {
  Stream<PdfRelocateEvent> get relocations;

  Stream<PdfReadyEvent> get readyEvents;

  Stream<PdfEngineException> get errors;

  Stream<void> get centerTaps;

  Stream<PdfSelectionInfo?> get selections;

  Stream<String> get highlightTaps;

  Future<void> openBook(String filePath, {int initialPage = 1});

  Future<void> applyThemeKind(ReaderThemeKind kind);

  Future<void> goToPage(int page);

  Future<void> goToFraction(double fraction);

  Future<void> next();

  Future<void> prev();

  Future<void> setHighlights(List<PdfHighlight> highlights);

  /// Flashes the highlight of the bookmark at [location] (used after jumps).
  Future<void> flashHighlight(String bookmarkId);

  Future<void> clearSelection();

  Widget buildView(BuildContext context);

  void dispose();
}
