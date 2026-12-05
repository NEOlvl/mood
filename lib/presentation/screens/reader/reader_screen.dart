import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/application/library/library_providers.dart';
import 'package:mood/application/reader/progress_saver.dart';
import 'package:mood/application/reader/reader_engine.dart';
import 'package:mood/application/reader/reader_providers.dart';
import 'package:mood/application/theme/app_theme_controller.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/domain/entities/bookmark.dart';
import 'package:mood/domain/entities/reader_settings.dart';
import 'package:mood/presentation/components/mood_empty_state.dart';
import 'package:mood/presentation/components/mood_toast.dart';
import 'package:mood/presentation/screens/reader/reader_bookmark_sheets.dart';
import 'package:mood/presentation/screens/reader/reader_search_sheet.dart';
import 'package:mood/presentation/screens/reader/reader_sheets.dart';
import 'package:mood/presentation/theme/bookmark_color_palette.dart';
import 'package:uuid/uuid.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';
import 'package:mood/presentation/theme/reader_theme_tokens.dart';
import 'package:mood/presentation/utils/chapter_label_utils.dart';

class ReaderScreen extends ConsumerStatefulWidget {
  const ReaderScreen({required this.bookId, super.key, this.initialCfi});

  final String bookId;
  final String? initialCfi;

  @override
  ConsumerState<ReaderScreen> createState() => _ReaderScreenState();
}

enum _ReaderSheetMode { none, toc, view, bookmarks, editor, search }

class _ReaderScreenState extends ConsumerState<ReaderScreen> {
  late final ReaderEngineController _engine;
  late final ReadingProgressSaver _progressSaver;
  final _subscriptions = <StreamSubscription<dynamic>>[];

  bool _barsVisible = true;
  bool _opened = false;
  bool _failed = false;
  String? _errorDetails;
  bool _sliderActive = false;
  String _chapterTitle = '';
  int _chapterIndex = 0;
  int? _currentTocItemId;
  String _currentCfi = '';
  List<ReaderTocItem> _toc = const [];
  _ReaderSheetMode _sheetMode = _ReaderSheetMode.none;
  ReaderSelection? _selection;
  ReaderSelection? _lastSelection;
  ReaderSelection? _editorSelection;
  bool _selectionPillVisible = false;
  late final ReaderSearchController _searchController = ReaderSearchController(
    startSearch: _engine.startSearch,
    cancelSearch: _engine.cancelSearch,
  );
  String _searchOriginCfi = '';
  bool _searchReturnBarVisible = false;
  Bookmark? _editingBookmark;
  int _page = 0;
  int _totalPages = 0;
  int? _knownPersistedTotalPages;
  double _fraction = 0;

