import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/application/library/library_providers.dart';
import 'package:mood/application/reader/progress_saver.dart';
import 'package:mood/application/reader/reader_engine.dart';
import 'package:mood/application/reader/reader_providers.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/domain/entities/bookmark.dart';
import 'package:mood/presentation/components/mood_empty_state.dart';
import 'package:mood/presentation/components/mood_toast.dart';
import 'package:mood/presentation/screens/reader/reader_bookmark_sheets.dart';
import 'package:mood/presentation/screens/reader/reader_search_sheet.dart';
import 'package:mood/presentation/screens/reader/reader_sheets.dart';
import 'package:uuid/uuid.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';
import 'package:mood/presentation/theme/reader_theme_tokens.dart';

class ReaderScreen extends ConsumerStatefulWidget {
  const ReaderScreen({required this.bookId, super.key, this.initialCfi});

  final String bookId;
  final String? initialCfi;

  @override
  ConsumerState<ReaderScreen> createState() => _ReaderScreenState();
}

enum _ReaderSheetMode { none, toc, view, bookmarks, editor, search }

const _bookmarkPalette = ['#D9A9A6', '#F0CBA0', '#A96673', '#8F4E55'];

class _ReaderScreenState extends ConsumerState<ReaderScreen> {
  late final ReaderEngineController _engine;
  late final ReadingProgressSaver _progressSaver;
  final _subscriptions = <StreamSubscription<dynamic>>[];

  bool _barsVisible = true;
  bool _opened = false;
  bool _failed = false;
  bool _sliderActive = false;
  String _chapterTitle = '';
  int _chapterIndex = 0;
  String _currentCfi = '';
  List<ReaderTocItem> _toc = const [];
  _ReaderSheetMode _sheetMode = _ReaderSheetMode.none;
  ReaderSelection? _selection;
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
          // the pill is latched: tapping it can itself collapse the document
          // selection, so it stays visible until the editor opens or the
          // reader relocates; a tap without a live selection toasts instead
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
          chapterIndex: selection.chapterIndex,
          location: selection.cfi,
          color: _bookmarkPalette[existing.length % _bookmarkPalette.length],
          createdAt: now,
          updatedAt: now,
          quoteText: selection.text,
          title: title.isNotEmpty ? title : _defaultTitle(selection.text),
          note: note.isNotEmpty ? note : null,
          page: _page,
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
      _sheetMode = _ReaderSheetMode.none;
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
      _sheetMode = _ReaderSheetMode.none;
      _editingBookmark = null;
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
      final count = _bookmarks.length;
      await repository.upsertBookmark(
        Bookmark(
          id: const Uuid().v7(),
          bookId: widget.bookId,
          chapterIndex: _chapterIndex,
          location: _currentCfi,
          color: _bookmarkPalette[count % _bookmarkPalette.length],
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
      _chapterIndex = event.chapterIndex;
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
  }

  Future<void> _openBook(ReaderBookSource source) async {
    if (_opened) {
      return;
    }
    _opened = true;
    final settings = ref.read(readerSettingsControllerProvider);
    final tokens = ReaderThemeTokens.forKind(settings.themeKind);
    final repository = ref.read(libraryRepositoryProvider);
    final entry = widget.initialCfi == null
        ? await repository.getReadingProgress(widget.bookId)
        : null;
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
    setState(() => _sheetMode = _ReaderSheetMode.search);
  }

  void _jumpToSearchResult(SearchUiItem item) {
    unawaited(_engine.goToSearchResult(item.target));
    setState(() {
      _sheetMode = _ReaderSheetMode.none;
      _searchReturnBarVisible = true;
    });
  }

  void _backToSearchOrigin() {
    if (_searchOriginCfi.isNotEmpty) {
      unawaited(_engine.goToCfi(_searchOriginCfi));
    }
    unawaited(_engine.clearSearchHighlight());
    unawaited(_searchController.close());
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
    final tokens = ReaderThemeTokens.forKind(settings.themeKind);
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
            ReaderThemeTokens.forKind(next.themeKind),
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
                onDismiss: () =>
                    setState(() => _sheetMode = _ReaderSheetMode.none),
                child: switch (_sheetMode) {
                  _ReaderSheetMode.toc => TocSheetContent(
                    items: _toc,
                    currentChapterIndex: _chapterIndex,
                    currentChapterTitle: _chapterTitle,
                    tokens: tokens,
                    onItemTap: (item) {
                      setState(() => _sheetMode = _ReaderSheetMode.none);
                      unawaited(_engine.goToHref(item.href));
                    },
                  ),
                  _ReaderSheetMode.view => ViewSheetContent(
                    settings: settings,
                    tokens: tokens,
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
                  ),
                  _ReaderSheetMode.bookmarks => ReaderBookmarksSheet(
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
                    quoteText: _editingBookmark?.quoteText ?? _selection?.text,
                    metaText: _chapterTitle,
                    initialTitle: _editingBookmark?.title ?? '',
                    initialNote: _editingBookmark?.note ?? '',
                    isEditing: _editingBookmark != null,
                    onSave: (title, note) =>
                        unawaited(_saveEditor(title, note)),
                    onCancel: () => setState(() {
                      _sheetMode = _ReaderSheetMode.none;
                      _editingBookmark = null;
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
                            _sheetMode = _ReaderSheetMode.editor;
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
                    _chapterTitle,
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
    final totalPages = _totalPages > 0 ? _totalPages : 1;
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
                            setState(() => _sheetMode = _ReaderSheetMode.toc),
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
                            setState(() => _sheetMode = _ReaderSheetMode.view),
                      ),
                    ),
                    Expanded(
                      child: ReaderBarButton(
                        key: const Key('reader-search-button'),
                        icon: const Icon(LucideIcons.search, size: 24),
                        label: l10n.readerSearchLabel,
                        tokens: tokens,
                        onTap: () => _openSearchSheet(),
                      ),
                    ),
                    Expanded(
                      child: ReaderBarButton(
                        key: const Key('reader-bookmarks-button'),
                        icon: const Icon(LucideIcons.bookmark, size: 24),
                        label: l10n.readerBookmarksLabel,
                        tokens: tokens,
                        onTap: () => setState(
                          () => _sheetMode = _ReaderSheetMode.bookmarks,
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
        color: tokens.surface,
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
