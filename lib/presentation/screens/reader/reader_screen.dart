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
import 'package:mood/presentation/components/mood_empty_state.dart';
import 'package:mood/presentation/components/mood_toast.dart';
import 'package:mood/presentation/screens/reader/reader_sheets.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';
import 'package:mood/presentation/theme/reader_theme_tokens.dart';

class ReaderScreen extends ConsumerStatefulWidget {
  const ReaderScreen({required this.bookId, super.key, this.initialCfi});

  final String bookId;
  final String? initialCfi;

  @override
  ConsumerState<ReaderScreen> createState() => _ReaderScreenState();
}

enum _ReaderSheetMode { none, toc, view }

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
  List<ReaderTocItem> _toc = const [];
  _ReaderSheetMode _sheetMode = _ReaderSheetMode.none;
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
  }

  void _onRelocate(ReaderRelocateEvent event) {
    if (!mounted) {
      return;
    }
    setState(() {
      if (event.chapterTitle.isNotEmpty) {
        _chapterTitle = event.chapterTitle;
      }
      _chapterIndex = event.chapterIndex;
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

  void _goBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/books/${widget.bookId}');
    }
  }

  @override
  void dispose() {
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
                  _ReaderSheetMode.none => const SizedBox.shrink(),
                },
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
                  icon: const Icon(LucideIcons.bookmark, size: 20),
                  tooltip: l10n.readerQuickBookmarkTooltip,
                  color: tokens.textSecondary,
                  onPressed: () =>
                      MoodToast.show(context, l10n.readerBookmarkComingSoon),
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
                    _ReaderBarButton(
                      key: const Key('reader-toc-button'),
                      icon: const Icon(LucideIcons.list, size: 24),
                      label: l10n.readerTocLabel,
                      tokens: tokens,
                      onTap: () =>
                          setState(() => _sheetMode = _ReaderSheetMode.toc),
                    ),
                    _ReaderBarButton(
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
                              color: tokens.textPrimary.withValues(alpha: 0.75),
                            ),
                          ),
                        ),
                      ),
                      label: l10n.readerViewLabel,
                      tokens: tokens,
                      onTap: () =>
                          setState(() => _sheetMode = _ReaderSheetMode.view),
                    ),
                    _ReaderBarButton(
                      key: const Key('reader-search-button'),
                      icon: const Icon(LucideIcons.search, size: 24),
                      label: l10n.readerSearchLabel,
                      tokens: tokens,
                      onTap: () =>
                          MoodToast.show(context, l10n.readerSearchComingSoon),
                    ),
                    _ReaderBarButton(
                      key: const Key('reader-bookmarks-button'),
                      icon: const Icon(LucideIcons.bookmark, size: 24),
                      label: l10n.readerBookmarksLabel,
                      tokens: tokens,
                      onTap: () => MoodToast.show(
                        context,
                        l10n.readerBookmarkComingSoon,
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

class _ReaderBarButton extends StatelessWidget {
  const _ReaderBarButton({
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
