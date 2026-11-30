import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/application/library/library_providers.dart';
import 'package:mood/application/reader/pdf_engine.dart';
import 'package:mood/application/reader/pdf_location.dart';
import 'package:mood/application/reader/pdf_providers.dart';
import 'package:mood/application/reader/progress_saver.dart';
import 'package:mood/application/reader/reader_providers.dart';
import 'package:mood/domain/entities/bookmark.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/components/mood_empty_state.dart';
import 'package:mood/presentation/components/mood_toast.dart';
import 'package:mood/presentation/screens/reader/reader_bookmark_sheets.dart';
import 'package:mood/presentation/screens/reader/reader_screen.dart';
import 'package:mood/presentation/screens/reader/reader_search_sheet.dart';
import 'package:mood/presentation/screens/reader/reader_sheets.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';
import 'package:mood/presentation/theme/reader_theme_tokens.dart';
import 'package:uuid/uuid.dart';

class PdfReaderScreen extends ConsumerStatefulWidget {
  const PdfReaderScreen({required this.bookId, super.key, this.initialCfi});

  final String bookId;
  final String? initialCfi;

  @override
  ConsumerState<PdfReaderScreen> createState() => _PdfReaderScreenState();
}

enum _PdfSheetMode { none, toc, view, bookmarks, editor, search }

const _bookmarkPalette = ['#D9A9A6', '#F0CBA0', '#A96673', '#8F4E55'];

class _PdfReaderScreenState extends ConsumerState<PdfReaderScreen> {
  late final PdfEngineController _engine;
  late final ReadingProgressSaver _progressSaver;
  final _subscriptions = <StreamSubscription<dynamic>>[];

  bool _barsVisible = true;
  bool _opened = false;
  bool _failed = false;
  bool _sliderActive = false;
  bool _scanToastShown = false;
  String _chapterTitle = '';
  String _bookTitle = '';
  int _chapterIndex = 0;
  int _page = 1;
  int _pageCount = 0;
  double _fraction = 0;
  List<PdfOutlineItem> _outline = const [];
  _PdfSheetMode _sheetMode = _PdfSheetMode.none;
  PdfSelectionInfo? _selection;
  bool _selectionPillVisible = false;
  Bookmark? _editingBookmark;
  late final ReaderSearchController _searchController = ReaderSearchController(
    startSearch: _engine.startSearch,
    cancelSearch: _engine.cancelSearch,
  );
  int _searchOriginPage = 1;
  bool _searchReturnBarVisible = false;
  bool _scanWithoutText = false;

  @override
  void initState() {
    super.initState();
    _engine = ref.read(pdfEngineFactoryProvider)();
    _progressSaver = ReadingProgressSaver(
      bookId: widget.bookId,
      repository: ref.read(libraryRepositoryProvider),
    );
    _subscriptions.add(_engine.relocations.listen(_onRelocate));
    _subscriptions.add(
      _engine.readyEvents.listen((event) {
        if (!mounted) {
          return;
        }
        setState(() {
          _outline = event.outline;
          _pageCount = event.pageCount;
        });
        _scanWithoutText = !event.hasTextLayer;
        if (!event.hasTextLayer && !_scanToastShown) {
          _scanToastShown = true;
          final l10n = AppLocalizations.of(context);
          MoodToast.show(context, l10n.pdfScanNoTextToast);
        }
        unawaited(_updateTotalLocations(event.pageCount));
      }),
    );
    _subscriptions.add(
      _engine.errors.listen((error) {
        if (!mounted) {
          return;
        }
        setState(() => _failed = true);
      }),
    );
    _subscriptions.add(
      _engine.centerTaps.listen((_) {
        if (!mounted) {
          return;
        }
        setState(() => _barsVisible = !_barsVisible);
      }),
    );
    _subscriptions.add(
      _engine.selections.listen((selection) {
        if (!mounted) {
          return;
        }
        setState(() {
          _selection = selection;
          if (selection != null) {
            _selectionPillVisible = true;
          }
        });
      }),
    );
    _subscriptions.add(
      _engine.highlightTaps.listen((bookmarkId) {
        if (!mounted) {
          return;
        }
        _openEditorForBookmarkId(bookmarkId);
      }),
    );
    _subscriptions.add(
      _engine.searchResults.listen((batch) {
        _searchController.addBatch([
          for (final item in batch)
            SearchUiItem(
              target: 'pdf:${item.page}',
              pre: item.pre,
              match: item.match,
              post: item.post,
              chapterTitle: '',
              page: item.page,
            ),
        ]);
      }),
    );
    _subscriptions.add(
      _engine.searchDoneEvents.listen((capped) {
        _searchController.markDone(capped: capped);
      }),
    );
  }

