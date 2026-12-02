import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:mood/application/reader/pdf_engine.dart';
import 'package:mood/application/reader/pdf_location.dart';
import 'package:mood/presentation/theme/reader_theme_tokens.dart';
import 'package:mood/presentation/utils/color_utils.dart';
import 'package:pdfrx/pdfrx.dart';

void _pdfLog(String message) {
  debugPrint('[MoodPdf] $message');
}

/// pdfrx-backed PDF engine.
///
/// API choices (pdfrx 3.1.0, see pub.dev/documentation/pdfrx):
/// - paging: `PdfViewerParams(layoutStrategy: SequentialPagesLayout(scrollDirection:
///   Axis.horizontal, fitMode: PdfFitMode.fit), paging: PdfPaging())` — one page
///   per screen, horizontal flips, pinch zoom still enabled (pdfrx handles both).
/// - theme: `PdfViewerParams.pageImageColorFilter` — a ColorFilter applied only
///   to the rendered page image (selection/highlights stay unfiltered).
/// - selection: `PdfTextSelectionParams(enabled:, onTextSelectionChange:)`; ranges
///   via `PdfTextSelection.getSelectedTextRanges()` with per-line rects derived
///   from `PdfPageText.charRects` clustered by line.
/// - taps: `PdfViewerParams.onGeneralTap` — tap zones (left/right/center) in
///   viewer coordinates; returns true so the viewer does not treat it as a link tap.
/// - highlights: `PdfViewerParams.pageOverlaysBuilder` — widgets positioned over
///   the page in page coordinates.
class PdfrxPdfEngineController implements PdfEngineController {
  PdfrxPdfEngineController();

  final _relocations = StreamController<PdfRelocateEvent>.broadcast();
  final _readyEvents = StreamController<PdfReadyEvent>.broadcast();
  final _errors = StreamController<PdfEngineException>.broadcast();
  final _centerTaps = StreamController<void>.broadcast();
  final _selections = StreamController<PdfSelectionInfo?>.broadcast();
  final _highlightTaps = StreamController<String>.broadcast();

  final _controller = PdfViewerController();

  String? _filePath;
  int _initialPage = 1;
  ReaderThemeKind _themeKind = ReaderThemeKind.light;
  List<PdfOutlineItem> _outline = const [];
  List<PdfHighlight> _highlights = const [];
  int _pageCount = 0;
  int _currentPage = 1;
  bool _ready = false;
  int _searchGeneration = 0;
  PdfHighlight? _searchHighlight;
  int _overlayBuildTick = 0;
  final _overlayTick = StreamController<int>.broadcast();
  final _searchResults = StreamController<List<PdfSearchItem>>.broadcast();
  final _searchDone = StreamController<bool>.broadcast();

  @override
  Stream<PdfRelocateEvent> get relocations => _relocations.stream;

  @override
  Stream<PdfReadyEvent> get readyEvents => _readyEvents.stream;

  @override
  Stream<PdfEngineException> get errors => _errors.stream;

  @override
  Stream<void> get centerTaps => _centerTaps.stream;

  @override
  Stream<PdfSelectionInfo?> get selections => _selections.stream;

  @override
  Stream<String> get highlightTaps => _highlightTaps.stream;

  @override
  Stream<List<PdfSearchItem>> get searchResults => _searchResults.stream;

  @override
  Stream<bool> get searchDoneEvents => _searchDone.stream;

  @override
  Future<void> openBook(String filePath, {int initialPage = 1}) async {
    _loadStopwatch.reset();
    _loadStopwatch.start();
    _stage = 'validating';
    _pdfLog('openBook: $filePath (initialPage: $initialPage)');
    final validationError = await _validatePdfFile(filePath);
    if (validationError != null) {
      _pdfLog('validation failed: $validationError');
      if (!_errors.isClosed) {
        _errors.add(PdfEngineException(validationError));
      }
      return;
    }
    _filePath = filePath;
    _initialPage = initialPage;
    _currentPage = initialPage;
    _ready = false;
    _stage = 'viewer-build';
    _overlayBuildTick++;
    _overlayTick.add(_overlayBuildTick);
    _startWatchdog(filePath);
  }

