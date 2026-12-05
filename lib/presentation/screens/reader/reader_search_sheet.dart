import 'dart:async';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/theme/reader_theme_tokens.dart';

/// One search result row, engine-independent.
class SearchUiItem {
  const SearchUiItem({
    required this.target,
    required this.pre,
    required this.match,
    required this.post,
    required this.chapterTitle,
    this.page,
  });

  /// cfi for EPUB or `pdf:<page>` target.
  final String target;
  final String pre;
  final String match;
  final String post;
  final String chapterTitle;
  final int? page;
}

/// Shared search session state for both readers.
///
/// The owning screen provides engine callbacks; the controller handles
/// debounce, min-length, batching and cancellation.
class ReaderSearchController extends ChangeNotifier {
  ReaderSearchController({
    required this._startSearch,
    required this._cancelSearch,
  });

  static const minQueryLength = 2;

  final Future<void> Function(String query) _startSearch;
  final Future<void> Function() _cancelSearch;

  Timer? _debounce;
  String _query = '';
  bool _searching = false;
  bool _done = false;
  bool _capped = false;
  final List<SearchUiItem> _items = [];

  String get query => _query;
  bool get searching => _searching;
  bool get done => _done;
  bool get capped => _capped;
  List<SearchUiItem> get items => List.unmodifiable(_items);
  bool get tooShort =>
      _query.trim().isNotEmpty && _query.trim().length < minQueryLength;

  void setQuery(String value) {
    _query = value;
    _debounce?.cancel();
    _items.clear();
    _done = false;
    _capped = false;
    _searching = false;
    notifyListeners();
    final trimmed = value.trim();
    if (trimmed.length < minQueryLength) {
      unawaited(_cancelSearch());
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 300), () {
      _searching = true;
      notifyListeners();
      unawaited(_startSearch(trimmed));
    });
  }

  /// Called by the screen when the engine emits a batch.
  void addBatch(List<SearchUiItem> batch) {
    _items.addAll(batch);
    notifyListeners();
  }

  /// Called by the screen when the engine reports completion.
  void markDone({required bool capped}) {
    _searching = false;
    _done = true;
    _capped = capped;
    notifyListeners();
  }

  /// Clears the query, results and progress flags and cancels any pending
  /// or running search. Used when the search sheet is opened fresh: the
  /// field must start empty instead of resurrecting the previous session's
  /// query. The return-bar flow ("back to results") must NOT call this —
  /// it reopens the sheet with the session intact.
  void reset() {
    _debounce?.cancel();
    _query = '';
    _items.clear();
    _done = false;
    _capped = false;
    _searching = false;
    notifyListeners();
    unawaited(_cancelSearch());
  }

  Future<void> close() async {
    _debounce?.cancel();
    await _cancelSearch();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}

/// Shared bottom-sheet content: text field, hints, result list.
class ReaderSearchSheet extends StatefulWidget {
  const ReaderSearchSheet({
    required this.controller,
    required this.tokens,
    required this.onJump,
    this.scanWithoutText = false,
    super.key,
  });

  final ReaderSearchController controller;
  final ReaderThemeTokens tokens;
  final ValueChanged<SearchUiItem> onJump;

  /// PDF scans: no text layer — searching always comes up empty.
  final bool scanWithoutText;

  @override
  State<ReaderSearchSheet> createState() => _ReaderSearchSheetState();
}