  List<Bookmark> get _bookmarks =>
      ref.read(bookmarksForBookProvider(widget.bookId)).asData?.value ??
      const [];

  Future<void> _updateTotalLocations(int pageCount) async {
    final repository = ref.read(libraryRepositoryProvider);
    final book = await repository.watchBook(widget.bookId).first;
    if (book != null && book.totalLocations != pageCount && pageCount > 0) {
      await repository.upsertBook(book.copyWith(totalLocations: pageCount));
    }
  }

  void _pushHighlights(List<Bookmark> bookmarks) {
    unawaited(
      _engine.setHighlights([
        for (final bookmark in bookmarks)
          if (bookmark.quoteText != null &&
              PdfLocation.parse(bookmark.location)?.isFragment == true)
            PdfHighlight(
              id: bookmark.id,
              location: PdfLocation.parse(bookmark.location)!,
              color: bookmark.color,
            ),
      ]),
    );
  }

  void _openEditorForBookmarkId(String bookmarkId) {
    final bookmark = _bookmarks
        .where((item) => item.id == bookmarkId)
        .firstOrNull;
    if (bookmark == null) {
      final l10n = AppLocalizations.of(context);
      MoodToast.show(context, l10n.bookmarkNotFoundToast);
      return;
    }
    setState(() {
      _editingBookmark = bookmark;
      _sheetMode = _PdfSheetMode.editor;
    });
  }

  String _defaultTitle(String? quoteText) {
    final quote = quoteText?.trim() ?? '';
    if (quote.isNotEmpty) {
      return quote.length <= 40 ? quote : '${quote.substring(0, 40)}…';
    }
    return _chapterTitle.isNotEmpty ? _chapterTitle : _bookTitle;
  }