  // --- load diagnostics -----------------------------------------------------

  final _loadStopwatch = Stopwatch();
  String _stage = 'idle';
  Timer? _watchdog;

  /// Marks the load stage; used by the watchdog error report.
  void _markStage(String stage) {
    if (_ready) {
      return;
    }
    _stage = stage;
  }

  void _startWatchdog(String filePath) {
    _watchdog?.cancel();
    _watchdog = Timer(const Duration(seconds: 10), () {
      if (_ready || _errors.isClosed) {
        return;
      }
      var sizeDescription = 'unknown size';
      try {
        sizeDescription = '${File(filePath).lengthSync()} bytes';
      } catch (_) {
        // keep the watchdog message readable even if stat fails
      }
      _pdfLog(
        'watchdog: document not ready after '
        '${_loadStopwatch.elapsedMilliseconds} ms (stage: $_stage)',
      );
      _errors.add(
        PdfEngineException(
          'PDF load timed out after '
          '${_loadStopwatch.elapsed.inSeconds} s (stage: $_stage, '
          '$sizeDescription): $filePath',
        ),
      );
    });
  }

  Future<String?> _validatePdfFile(String path) async {
    try {
      final file = File(path);
      if (!await file.exists()) {
        return 'PDF file is missing: $path';
      }
      final length = await file.length();
      if (length <= 0) {
        return 'PDF file is empty (0 bytes): $path';
      }
      final header = await file
          .openRead(0, 5)
          .expand((chunk) => chunk)
          .toList();
      const signature = [0x25, 0x50, 0x44, 0x46, 0x2D]; // %PDF-
      var valid = header.length >= signature.length;
      if (valid) {
        for (var index = 0; index < signature.length; index++) {
          if (header[index] != signature[index]) {
            valid = false;
            break;
          }
        }
      }
      if (!valid) {
        final hex = header
            .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
            .join(' ');
        return 'PDF file has an invalid signature '
            '($length bytes, header: $hex): $path';
      }
    } catch (error) {
      return 'PDF file validation failed for $path: $error';
    }
    return null;
  }

  Future<void> _onDocumentReady(PdfDocument document) async {
    if (_ready) {
      return;
    }
    _markStage('document-ready-callback');
    _pdfLog(
      'document ready: pages.length=${document.pages.length} '
      '(${_loadStopwatch.elapsedMilliseconds} ms)',
    );
    _ready = true;
    _watchdog?.cancel();
    _pageCount = document.pages.length;
    try {
      final outlineNodes = await document.loadOutline();
      _outline = [
        for (final node in outlineNodes)
          if (node.dest != null)
            PdfOutlineItem(
              title: node.title.trim().isEmpty ? '…' : node.title.trim(),
              page: node.dest!.pageNumber,
              depth: 0,
            ),
      ];
    } catch (_) {
      _outline = const [];
    }

    var hasText = true;
    try {
      final text = await document.pages.first.loadText();
      hasText = (text?.fullText.trim().isNotEmpty ?? false);
      if (!hasText && document.pages.length > 1) {
        final second = await document.pages[1].loadText();
        hasText = (second?.fullText.trim().isNotEmpty ?? false);
      }
    } catch (_) {
      hasText = false;
    }

    if (!_readyEvents.isClosed) {
      _readyEvents.add(
        PdfReadyEvent(
          title: '',
          pageCount: _pageCount,
          outline: _outline,
          hasTextLayer: hasText,
        ),
      );
    }
    _emitRelocate(_controller.pageNumber ?? _initialPage);
  }

  void _emitRelocate(int page) {
    if (_relocations.isClosed || page < 1) {
      return;
    }
    _currentPage = page;
    var chapterIndex = 0;
    var chapterTitle = '';
    for (var index = 0; index < _outline.length; index++) {
      if (_outline[index].page <= page) {
        chapterIndex = index;
        chapterTitle = _outline[index].title;
      }
    }
    _relocations.add(
      PdfRelocateEvent(
        page: page,
        pageCount: _pageCount,
        chapterIndex: chapterIndex,
        chapterTitle: chapterTitle,
      ),
    );
  }