  @override
  void initState() {
    super.initState();
    _engine = ref.read(readerEngineFactoryProvider)();
    _progressSaver = ReadingProgressSaver(
      bookId: widget.bookId,
      repository: ref.read(libraryRepositoryProvider),
    );
    _subscriptions.add(_engine.relocations.listen(_onRelocate));
    _subscriptions.add(
      _engine.searchResults.listen((batch) {
        _searchController.addBatch([
          for (final item in batch.items)
            SearchUiItem(
              target: item.cfi,
              pre: item.pre,
              match: item.match,
              post: item.post,
              chapterTitle: batch.chapterTitle,
            ),
        ]);
      }),
    );
    _subscriptions.add(
      _engine.searchDoneEvents.listen((done) {
        _searchController.markDone(capped: done.capped);
      }),
    );
    _subscriptions.add(
      _engine.readyEvents.listen((event) {
        if (!mounted) {
          return;
        }
        setState(() {
          if (_chapterTitle.isEmpty && event.title.isNotEmpty) {
            _chapterTitle = event.title;
          }
          _toc = event.toc;
        });
        // The initial bookmark stream can win the race against WebView module
        // startup. Replaying the current set when the book reports ready makes
        // annotation restoration independent of that provider timing.
        _pushHighlights(_bookmarks);
      }),
    );
    _subscriptions.add(
      _engine.errors.listen((error) {
        if (!mounted) {
          return;
        }
        setState(() {
          _failed = true;
          _errorDetails = error.message;
        });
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
            _lastSelection = selection;
            _selectionPillVisible = true;
          } else if (_sheetMode == _ReaderSheetMode.none) {
            // The user dismissed the selection without opening the editor:
            // the pill must not outlive the selection it acts on.
            _selectionPillVisible = false;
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
  }

  List<Bookmark> get _bookmarks =>
      ref.read(bookmarksForBookProvider(widget.bookId)).asData?.value ??
      const [];

  void _pushHighlights(List<Bookmark> bookmarks) {
    unawaited(
      _engine.setHighlights([
        for (final bookmark in bookmarks)
          if (bookmark.quoteText != null)
            ReaderHighlight(
              id: bookmark.id,
              cfi: bookmark.location,
              color: MoodBookmarkPalette.canonicalStoredColor(bookmark.colorOrNull),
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
      _sheetMode = _ReaderSheetMode.editor;
    });
  }

  String _defaultTitle(String? quoteText) {
    final quote = quoteText?.trim() ?? '';
    if (quote.isNotEmpty) {
      return quote.length <= 40 ? quote : '${quote.substring(0, 40)}…';
    }
    return _chapterTitle;
  }

  Future<void> _saveEditor(
    String title,
    String note,
    String? colorOrNull,
  ) async {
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
          color: colorOrNull,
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
      // Opening the bottom sheet can collapse the DOM selection before the
      // user presses Save. Use the snapshot captured when the editor opened;
      // the live selection stream is only a fallback for legacy engine fakes.
      final selection = _editorSelection ?? _selection ?? _lastSelection;
      if (selection == null) {
        return;
      }
      final selectionChapterTitle = selection.chapterTitle?.trim();
      await repository.upsertBookmark(
        Bookmark(
          id: const Uuid().v7(),
          bookId: widget.bookId,
          chapterIndex: selection.chapterIndex,
          location: selection.cfi,
          color: colorOrNull,
          createdAt: now,
          updatedAt: now,
          quoteText: selection.text,
          title: title.isNotEmpty ? title : _defaultTitle(selection.text),
          note: note.isNotEmpty ? note : null,
          page: _page,
          chapterTitle: selectionChapterTitle?.isNotEmpty == true
              ? selectionChapterTitle
              : (_chapterTitle.isNotEmpty ? _chapterTitle : null),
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
      _sheetMode = _ReaderSheetMode.none;
      _editingBookmark = null;
      _editorSelection = null;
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
      _sheetMode = _ReaderSheetMode.none;
      _editingBookmark = null;
      _editorSelection = null;
    });
    _pushHighlights(_bookmarks);
  }

  Bookmark? get _pageBookmark {
    if (_currentCfi.isEmpty) {
      return null;
    }
    for (final bookmark in _bookmarks) {
      if (bookmark.quoteText == null && bookmark.location == _currentCfi) {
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
      if (_currentCfi.isEmpty) {
        return;
      }
      final now = DateTime.now().toUtc();
      await repository.upsertBookmark(
        Bookmark(
          id: const Uuid().v7(),
          bookId: widget.bookId,
          chapterIndex: _chapterIndex,
          location: _currentCfi,
          createdAt: now,
          updatedAt: now,
          title: _chapterTitle,
          page: _page,
          chapterTitle: _chapterTitle.isNotEmpty ? _chapterTitle : null,
        ),
      );
      if (mounted) {
        MoodToast.show(context, l10n.pageBookmarkAddedToast);
      }
    }
  }

  void _onRelocate(ReaderRelocateEvent event) {
    if (!mounted) {
      return;
    }
    setState(() {
      if (event.chapterTitle.isNotEmpty) {
        _chapterTitle = event.chapterTitle;
      }
      _selectionPillVisible = false;
      _lastSelection = null;
      _chapterIndex = event.chapterIndex;
      if (event.tocItemId != null) {
        _currentTocItemId = event.tocItemId;
      }
      _currentCfi = event.cfi;
      _page = event.page;
      _totalPages = event.totalPages;
      if (!_sliderActive) {
        _fraction = event.fraction;
      }
    });
    if (event.cfi.isNotEmpty) {
      _progressSaver.schedule(
        location: event.cfi,
        percent: event.fraction,
        chapterIndex: event.chapterIndex,
      );
    }
    _persistKnownTotalPages(event.totalPages);
  }

  /// EPUB/FB2/TXT pagination does not exist in the source file; it is a
  /// renderer estimate for the current typography. Persist the latest sane
  /// estimate so the library/book page can show a useful page count after the
  /// first open instead of treating the number of spine sections as pages.
  void _persistKnownTotalPages(int totalPages) {
    if (totalPages <= 1 || totalPages == _knownPersistedTotalPages) {
      return;
    }
    // Mark optimistically: relocation events can arrive in rapid succession,
    // and duplicate reads/writes would only amplify pagination jitter.
    _knownPersistedTotalPages = totalPages;
    unawaited(() async {
      final repository = ref.read(libraryRepositoryProvider);
      final book = await repository.watchBook(widget.bookId).first;
      if (book == null || book.totalLocations == totalPages) {
        return;
      }
      await repository.upsertBook(book.copyWith(totalLocations: totalPages));
    }());
  }

  Future<void> _openBook(ReaderBookSource source) async {
    if (_opened) {
      return;
    }
    _opened = true;
    final settings = ref.read(readerSettingsControllerProvider);
    final tokens = ReaderThemeTokens.forKind(
      settings.themeKind,
      appThemeId: ref.read(appThemeControllerProvider).themeId,
    );
    final repository = ref.read(libraryRepositoryProvider);
    final bookFuture = repository.watchBook(widget.bookId).first;
    final entry = widget.initialCfi == null
        ? await repository.getReadingProgress(widget.bookId)
        : null;
    final book = await bookFuture;
    _knownPersistedTotalPages = book?.totalLocations;
    if (!mounted) {
      return;
    }
    final initialCfi = widget.initialCfi ?? entry?.location;
    await repository.markOpened(widget.bookId, DateTime.now().toUtc());
    await _engine.openBook(
      source,
      initialCfi: initialCfi,
      settings: settings,
      theme: tokens,
    );
  }

  void _openSearchSheet() {
    _searchOriginCfi = _currentCfi;
    _searchReturnBarVisible = false;
    // Freshly opened sheet starts with an empty field; the return-bar flow
    // ("back to results") bypasses this method and keeps the session.
    _searchController.reset();
    setState(() => _sheetMode = _ReaderSheetMode.search);
  }

  void _jumpToSearchResult(SearchUiItem item) {
    unawaited(_engine.goToSearchResult(item.target));
    setState(() {
      _sheetMode = _ReaderSheetMode.none;
      _searchReturnBarVisible = true;
    });
  }

  void _closeSearchSession() {
    unawaited(_engine.clearSearchHighlight());
    unawaited(_searchController.close());
  }

  void _dismissSheet() {
    final closingSearch = _sheetMode == _ReaderSheetMode.search;
    final closingEditor = _sheetMode == _ReaderSheetMode.editor;
    if (closingSearch) {
      // Opening a result closes the sheet programmatically and must keep the
      // highlight. A manual scrim dismissal is the end of the search session:
      // remove foliate's hit overlays and do not leave a dangling return bar.
      _closeSearchSession();
    }
    setState(() {
      _sheetMode = _ReaderSheetMode.none;
      if (closingSearch) {
        _searchReturnBarVisible = false;
      }
      if (closingEditor) {
        _editingBookmark = null;
        _editorSelection = null;
      }
    });
  }

  void _backToSearchOrigin() {
    if (_searchOriginCfi.isNotEmpty) {
      unawaited(_engine.goToCfi(_searchOriginCfi));
    }
    _closeSearchSession();
    setState(() {
      _searchReturnBarVisible = false;
      _sheetMode = _ReaderSheetMode.none;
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
    final appThemeId = ref.watch(
      appThemeControllerProvider.select((state) => state.themeId),
    );
    final tokens = ReaderThemeTokens.forKind(
      settings.themeKind,
      appThemeId: appThemeId,
    );
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final animationDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 220);

    ref.listen(readerSettingsControllerProvider, (previous, next) {
      if (previous != next) {
        unawaited(
          _engine.applySettings(
            next,
            ReaderThemeTokens.forKind(next.themeKind, appThemeId: appThemeId),
          ),
        );
      }
    });

    ref.listen(appThemeControllerProvider, (previous, next) {
      if (previous?.themeId != next.themeId) {
        final current = ref.read(readerSettingsControllerProvider);
        unawaited(
          _engine.applySettings(
            current,
            ReaderThemeTokens.forKind(
              current.themeKind,
              appThemeId: next.themeId,
            ),
          ),
        );
      }
    });

    ref.listen(bookmarksForBookProvider(widget.bookId), (previous, next) {
      next.whenData(_pushHighlights);
    });
    final bookmarks =
        ref.watch(bookmarksForBookProvider(widget.bookId)).asData?.value ??
        const <Bookmark>[];

    final source = ref.watch(readerBookSourceProvider(widget.bookId));

    source.whenData((value) {
      if (!_opened) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _openBook(value);
        });
      }
    });

    final failed = _failed || source.hasError;
    final errorDetails = _errorDetails ?? source.error?.toString();

    return Scaffold(
      backgroundColor: tokens.background,
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: AnimatedOpacity(
                opacity: _sheetMode == _ReaderSheetMode.none ? 1 : 0.45,
                duration: animationDuration,
                child: failed
                    ? const SizedBox.shrink()
                    : _engine.buildView(context),
              ),
            ),
            if (failed)
              Positioned.fill(
                child: ColoredBox(
                  color: tokens.background,
                  child: Padding(
                    padding: const EdgeInsets.all(
                      MoodLayoutTokens.screenPadding,
                    ),
                    child: ReaderErrorState(
                      title: l10n.readerOpenErrorTitle,
                      message: l10n.readerOpenErrorMessage,
                      details: errorDetails,
                      tokens: tokens,
                    ),
                  ),
                ),
              )
            else if (!source.hasValue)
              Positioned.fill(
                child: ColoredBox(
                  color: tokens.background,
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 28,
                          height: 28,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: tokens.primary,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          l10n.readerOpeningLabel,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: tokens.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            _buildTopBar(context, l10n, tokens, animationDuration),
            if (!failed)
              _buildBottomBar(context, l10n, tokens, animationDuration),
            if (!failed)
              ReaderSheetOverlay(
                visible: _sheetMode != _ReaderSheetMode.none,
                tokens: tokens,
                animationDuration: animationDuration,
                onDismiss: _dismissSheet,
                child: switch (_sheetMode) {
                  _ReaderSheetMode.toc => TocSheetContent(
                    items: _toc,
                    currentChapterIndex: _chapterIndex,
                    currentChapterTitle: _chapterTitle,
                    currentTocItemId: _currentTocItemId,
                    tokens: tokens,
                    onItemTap: (item) {
                      setState(() => _sheetMode = _ReaderSheetMode.none);
                      unawaited(_engine.goToHref(item.href));
                    },
                  ),
                  _ReaderSheetMode.view => ViewSheetContent(
                    settings: settings,
                    tokens: tokens,
                    appThemeId: appThemeId,
                    onFontSize: (value) => unawaited(
                      ref
                          .read(readerSettingsControllerProvider.notifier)
                          .setFontSize(value),
                    ),
                    onFontFamily: (family) => unawaited(
                      ref
                          .read(readerSettingsControllerProvider.notifier)
                          .setFontFamily(family),
                    ),
                    onThemeKind: (kind) => unawaited(
                      ref
                          .read(readerSettingsControllerProvider.notifier)
                          .setThemeKind(kind),
                    ),
                    onLineHeight: (height) => unawaited(
                      ref
                          .read(readerSettingsControllerProvider.notifier)
                          .setLineHeight(height),
                    ),
                    onReadingMode: (mode) => unawaited(
                      ref
                          .read(readerSettingsControllerProvider.notifier)
                          .setReadingMode(mode),
                    ),
                  ),
                  _ReaderSheetMode.bookmarks => ReaderBookmarksSheet(
                    title: l10n.readerBookmarksPanelTitle(_chapterIndex + 1),
                    bookmarks: bookmarks
                        .where((item) => item.chapterIndex == _chapterIndex)
                        .toList(),
                    tokens: tokens,
                    emptyText: l10n.readerBookmarksEmptyChapter,
                    onJump: (bookmark) {
                      setState(() => _sheetMode = _ReaderSheetMode.none);
                      unawaited(_engine.goToCfi(bookmark.location));
                    },
                    onEdit: (bookmark) {
                      setState(() {
                        _editingBookmark = bookmark;
                        _sheetMode = _ReaderSheetMode.editor;
                      });
                    },
                  ),
                  _ReaderSheetMode.search => ReaderSearchSheet(
                    controller: _searchController,
                    tokens: tokens,
                    onJump: _jumpToSearchResult,
                  ),
                  _ReaderSheetMode.editor => BookmarkEditorSheet(
                    key: ValueKey(_editingBookmark?.id ?? 'new'),
                    tokens: tokens,
                    quoteText:
                        _editingBookmark?.quoteText ?? _editorSelection?.text,
                    metaText: _chapterTitle,
                    initialTitle: _editingBookmark?.title ?? '',
                    initialNote: _editingBookmark?.note ?? '',
                    initialColorOrNull: _editingBookmark?.colorOrNull,
                    isEditing: _editingBookmark != null,
                    onSaveWithColor: (title, note, colorOrNull) =>
                        unawaited(_saveEditor(title, note, colorOrNull)),
                    onCancel: () => setState(() {
                      _sheetMode = _ReaderSheetMode.none;
                      _editingBookmark = null;
                      _editorSelection = null;
                    }),
                    onDelete: _editingBookmark != null
                        ? () => unawaited(_deleteEditingBookmark())
                        : null,
                  ),
                  _ReaderSheetMode.none => const SizedBox.shrink(),
                },
              ),
            if (!failed &&
                _searchReturnBarVisible &&
                _sheetMode == _ReaderSheetMode.none)
              Positioned(
                bottom: 148,
                left: 0,
                right: 0,
                child: SearchReturnBar(
                  tokens: tokens,
                  onBackToResults: () =>
                      setState(() => _sheetMode = _ReaderSheetMode.search),
                  onBackToOrigin: _backToSearchOrigin,
                ),
              )
            else if (!failed &&
                _selectionPillVisible &&
                _sheetMode == _ReaderSheetMode.none)
              _buildSelectionPillOverlay(context, l10n),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectionPillOverlay(
    BuildContext context,
    AppLocalizations l10n,
  ) {
    final pill = SelectionBookmarkPill(
      label: l10n.readerSelectionBookmarkButton,
      tokens: ReaderThemeTokens.forKind(
        ref.read(readerSettingsControllerProvider).themeKind,
        appThemeId: ref.read(appThemeControllerProvider).themeId,
      ),
      onTap: () {
        final selection = _selection ?? _lastSelection;
        if (selection == null) {
          setState(() => _selectionPillVisible = false);
          MoodToast.show(context, l10n.selectTextFirstToast);
          return;
        }
        setState(() {
          _selectionPillVisible = false;
          _editingBookmark = null;
          _editorSelection = selection;
          _sheetMode = _ReaderSheetMode.editor;
        });
        unawaited(_engine.clearSelection());
      },
    );
    final rect = _lastSelection?.rect;
    if (rect == null) {
      return Positioned(
        bottom: 148,
        left: 0,
        right: 0,
        child: Center(child: pill),
      );
    }
    return Positioned.fill(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final centerX = rect.left + rect.width / 2;
          final maxCenterX = math.max(88.0, constraints.maxWidth - 88);
          final x = math.min(math.max(centerX, 88.0), maxCenterX);
          final above = rect.top - 48;
          final below = rect.bottom + 10;
          final maxY = math.max(8.0, constraints.maxHeight - 88);
          final rawY = above >= 102 ? above : below;
          final y = math.min(math.max(rawY, 8.0), maxY);
          final alignmentX = constraints.maxWidth <= 0
              ? 0.0
              : (x / (constraints.maxWidth / 2) - 1)
                    .clamp(-1.0, 1.0)
                    .toDouble();
          return Stack(
            children: [
              Positioned(
                top: y,
                left: 0,
                right: 0,
                child: Align(alignment: Alignment(alignmentX, 0), child: pill),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildTopBar(
    BuildContext context,
    AppLocalizations l10n,
    ReaderThemeTokens tokens,
    Duration animationDuration,
  ) {
    final chapterTitle = _chapterTitle.trim();
    return ReaderTopChrome(
      visible: _barsVisible,
      dimmed: _sheetMode != _ReaderSheetMode.none,
      title: formatChapterLabel(
        chapterNumber: _chapterIndex + 1,
        chapterTitle: chapterTitle,
        chapterLabel: l10n.chapterLabel,
        chapterLabelTitled: l10n.chapterLabelTitled,
      ),
      bookmarked: _pageBookmark != null,
      tokens: tokens,
      animationDuration: animationDuration,
      backTooltip: MaterialLocalizations.of(context).backButtonTooltip,
      bookmarkTooltip: l10n.readerQuickBookmarkTooltip,
      onBack: _goBack,
      onBookmark: () => unawaited(_togglePageBookmark()),
    );
  }

  Widget _buildBottomBar(
    BuildContext context,
    AppLocalizations l10n,
    ReaderThemeTokens tokens,
    Duration animationDuration,
  ) {
    final totalPages = _totalPages > 0 ? _totalPages : 1;
    final page = _page.clamp(1, totalPages);
    final pageLabel = l10n.pageOf(page, totalPages);
    final isScrollMode =
        ref.watch(readerSettingsControllerProvider).readingMode ==
        ReaderReadingMode.scroll;
    final progressLabel = isScrollMode
        ? l10n.readerProgressPercent((_fraction.clamp(0.0, 1.0) * 100).round())
        : pageLabel;
    return ReaderBottomChrome(
      visible: _barsVisible,
      tokens: tokens,
      animationDuration: animationDuration,
      fraction: _fraction,
      pageLabel: progressLabel,
      sliderLabel: l10n.readingProgressSliderLabel,
      previousLabel: l10n.readerPreviousPageLabel,
      nextLabel: l10n.readerNextPageLabel,
      // Scroll mode intentionally exposes percent progress rather than the
      // paginator's synthetic column-page estimate. Its arrows step through
      // the scrollport and chain into adjacent sections, so their enabled
      // state must follow global document progress instead of that estimate.
      previousEnabled: isScrollMode ? _fraction > 0.0001 : page > 1,
      nextEnabled: isScrollMode ? _fraction < 0.9999 : page < totalPages,
      onPrevious: () => unawaited(_engine.prev()),
      onNext: () => unawaited(_engine.next()),
      onFractionChangeStart: (_) => _sliderActive = true,
      onFractionChanged: (value) => setState(() => _fraction = value),
      onFractionChangeEnd: (value) {
        _sliderActive = false;
        unawaited(_engine.goToFraction(value));
      },
      actions: [
        ReaderBarButton(
          key: const Key('reader-toc-button'),
          icon: const Icon(LucideIcons.list, size: 24),
          label: l10n.readerTocLabel,
          tokens: tokens,
          onTap: () => setState(() => _sheetMode = _ReaderSheetMode.toc),
        ),
        ReaderBarButton(
          key: const Key('reader-view-button'),
          icon: ReaderViewIcon(tokens: tokens),
          label: l10n.readerViewLabel,
          tokens: tokens,
          onTap: () => setState(() => _sheetMode = _ReaderSheetMode.view),
        ),
        ReaderBarButton(
          key: const Key('reader-search-button'),
          icon: const Icon(LucideIcons.search, size: 24),
          label: l10n.readerSearchLabel,
          tokens: tokens,
          onTap: () => _openSearchSheet(),
        ),
        ReaderBarButton(
          key: const Key('reader-bookmarks-button'),
          icon: const Icon(LucideIcons.bookmark, size: 24),
          label: l10n.readerBookmarksLabel,
          tokens: tokens,
          onTap: () => setState(() => _sheetMode = _ReaderSheetMode.bookmarks),
        ),
      ],
    );
  }
}

/// Failure panel shared by the EPUB and PDF readers. The first message stays
/// user-facing; [details] preserves the underlying exception in small print so
/// a support screenshot identifies the actual failing layer/file.
class ReaderErrorState extends StatelessWidget {
  const ReaderErrorState({
    required this.title,
    required this.message,
    required this.tokens,
    this.details,
    super.key,
  });

  final String title;
  final String message;
  final String? details;
  final ReaderThemeTokens tokens;

  @override
  Widget build(BuildContext context) {
    final trimmedDetails = details?.trim() ?? '';
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        MoodEmptyState(title: title, message: message),
        if (trimmedDetails.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(
            trimmedDetails,
            maxLines: 5,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 10.5,
              height: 1.35,
              color: tokens.textSecondary.withValues(alpha: 0.78),
            ),
          ),
        ],
      ],
    );
  }
}

class ReaderTopChrome extends StatelessWidget {
  const ReaderTopChrome({
    required this.visible,
    required this.dimmed,
    required this.title,
    required this.bookmarked,
    required this.tokens,
    required this.animationDuration,
    required this.backTooltip,
    required this.bookmarkTooltip,
    required this.onBack,
    required this.onBookmark,
    super.key,
  });

  final bool visible;
  final bool dimmed;
  final String title;
  final bool bookmarked;
  final ReaderThemeTokens tokens;
  final Duration animationDuration;
  final String backTooltip;
  final String bookmarkTooltip;
  final VoidCallback onBack;
  final VoidCallback onBookmark;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: AnimatedOpacity(
        key: const Key('reader-top-opacity'),
        opacity: visible ? (dimmed ? 0.45 : 1) : 0,
        duration: animationDuration,
        child: IgnorePointer(
          ignoring: !visible,
          child: Container(
            key: const Key('reader-top-surface'),
            decoration: BoxDecoration(
              color: tokens.surface,
              border: Border(bottom: BorderSide(color: tokens.border)),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(LucideIcons.chevronLeft, size: 22),
                    tooltip: backTooltip,
                    color: tokens.textPrimary,
                    onPressed: onBack,
                  ),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: tokens.textSecondary,
                      ),
                    ),
                  ),
                  IconButton(
                    key: const Key('reader-quick-bookmark'),
                    icon: Icon(
                      bookmarked
                          ? LucideIcons.bookmarkCheck
                          : LucideIcons.bookmark,
                      size: 20,
                    ),
                    tooltip: bookmarkTooltip,
                    color: bookmarked ? tokens.accent : tokens.textPrimary,
                    onPressed: onBookmark,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ReaderBottomChrome extends StatelessWidget {
  const ReaderBottomChrome({
    required this.visible,
    required this.tokens,
    required this.animationDuration,
    required this.fraction,
    required this.pageLabel,
    required this.sliderLabel,
    required this.previousLabel,
    required this.nextLabel,
    required this.previousEnabled,
    required this.nextEnabled,
    required this.onPrevious,
    required this.onNext,
    required this.onFractionChangeStart,
    required this.onFractionChanged,
    required this.onFractionChangeEnd,
    required this.actions,
    super.key,
  });

  final bool visible;
  final ReaderThemeTokens tokens;
  final Duration animationDuration;
  final double fraction;
  final String pageLabel;
  final String sliderLabel;
  final String previousLabel;
  final String nextLabel;
  final bool previousEnabled;
  final bool nextEnabled;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final ValueChanged<double> onFractionChangeStart;
  final ValueChanged<double> onFractionChanged;
  final ValueChanged<double> onFractionChangeEnd;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: AnimatedOpacity(
        key: const Key('reader-bottom-opacity'),
        opacity: visible ? 1 : 0,
        duration: animationDuration,
        child: IgnorePointer(
          ignoring: !visible,
          child: Container(
            decoration: BoxDecoration(
              color: tokens.surface,
              border: Border(top: BorderSide(color: tokens.border)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          ReaderPageButton(
                            label: previousLabel,
                            icon: LucideIcons.chevronLeft,
                            tokens: tokens,
                            onTap: previousEnabled ? onPrevious : null,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: SizedBox(
                              height: 34,
                              child: Semantics(
                                label: sliderLabel,
                                child: SliderTheme(
                                  data: SliderTheme.of(context).copyWith(
                                    trackHeight: 4,
                                    trackShape:
                                        const RoundedRectSliderTrackShape(),
                                    thumbShape: const RoundSliderThumbShape(
                                      enabledThumbRadius: 5,
                                    ),
                                    activeTrackColor: tokens.primary,
                                    inactiveTrackColor: tokens.border,
                                    thumbColor: tokens.primary,
                                    overlayColor: tokens.primary.withValues(
                                      alpha: 0.16,
                                    ),
                                  ),
                                  child: Slider(
                                    key: const Key('reader-progress-slider'),
                                    value: fraction.clamp(0.0, 1.0),
                                    onChangeStart: onFractionChangeStart,
                                    onChanged: onFractionChanged,
                                    onChangeEnd: onFractionChangeEnd,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          ReaderPageButton(
                            label: nextLabel,
                            icon: LucideIcons.chevronRight,
                            tokens: tokens,
                            onTap: nextEnabled ? onNext : null,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        pageLabel,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 6, bottom: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      for (final action in actions) Expanded(child: action),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ReaderPageButton extends StatelessWidget {
  const ReaderPageButton({
    required this.label,
    required this.icon,
    required this.tokens,
    required this.onTap,
    super.key,
  });

  final String label;
  final IconData icon;
  final ReaderThemeTokens tokens;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: Material(
        color: tokens.surface,
        shape: CircleBorder(side: BorderSide(color: tokens.border)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 34,
            height: 34,
            child: Icon(
              icon,
              size: 19,
              color: enabled
                  ? tokens.textPrimary
                  : tokens.textSecondary.withValues(alpha: 0.38),
            ),
          ),
        ),
      ),
    );
  }
}

class ReaderViewIcon extends StatelessWidget {
  const ReaderViewIcon({required this.tokens, super.key});

  final ReaderThemeTokens tokens;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 24,
      child: Center(
        child: Text(
          'Aa',
          style: TextStyle(
            fontFamily: 'Literata',
            fontSize: 20,
            height: 1,
            color: tokens.textPrimary.withValues(alpha: 0.75),
          ),
        ),
      ),
    );
  }
}

class SelectionBookmarkPill extends StatelessWidget {
  const SelectionBookmarkPill({
    required this.label,
    required this.tokens,
    required this.onTap,
    super.key,
  });

  final String label;
  final ReaderThemeTokens tokens;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        key: const Key('selection-pill'),
        color: tokens.primary,
        borderRadius: BorderRadius.circular(999),
        elevation: 6,
        shadowColor: tokens.textPrimary.withValues(alpha: 0.28),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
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
                  label,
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
    );
  }
}

class ReaderBarButton extends StatelessWidget {
  const ReaderBarButton({
    required this.icon,
    required this.label,
    required this.tokens,
    required this.onTap,
    super.key,
  });

  final Widget icon;
  final String label;
  final ReaderThemeTokens tokens;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44, minWidth: 64),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconTheme(
                    data: IconThemeData(
                      color: tokens.textPrimary.withValues(alpha: 0.75),
                      size: 24,
                    ),
                    child: icon,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: tokens.textPrimary.withValues(alpha: 0.75),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