  Future<void> _saveEditor(String title, String note) async {
    final l10n = AppLocalizations.of(context);
    final repository = ref.read(bookmarkRepositoryProvider);
    final now = DateTime.now().toUtc();
    final editing = _editingBookmark;
    if (editing != null) {
      await repository.upsertBookmark(
        Bookmark(
          id: editing.id,
          bookId: editing.bookId,
          chapterIndex: editing.chapterIndex,
          location: editing.location,
          color: editing.color,
          createdAt: editing.createdAt,
          updatedAt: now,
          quoteText: editing.quoteText,
          title: title.isNotEmpty ? title : _defaultTitle(editing.quoteText),
          note: note.isNotEmpty ? note : null,
          page: editing.page,
          chapterTitle: editing.chapterTitle,
        ),
      );
      if (mounted) {
        MoodToast.show(context, l10n.bookmarkUpdatedToast);
      }
    } else {
      final selection = _selection;
      if (selection == null) {
        return;
      }
      final existing = _bookmarks;
      await repository.upsertBookmark(
        Bookmark(
          id: const Uuid().v7(),
          bookId: widget.bookId,
          chapterIndex: _chapterIndex,
          location: selection.toLocation().format(),
          color: _bookmarkPalette[existing.length % _bookmarkPalette.length],
          createdAt: now,
          updatedAt: now,
          quoteText: selection.text,
          title: title.isNotEmpty ? title : _defaultTitle(selection.text),
          note: note.isNotEmpty ? note : null,
          page: selection.page,
          chapterTitle: _chapterTitle.isNotEmpty ? _chapterTitle : null,
        ),
      );
      if (mounted) {
        MoodToast.show(context, l10n.bookmarkSavedToast);
      }
      unawaited(_engine.clearSelection());
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _sheetMode = _PdfSheetMode.none;
      _editingBookmark = null;
    });
    _pushHighlights(_bookmarks);
  }

  Future<void> _deleteEditingBookmark() async {
    final l10n = AppLocalizations.of(context);
    final editing = _editingBookmark;
    if (editing == null) {
      return;
    }
    await ref.read(bookmarkRepositoryProvider).deleteBookmark(editing.id);
    if (!mounted) {
      return;
    }
    MoodToast.show(context, l10n.bookmarkDeletedToast);
    setState(() {
      _sheetMode = _PdfSheetMode.none;
      _editingBookmark = null;
    });
    _pushHighlights(_bookmarks);
  }

  String get _currentPageLocation => 'pdf:$_page';

  Bookmark? get _pageBookmark {
    for (final bookmark in _bookmarks) {
      if (bookmark.quoteText == null &&
          bookmark.location == _currentPageLocation) {
        return bookmark;
      }
    }
    return null;
  }

  Future<void> _togglePageBookmark() async {
    final l10n = AppLocalizations.of(context);
    final repository = ref.read(bookmarkRepositoryProvider);
    final existing = _pageBookmark;
    if (existing != null) {
      await repository.deleteBookmark(existing.id);
      if (mounted) {
        MoodToast.show(context, l10n.pageBookmarkRemovedToast);
      }
    } else {
      final now = DateTime.now().toUtc();
      final count = _bookmarks.length;
      await repository.upsertBookmark(
        Bookmark(
          id: const Uuid().v7(),
          bookId: widget.bookId,
          chapterIndex: _chapterIndex,
          location: _currentPageLocation,
          color: _bookmarkPalette[count % _bookmarkPalette.length],
          createdAt: now,
          updatedAt: now,
          title: _chapterTitle.isNotEmpty ? _chapterTitle : _bookTitle,
          page: _page,
          chapterTitle: _chapterTitle.isNotEmpty ? _chapterTitle : null,
        ),
      );
      if (mounted) {
        MoodToast.show(context, l10n.pageBookmarkAddedToast);
      }
    }
  }

  void _onRelocate(PdfRelocateEvent event) {
    if (!mounted) {
      return;
    }
    setState(() {
      if (event.chapterTitle.isNotEmpty) {
        _chapterTitle = event.chapterTitle;
      }
      _selectionPillVisible = false;
      _chapterIndex = event.chapterIndex;
      _page = event.page;
      _pageCount = event.pageCount;
      if (!_sliderActive) {
        _fraction = event.pageCount > 1
            ? (event.page - 1) / (event.pageCount - 1)
            : 0;
      }
    });
    _progressSaver.schedule(
      location: 'pdf:${event.page}',
      percent: event.pageCount > 1
          ? (event.page - 1) / (event.pageCount - 1)
          : 0,
      chapterIndex: event.chapterIndex,
    );
  }

  Future<void> _openBook(String filePath) async {
    if (_opened) {
      return;
    }
    _opened = true;
    final repository = ref.read(libraryRepositoryProvider);
    var initialPage = 1;
    final jump = widget.initialCfi;
    if (jump != null && PdfLocation.isPdfLocation(jump)) {
      initialPage = PdfLocation.parse(jump)?.page ?? 1;
    } else {
      final entry = await repository.getReadingProgress(widget.bookId);
      if (entry != null && PdfLocation.isPdfLocation(entry.location)) {
        initialPage = PdfLocation.parse(entry.location)?.page ?? 1;
      }
    }
    if (!mounted) {
      return;
    }
    await repository.markOpened(widget.bookId, DateTime.now().toUtc());
    await _engine.openBook(filePath, initialPage: initialPage);
  }

  void _jumpToSearchResult(SearchUiItem item) {
    final location = PdfLocation.parse(item.target);
    if (location != null) {
      unawaited(_engine.goToSearchResult(location.page, item.match));
    }
    setState(() {
      _sheetMode = _PdfSheetMode.none;
      _searchReturnBarVisible = true;
    });
  }

  void _backToSearchOrigin() {
    unawaited(_engine.goToPage(_searchOriginPage));
    unawaited(_engine.clearSearchHighlight());
    unawaited(_searchController.close());
    setState(() {
      _searchReturnBarVisible = false;
      _sheetMode = _PdfSheetMode.none;
    });
  }

  void _goBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/books/${widget.bookId}');
    }
  }

  @override
  void dispose() {
    unawaited(_searchController.close());
    _searchController.dispose();
    _progressSaver.dispose();
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _engine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(readerSettingsControllerProvider);
    final tokens = ReaderThemeTokens.forKind(settings.themeKind);
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final animationDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 220);

    ref.listen(readerSettingsControllerProvider, (previous, next) {
      if (previous != next && previous?.themeKind != next.themeKind) {
        unawaited(_engine.applyThemeKind(next.themeKind));
      }
    });

    ref.listen(bookmarksForBookProvider(widget.bookId), (previous, next) {
      next.whenData(_pushHighlights);
    });
    final bookmarks =
        ref.watch(bookmarksForBookProvider(widget.bookId)).asData?.value ??
        const <Bookmark>[];

    ref.watch(bookProvider(widget.bookId)).whenData((book) {
      if (book != null) {
        _bookTitle = book.title;
        if (!_opened) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _openBook(book.filePath);
          });
        }
      }
    });

    final failed = _failed;

    return Scaffold(
      backgroundColor: tokens.background,
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: failed
                  ? const SizedBox.shrink()
                  : _engine.buildView(context),
            ),
            if (failed)
              Positioned.fill(
                child: ColoredBox(
                  color: tokens.background,
                  child: Padding(
                    padding: const EdgeInsets.all(
                      MoodLayoutTokens.screenPadding,
                    ),
                    child: MoodEmptyState(
                      title: l10n.readerOpenErrorTitle,
                      message: l10n.readerOpenErrorMessage,
                    ),
                  ),
                ),
              )
            else if (!_opened)
              Positioned.fill(
                child: ColoredBox(
                  color: tokens.background,
                  child: Center(
                    child: SizedBox(
                      width: 28,
                      height: 28,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: tokens.primary,
                      ),
                    ),
                  ),
                ),
              ),
            _buildTopBar(context, l10n, tokens, animationDuration),
            if (!failed)
              _buildBottomBar(context, l10n, tokens, animationDuration),
            if (!failed)
              ReaderSheetOverlay(
                visible: _sheetMode != _PdfSheetMode.none,
                tokens: tokens,
                animationDuration: animationDuration,
                onDismiss: () =>
                    setState(() => _sheetMode = _PdfSheetMode.none),
                child: switch (_sheetMode) {
                  _PdfSheetMode.toc =>
                    _outline.isEmpty
                        ? PdfOutlineEmptyState(tokens: tokens)
                        : PdfOutlineSheet(
                            outline: _outline,
                            currentChapterIndex: _chapterIndex,
                            tokens: tokens,
                            onItemTap: (item) {
                              setState(() => _sheetMode = _PdfSheetMode.none);
                              unawaited(_engine.goToPage(item.page));
                            },
                          ),
                  _PdfSheetMode.view => Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ReaderSheetTitle(l10n.readerViewTitle, tokens: tokens),
                      const SizedBox(height: 14),
                      ReaderThemeSwatchRow(
                        selected: settings.themeKind,
                        tokens: tokens,
                        onThemeKind: (kind) => unawaited(
                          ref
                              .read(readerSettingsControllerProvider.notifier)
                              .setThemeKind(kind),
                        ),
                      ),
                    ],
                  ),
                  _PdfSheetMode.bookmarks => ReaderBookmarksSheet(
                    title: l10n.readerBookmarksPanelTitle(_chapterIndex + 1),
                    bookmarks: [
                      ...bookmarks.where(
                        (item) => item.chapterIndex == _chapterIndex,
                      ),
                      ...bookmarks.where(
                        (item) => item.chapterIndex != _chapterIndex,
                      ),
                    ],
                    tokens: tokens,
                    emptyText: l10n.readerBookmarksEmptyChapter,
                    onJump: (bookmark) {
                      setState(() => _sheetMode = _PdfSheetMode.none);
                      final location = PdfLocation.parse(bookmark.location);
                      if (location != null) {
                        unawaited(_engine.goToPage(location.page));
                        unawaited(_engine.flashHighlight(bookmark.id));
                      }
                    },
                    onEdit: (bookmark) {
                      setState(() {
                        _editingBookmark = bookmark;
                        _sheetMode = _PdfSheetMode.editor;
                      });
                    },
                  ),
                  _PdfSheetMode.search => ReaderSearchSheet(
                    controller: _searchController,
                    tokens: tokens,
                    scanWithoutText: _scanWithoutText,
                    onJump: _jumpToSearchResult,
                  ),
                  _PdfSheetMode.editor => BookmarkEditorSheet(
                    key: ValueKey(_editingBookmark?.id ?? 'new'),
                    tokens: tokens,
                    quoteText: _editingBookmark?.quoteText ?? _selection?.text,
                    metaText: _chapterTitle,
                    initialTitle: _editingBookmark?.title ?? '',
                    initialNote: _editingBookmark?.note ?? '',
                    isEditing: _editingBookmark != null,
                    onSave: (title, note) =>
                        unawaited(_saveEditor(title, note)),
                    onCancel: () => setState(() {
                      _sheetMode = _PdfSheetMode.none;
                      _editingBookmark = null;
                    }),
                    onDelete: _editingBookmark != null
                        ? () => unawaited(_deleteEditingBookmark())
                        : null,
                  ),
                  _PdfSheetMode.none => const SizedBox.shrink(),
                },
              ),
            if (!failed &&
                _searchReturnBarVisible &&
                _sheetMode == _PdfSheetMode.none)
              Positioned(
                bottom: 148,
                left: 0,
                right: 0,
                child: SearchReturnBar(
                  tokens: tokens,
                  onBackToResults: () =>
                      setState(() => _sheetMode = _PdfSheetMode.search),
                  onBackToOrigin: _backToSearchOrigin,
                ),
              )
            else if (!failed &&
                _selectionPillVisible &&
                _sheetMode == _PdfSheetMode.none)
              Positioned(
                bottom: 148,
                left: 0,
                right: 0,
                child: Center(
                  child: Semantics(
                    button: true,
                    label: l10n.readerSelectionBookmarkButton,
                    child: Material(
                      key: const Key('selection-pill'),
                      color: tokens.primary,
                      borderRadius: BorderRadius.circular(999),
                      elevation: 6,
                      shadowColor: tokens.textPrimary.withValues(alpha: 0.28),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: () {
                          if (_selection == null) {
                            setState(() => _selectionPillVisible = false);
                            MoodToast.show(context, l10n.selectTextFirstToast);
                            return;
                          }
                          setState(() {
                            _selectionPillVisible = false;
                            _editingBookmark = null;
                            _sheetMode = _PdfSheetMode.editor;
                          });
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 9,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                LucideIcons.bookmarkPlus,
                                size: 17,
                                color: tokens.onPrimary,
                              ),
                              const SizedBox(width: 7),
                              Text(
                                l10n.readerSelectionBookmarkButton,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: tokens.onPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String get _titleText =>
      _chapterTitle.isNotEmpty ? _chapterTitle : _bookTitle;

  Widget _buildTopBar(
    BuildContext context,
    AppLocalizations l10n,
    ReaderThemeTokens tokens,
    Duration animationDuration,
  ) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: AnimatedOpacity(
        opacity: _barsVisible ? 1 : 0,
        duration: animationDuration,
        child: IgnorePointer(
          ignoring: !_barsVisible,
          child: Container(
            decoration: BoxDecoration(
              color: tokens.surface,
              border: Border(bottom: BorderSide(color: tokens.border)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(LucideIcons.chevronLeft, size: 22),
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  color: tokens.textSecondary,
                  onPressed: _goBack,
                ),
                Expanded(
                  child: Text(
                    _titleText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  key: const Key('reader-quick-bookmark'),
                  icon: Icon(
                    _pageBookmark != null
                        ? LucideIcons.bookmarkCheck
                        : LucideIcons.bookmark,
                    size: 20,
                  ),
                  tooltip: l10n.readerQuickBookmarkTooltip,
                  color: _pageBookmark != null
                      ? tokens.primary
                      : tokens.textSecondary,
                  onPressed: () => unawaited(_togglePageBookmark()),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomBar(
    BuildContext context,
    AppLocalizations l10n,
    ReaderThemeTokens tokens,
    Duration animationDuration,
  ) {
    final totalPages = _pageCount > 0 ? _pageCount : 1;
    final page = _page.clamp(1, totalPages);
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: AnimatedOpacity(
        opacity: _barsVisible ? 1 : 0,
        duration: animationDuration,
        child: IgnorePointer(
          ignoring: !_barsVisible,
          child: Container(
            decoration: BoxDecoration(
              color: tokens.surface,
              border: Border(top: BorderSide(color: tokens.border)),
            ),
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  label: l10n.readingProgressSliderLabel,
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 4,
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 7,
                      ),
                      activeTrackColor: tokens.primary,
                      inactiveTrackColor: tokens.border,
                      thumbColor: tokens.primary,
                      overlayColor: tokens.primary.withValues(alpha: 0.12),
                    ),
                    child: Slider(
                      key: const Key('reader-progress-slider'),
                      value: _fraction.clamp(0.0, 1.0),
                      onChangeStart: (_) => _sliderActive = true,
                      onChanged: (value) {
                        setState(() => _fraction = value);
                      },
                      onChangeEnd: (value) {
                        _sliderActive = false;
                        unawaited(_engine.goToFraction(value));
                      },
                    ),
                  ),
                ),
                Text(
                  l10n.pageOf(page, totalPages),
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: tokens.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Expanded(
                      child: ReaderBarButton(
                        key: const Key('reader-toc-button'),
                        icon: const Icon(LucideIcons.list, size: 24),
                        label: l10n.readerTocLabel,
                        tokens: tokens,
                        onTap: () =>
                            setState(() => _sheetMode = _PdfSheetMode.toc),
                      ),
                    ),
                    Expanded(
                      child: ReaderBarButton(
                        key: const Key('reader-view-button'),
                        icon: SizedBox(
                          height: 24,
                          child: Center(
                            child: Text(
                              'Aa',
                              style: TextStyle(
                                fontFamily: 'Literata',
                                fontSize: 20,
                                height: 1,
                                color: tokens.textPrimary.withValues(
                                  alpha: 0.75,
                                ),
                              ),
                            ),
                          ),
                        ),
                        label: l10n.readerViewLabel,
                        tokens: tokens,
                        onTap: () =>
                            setState(() => _sheetMode = _PdfSheetMode.view),
                      ),
                    ),
                    Expanded(
                      child: ReaderBarButton(
                        key: const Key('reader-search-button'),
                        icon: const Icon(LucideIcons.search, size: 24),
                        label: l10n.readerSearchLabel,
                        tokens: tokens,
                        onTap: () {
                          _searchOriginPage = _page;
                          _searchReturnBarVisible = false;
                          setState(() => _sheetMode = _PdfSheetMode.search);
                        },
                      ),
                    ),
                    Expanded(
                      child: ReaderBarButton(
                        key: const Key('reader-bookmarks-button'),
                        icon: const Icon(LucideIcons.bookmark, size: 24),
                        label: l10n.readerBookmarksLabel,
                        tokens: tokens,
                        onTap: () => setState(
                          () => _sheetMode = _PdfSheetMode.bookmarks,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class PdfOutlineSheet extends StatelessWidget {
  const PdfOutlineSheet({
    required this.outline,
    required this.currentChapterIndex,
    required this.tokens,
    required this.onItemTap,
    super.key,
  });

  final List<PdfOutlineItem> outline;
  final int currentChapterIndex;
  final ReaderThemeTokens tokens;
  final ValueChanged<PdfOutlineItem> onItemTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ReaderSheetTitle(
          AppLocalizations.of(context).readerTocLabel,
          tokens: tokens,
        ),
        const SizedBox(height: 10),
        Flexible(
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: outline.length,
            itemBuilder: (context, index) {
              final item = outline[index];
              final current = index == currentChapterIndex;
              return InkWell(
                key: Key('pdf-outline-$index'),
                borderRadius: BorderRadius.circular(10),
                onTap: () => onItemTap(item),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 44),
                  padding: EdgeInsets.only(
                    left: 12.0 + item.depth * 16,
                    right: 12,
                    top: 10,
                    bottom: 10,
                  ),
                  decoration: BoxDecoration(
                    color: current
                        ? tokens.primary.withValues(alpha: 0.1)
                        : null,
                    borderRadius: BorderRadius.circular(10),
                    border: current
                        ? Border.all(color: tokens.primary, width: 1.5)
                        : null,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            color: tokens.textPrimary,
                            fontWeight: current
                                ? FontWeight.w700
                                : FontWeight.w400,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        AppLocalizations.of(context).pageShort(item.page),
                        style: TextStyle(
                          fontSize: 11,
                          color: tokens.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class PdfOutlineEmptyState extends StatelessWidget {
  const PdfOutlineEmptyState({required this.tokens, super.key});

  final ReaderThemeTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ReaderSheetTitle(
          AppLocalizations.of(context).readerTocLabel,
          tokens: tokens,
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          decoration: BoxDecoration(
            border: Border.all(color: tokens.border),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            AppLocalizations.of(context).pdfNoOutlineState,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              height: 1.45,
              color: tokens.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}