  @override
  Future<void> applyThemeKind(ReaderThemeKind kind) async {
    if (_themeKind == kind) {
      return;
    }
    _themeKind = kind;
    // pdfrx applies pageImageColorFilter only when painting freshly rendered
    // tiles; already cached page bitmaps are not re-filtered by a params-only
    // rebuild. The theme therefore participates in the viewer key so the
    // viewer is recreated and re-renders every page with the new filter.
    // The current page becomes the new initial page so the position survives
    // the recreation.
    _initialPage = _currentPage;
    _overlayBuildTick++;
    if (!_overlayTick.isClosed) {
      _overlayTick.add(_overlayBuildTick);
    }
  }

  @override
  Future<void> goToPage(int page) async {
    if (!_ready || _pageCount == 0) {
      return;
    }
    final clamped = page.clamp(1, _pageCount);
    await _controller.goToPage(
      pageNumber: clamped,
      duration: const Duration(milliseconds: 180),
    );
  }

  @override
  Future<void> goToFraction(double fraction) async {
    if (_pageCount == 0) {
      return;
    }
    final page = (fraction * (_pageCount - 1)).round() + 1;
    await goToPage(page);
  }

  @override
  Future<void> next() => goToPage(_currentPage + 1);

  @override
  Future<void> prev() => goToPage(_currentPage - 1);

  @override
  Future<void> setHighlights(List<PdfHighlight> highlights) async {
    _highlights = highlights;
    _overlayBuildTick++;
    if (!_overlayTick.isClosed) {
      _overlayTick.add(_overlayBuildTick);
    }
  }

  @override
  Future<void> flashHighlight(String bookmarkId) async {
    // the overlay rects are persistent, so a jump already reveals the
    // highlight; no extra flash animation for now
  }

  @override
  Future<void> clearSelection() async {
    try {
      await _controller.textSelectionDelegate.clearTextSelection();
    } catch (_) {
      // viewer not ready yet
    }
  }

  bool _handleGeneralTap(
    BuildContext context,
    PdfViewerController controller,
    PdfViewerGeneralTapHandlerDetails details,
  ) {
    if (details.type != PdfViewerGeneralTapType.tap) {
      return false;
    }
    if (details.tapOn == PdfViewerPart.selectedText) {
      return false;
    }
    final width = controller.viewSize.width;
    if (width <= 0) {
      return false;
    }
    final x = details.localPosition.dx / width;
    if (x < 0.3) {
      unawaited(prev());
    } else if (x > 0.7) {
      unawaited(next());
    } else {
      if (!_centerTaps.isClosed) {
        _centerTaps.add(null);
      }
    }
    return true;
  }

  void _onSelectionChange(PdfTextSelection selection) {
    if (_selections.isClosed) {
      return;
    }
    if (!selection.hasSelectedText) {
      _selections.add(null);
      return;
    }
    unawaited(_reportSelection(selection));
  }

  Future<void> _reportSelection(PdfTextSelection selection) async {
    try {
      final ranges = await selection.getSelectedTextRanges();
      if (ranges.isEmpty) {
        return;
      }
      final first = ranges.first;
      final pageText = first.pageText;
      final document = _controller.document;
      final pageIndex = first.pageNumber - 1;
      if (pageIndex < 0 || pageIndex >= document.pages.length) {
        return;
      }
      final page = document.pages[pageIndex];
      final pageWidth = page.width;
      final pageHeight = page.height;
      if (pageWidth <= 0 || pageHeight <= 0) {
        return;
      }
      final buffer = StringBuffer();
      final rects = <PdfNormRect>[];
      for (final range in ranges) {
        if (range.pageNumber != first.pageNumber) {
          // keep fragment bookmarks single-page: multi-page selections are
          // clipped to the first page
          break;
        }
        if (buffer.isNotEmpty) {
          buffer.write(' ');
        }
        buffer.write(range.text.trim());
        rects.addAll(_lineRects(range, pageText, pageWidth, pageHeight));
      }
      final text = buffer.toString().trim();
      if (text.isEmpty || rects.isEmpty) {
        return;
      }
      if (!_selections.isClosed) {
        _selections.add(
          PdfSelectionInfo(text: text, page: first.pageNumber, rects: rects),
        );
      }
    } catch (_) {
      // selection geometry unavailable — ignore
    }
  }