class _ReaderSearchSheetState extends State<ReaderSearchSheet> {
  late final TextEditingController _textController;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.controller.query);
    widget.controller.addListener(_syncTextWithSearchController);
  }

  void _syncTextWithSearchController() {
    final query = widget.controller.query;
    if (_textController.text == query) {
      return;
    }
    _textController.value = TextEditingValue(
      text: query,
      selection: TextSelection.collapsed(offset: query.length),
    );
  }

  @override
  void dispose() {
    widget.controller.removeListener(_syncTextWithSearchController);
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = widget.tokens;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          key: const Key('search-field'),
          controller: _textController,
          autofocus: true,
          onChanged: widget.controller.setQuery,
          style: TextStyle(fontSize: 15, color: tokens.textPrimary),
          decoration: InputDecoration(
            hintText: l10n.searchFieldHint,
            hintStyle: TextStyle(color: tokens.textSecondary),
            prefixIcon: Icon(
              LucideIcons.search,
              size: 18,
              color: tokens.textSecondary,
            ),
            suffixIcon: ValueListenableBuilder<TextEditingValue>(
              valueListenable: _textController,
              builder: (context, value, _) {
                if (value.text.isEmpty) {
                  return const SizedBox.shrink();
                }
                return IconButton(
                  key: const Key('search-clear'),
                  icon: const Icon(LucideIcons.x, size: 18),
                  color: tokens.textSecondary,
                  tooltip: l10n.searchClearButton,
                  onPressed: () {
                    _textController.clear();
                    widget.controller.setQuery('');
                  },
                );
              },
            ),
            filled: true,
            fillColor: tokens.background,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: tokens.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: tokens.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: tokens.primary, width: 1.5),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
          ),
        ),
        const SizedBox(height: 10),
        AnimatedBuilder(
          animation: widget.controller,
          builder: (context, _) {
            final controller = widget.controller;
            if (widget.scanWithoutText &&
                (controller.query.trim().isEmpty || controller.tooShort)) {
              return _SearchHint(
                tokens: tokens,
                text: l10n.searchScanNoTextHint,
              );
            }
            if (controller.query.trim().isEmpty || controller.tooShort) {
              return _SearchHint(tokens: tokens, text: l10n.searchMinCharsHint);
            }
            final list = controller.items;
            return Flexible(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (controller.searching)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: LinearProgressIndicator(
                        minHeight: 2,
                        color: tokens.primary,
                        backgroundColor: tokens.border,
                      ),
                    ),
                  if (controller.done && list.isEmpty)
                    _SearchHint(
                      key: const Key('search-empty'),
                      tokens: tokens,
                      text: l10n.searchEmptyState,
                    )
                  else
                    Flexible(
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: list.length,
                        itemBuilder: (context, index) {
                          final item = list[index];
                          return _SearchResultRow(
                            key: Key('search-result-$index'),
                            item: item,
                            tokens: tokens,
                            onTap: () => widget.onJump(item),
                          );
                        },
                      ),
                    ),
                  if (controller.capped)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        l10n.searchCappedNote,
                        style: TextStyle(
                          fontSize: 11,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _SearchHint extends StatelessWidget {
  const _SearchHint({required this.tokens, required this.text, super.key});

  final ReaderThemeTokens tokens;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Center(
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: tokens.textSecondary),
        ),
      ),
    );
  }
}

class _SearchResultRow extends StatelessWidget {
  const _SearchResultRow({
    required this.item,
    required this.tokens,
    required this.onTap,
    super.key,
  });

  final SearchUiItem item;
  final ReaderThemeTokens tokens;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final meta = [
      if (item.chapterTitle.isNotEmpty) item.chapterTitle,
      if (item.page != null) l10n.pageShort(item.page!),
    ].join(' · ');
    return Semantics(
      button: true,
      label: [
        '${item.pre}${item.match}${item.post}',
        if (meta.isNotEmpty) meta,
      ].join(', '),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: item.pre,
                      style: TextStyle(color: tokens.textSecondary),
                    ),
                    TextSpan(
                      text: item.match,
                      style: TextStyle(
                        color: tokens.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    TextSpan(
                      text: item.post,
                      style: TextStyle(color: tokens.textSecondary),
                    ),
                  ],
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, height: 1.4),
              ),
              if (meta.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(
                  meta,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: tokens.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Floating bar shown after jumping to a result: return to the results list
/// or back to the page where the search started.
class SearchReturnBar extends StatelessWidget {
  const SearchReturnBar({
    required this.tokens,
    required this.onBackToResults,
    required this.onBackToOrigin,
    super.key,
  });

  final ReaderThemeTokens tokens;
  final VoidCallback onBackToResults;
  final VoidCallback onBackToOrigin;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Center(
      child: Material(
        key: const Key('search-return-bar'),
        color: tokens.surface,
        borderRadius: BorderRadius.circular(999),
        elevation: 6,
        shadowColor: tokens.textPrimary.withValues(alpha: 0.28),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _BarButton(
              key: const Key('search-back-to-results'),
              label: l10n.searchBackToResults,
              tokens: tokens,
              onTap: onBackToResults,
              first: true,
            ),
            Container(width: 1, height: 24, color: tokens.border),
            _BarButton(
              key: const Key('search-back-to-origin'),
              label: l10n.searchBackToOrigin,
              tokens: tokens,
              onTap: onBackToOrigin,
              first: false,
            ),
          ],
        ),
      ),
    );
  }
}

class _BarButton extends StatelessWidget {
  const _BarButton({
    required this.label,
    required this.tokens,
    required this.onTap,
    required this.first,
    super.key,
  });

  final String label;
  final ReaderThemeTokens tokens;
  final VoidCallback onTap;
  final bool first;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        borderRadius: BorderRadius.horizontal(
          left: first ? const Radius.circular(999) : Radius.zero,
          right: first ? Radius.zero : const Radius.circular(999),
        ),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: tokens.primary,
            ),
          ),
        ),
      ),
    );
  }
}