  List<PdfNormRect> _lineRects(
    PdfPageTextRange range,
    PdfPageText pageText,
    double pageWidth,
    double pageHeight,
  ) {
    final start = range.start.clamp(0, pageText.charRects.length);
    final end = range.end.clamp(start, pageText.charRects.length);
    if (end <= start) {
      return const [];
    }
    final lines = <PdfRect>[];
    var lineLeft = double.infinity;
    var lineTop = double.infinity;
    var lineRight = double.negativeInfinity;
    var lineBottom = double.negativeInfinity;
    var prevBottom = double.nan;
    void flush() {
      if (lineLeft.isFinite) {
        lines.add(PdfRect(lineLeft, lineTop, lineRight, lineBottom));
      }
      lineLeft = double.infinity;
      lineTop = double.infinity;
      lineRight = double.negativeInfinity;
      lineBottom = double.negativeInfinity;
    }

    for (var index = start; index < end; index++) {
      final rect = pageText.charRects[index];
      final lineBreak = !prevBottom.isNaN && (rect.top - prevBottom).abs() > 2;
      if (lineBreak) {
        flush();
      }
      lineLeft = lineLeft < rect.left ? lineLeft : rect.left;
      lineTop = lineTop < rect.top ? lineTop : rect.top;
      lineRight = lineRight > rect.right ? lineRight : rect.right;
      lineBottom = lineBottom > rect.bottom ? lineBottom : rect.bottom;
      prevBottom = rect.bottom;
    }
    flush();
    return [
      for (final rect in lines)
        if (rect.width > 0 && rect.height > 0)
          PdfNormRect(
            x: (rect.left / pageWidth).clamp(0.0, 1.0),
            y: (rect.top / pageHeight).clamp(0.0, 1.0),
            width: (rect.width / pageWidth).clamp(0.0, 1.0),
            height: (rect.height / pageHeight).clamp(0.0, 1.0),
          ),
    ];
  }

  ColorFilter? _colorFilterForTheme() {
    return switch (_themeKind) {
      ReaderThemeKind.light => null,
      ReaderThemeKind.sepia => const ColorFilter.matrix([
        0.393,
        0.769,
        0.189,
        0,
        12,
        0.349,
        0.686,
        0.168,
        0,
        8,
        0.272,
        0.534,
        0.131,
        0,
        2,
        0,
        0,
        0,
        1,
        0,
      ]),
      ReaderThemeKind.dark => const ColorFilter.matrix([
        -0.85,
        0,
        0,
        0,
        235,
        0,
        -0.85,
        0,
        0,
        225,
        0,
        0,
        -0.85,
        0,
        215,
        0,
        0,
        0,
        1,
        0,
      ]),
    };
  }

  @override
  Future<void> startSearch(String query) async {
    final generation = ++_searchGeneration;
    final document = _controller.isReady ? _controller.document : null;
    if (document == null) {
      if (!_searchDone.isClosed) {
        _searchDone.add(false);
      }
      return;
    }
    final needle = query.toLowerCase();
    const contextLength = 50;
    const maxResults = 300;
    var count = 0;
    var capped = false;
    var pagesSinceYield = 0;
    outer:
    for (final page in document.pages) {
      if (_searchGeneration != generation) {
        return; // cancelled / superseded
      }
      // loadText already awaits per page; still yield explicitly every few
      // pages so a 500+ page scan never starves the UI of frames
      if (++pagesSinceYield >= 20) {
        pagesSinceYield = 0;
        await Future<void>.delayed(Duration.zero);
      }
      PdfPageRawText? text;
      try {
        text = await page.loadText();
      } catch (_) {
        continue;
      }
      final fullText = text?.fullText ?? '';
      if (fullText.isEmpty) {
        continue;
      }
      final normalized = fullText.replaceAll('\n', ' ');
      final lowered = normalized.toLowerCase();
      final batch = <PdfSearchItem>[];
      var from = 0;
      while (true) {
        final hit = lowered.indexOf(needle, from);
        if (hit < 0) {
          break;
        }
        if (count >= maxResults) {
          capped = true;
          break outer;
        }
        count++;
        final preStart = hit - contextLength < 0 ? 0 : hit - contextLength;
        final postEnd = hit + needle.length + contextLength;
        batch.add(
          PdfSearchItem(
            page: page.pageNumber,
            pre:
                (preStart == 0 ? '' : '…') +
                normalized.substring(preStart, hit).trimLeft(),
            match: normalized.substring(hit, hit + needle.length),
            post:
                normalized
                    .substring(
                      hit + needle.length,
                      postEnd > normalized.length ? normalized.length : postEnd,
                    )
                    .trimRight() +
                (postEnd < normalized.length ? '…' : ''),
          ),
        );
        from = hit + needle.length;
      }
      if (batch.isNotEmpty && !_searchResults.isClosed) {
        _searchResults.add(batch);
      }
    }
    if (_searchGeneration == generation && !_searchDone.isClosed) {
      _searchDone.add(capped);
    }
  }

  @override
  Future<void> cancelSearch() async {
    _searchGeneration++;
  }

  @override
  Future<void> goToSearchResult(int page, String match) async {
    await goToPage(page);
    // mark the match with a temporary overlay band: we don't know the exact
    // rect without re-scanning the page, so scan it once more
    final document = _controller.isReady ? _controller.document : null;
    if (document == null || page < 1 || page > document.pages.length) {
      return;
    }
    try {
      final pageText = await document.pages[page - 1].loadText();
      final rects = pageText?.charRects ?? [];
      final fullText = pageText?.fullText ?? '';
      final hit = fullText.toLowerCase().indexOf(match.toLowerCase());
      if (hit >= 0 && hit + match.length <= rects.length) {
        final pdfPage = document.pages[page - 1];
        var left = double.infinity;
        var top = double.infinity;
        var right = double.negativeInfinity;
        var bottom = double.negativeInfinity;
        for (var i = hit; i < hit + match.length && i < rects.length; i++) {
          final r = rects[i];
          if (r.left < left) left = r.left;
          if (r.top < top) top = r.top;
          if (r.right > right) right = r.right;
          if (r.bottom > bottom) bottom = r.bottom;
        }
        if (left.isFinite && pdfPage.width > 0 && pdfPage.height > 0) {
          _searchHighlight = PdfHighlight(
            id: '__search__',
            location: PdfLocation(
              page: page,
              rects: [
                PdfNormRect(
                  x: (left / pdfPage.width).clamp(0.0, 1.0),
                  y: (top / pdfPage.height).clamp(0.0, 1.0),
                  width: ((right - left) / pdfPage.width).clamp(0.0, 1.0),
                  height: ((bottom - top) / pdfPage.height).clamp(0.0, 1.0),
                ),
              ],
            ),
            color: '#8F4E55',
          );
          _overlayBuildTick++;
          if (!_overlayTick.isClosed) {
            _overlayTick.add(_overlayBuildTick);
          }
        }
      }
    } catch (_) {
      // geometry unavailable — navigation still happened
    }
  }

  @override
  Future<void> clearSearchHighlight() async {
    if (_searchHighlight == null) {
      return;
    }
    _searchHighlight = null;
    _overlayBuildTick++;
    if (!_overlayTick.isClosed) {
      _overlayTick.add(_overlayBuildTick);
    }
  }

  @override
  Widget buildView(BuildContext context) {
    final tokens = ReaderThemeTokens.forKind(_themeKind);
    // The StreamBuilder must exist even before `openBook` assigns the path:
    // `openBook` is triggered from a post-frame callback, so the first screen
    // build usually happens while `_filePath` is still null. Returning an
    // empty widget here meant nothing ever rebuilt the screen once the path
    // did arrive — the viewer was never created and the page stayed blank
    // forever. Inside the builder the current tick is irrelevant, but the
    // stream event is what reconstructs the viewer once the path is set.
    return StreamBuilder<int>(
      stream: _overlayTick.stream,
      initialData: _overlayBuildTick,
      builder: (context, snapshot) {
        final path = _filePath;
        if (path == null) {
          return const SizedBox.shrink();
        }
        return PdfViewer.file(
          path,
          key: ValueKey('$path-$_initialPage-${_themeKind.name}'),
          controller: _controller,
          initialPageNumber: _initialPage,
          passwordProvider: () async => null,
          params: PdfViewerParams(
            backgroundColor: tokens.background,
            layoutStrategy: const SequentialPagesLayout(
              scrollDirection: Axis.horizontal,
              fitMode: PdfFitMode.fit,
            ),
            paging: const PdfPaging(),
            pageImageColorFilter: _colorFilterForTheme(),
            panEnabled: true,
            scaleEnabled: true,
            onGeneralTap: _handleGeneralTap,
            onPageChanged: (pageNumber) {
              if (pageNumber != null) {
                _emitRelocate(pageNumber);
              }
            },
            onDocumentChanged: (document) {
              _markStage(
                document == null
                    ? 'document-cleared'
                    : 'document-changed(pages=${document.pages.length})',
              );
              if (document != null) {
                unawaited(_onDocumentReady(document));
              }
            },
            onDocumentLoadFinished: (documentRef, loadSucceeded) {
              _markStage('load-finished(succeeded=$loadSucceeded)');
              if (!loadSucceeded && !_errors.isClosed) {
                final listenable = documentRef.resolveListenable();
                final error = listenable.error;
                var sizeDescription = 'unknown size';
                try {
                  sizeDescription = '${File(path).lengthSync()} bytes';
                } catch (_) {
                  // keep the original load error readable even if stat fails
                }
                _watchdog?.cancel();
                _errors.add(
                  PdfEngineException(
                    'PDF load failed ($sizeDescription): '
                    '${error ?? 'unknown pdfium error'}',
                  ),
                );
              }
            },
            textSelectionParams: PdfTextSelectionParams(
              enabled: true,
              onTextSelectionChange: _onSelectionChange,
            ),
            pageOverlaysBuilder: (context, pageRectInViewer, page) {
              return _buildHighlightsOverlay(page.pageNumber, tokens);
            },
          ),
        );
      },
    );
  }

  List<Widget> _buildHighlightsOverlay(
    int pageNumber,
    ReaderThemeTokens tokens,
  ) {
    final entries = <(PdfHighlight, Color)>[];
    final searchHl = _searchHighlight;
    if (searchHl != null && searchHl.location.page == pageNumber) {
      entries.add((searchHl, const Color(0xFF8F4E55)));
    }
    for (final highlight in _highlights) {
      if (highlight.location.page != pageNumber) {
        continue;
      }
      entries.add((
        highlight,
        highlight.color == null
            ? tokens.primary
            : parseMoodColor(highlight.color!) ?? tokens.primary,
      ));
    }
    if (entries.isEmpty) {
      return const [];
    }
    return [
      LayoutBuilder(
        builder: (context, constraints) {
          return Stack(
            children: [
              for (final (highlight, color) in entries)
                for (final rect in highlight.location.rects)
                  Positioned(
                    left: rect.x * constraints.maxWidth,
                    top: rect.y * constraints.maxHeight,
                    width: rect.width * constraints.maxWidth,
                    height: rect.height * constraints.maxHeight,
                    child: PdfOverlayInteractionRegion(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          if (!_highlightTaps.isClosed) {
                            _highlightTaps.add(highlight.id);
                          }
                        },
                        child: ColoredBox(color: color.withValues(alpha: 0.35)),
                      ),
                    ),
                  ),
            ],
          );
        },
      ),
    ];
  }

  @override
  void dispose() {
    _watchdog?.cancel();
    _relocations.close();
    _readyEvents.close();
    _errors.close();
    _centerTaps.close();
    _selections.close();
    _highlightTaps.close();
    _overlayTick.close();
    _searchResults.close();
    _searchDone.close();
  }
}
