import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/application/library/library_providers.dart';
import 'package:mood/domain/entities/best_quote.dart';
import 'package:mood/domain/entities/book.dart';
import 'package:mood/domain/entities/bookmark.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/components/mood_buttons.dart';
import 'package:mood/presentation/components/mood_empty_state.dart';
import 'package:mood/presentation/components/mood_section_header.dart';
import 'package:mood/presentation/components/mood_toast.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';

class BookBestQuotesSection extends ConsumerWidget {
  const BookBestQuotesSection({super.key, required this.book});

  final Book book;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.moodTokens;
    final quotes = ref.watch(bestQuotesForBookProvider(book.id));
    final bookmarks = ref.watch(bookmarksForBookProvider(book.id));

    final quoteList = quotes.value ?? const <BestQuote>[];
    final bookmarkList = bookmarks.value ?? const <Bookmark>[];
    final byId = {for (final item in bookmarkList) item.id: item};
    final resolved = <(BestQuote, Bookmark)>[
      for (final quote in quoteList)
        if (byId[quote.bookmarkId] case final bookmark?
            when bookmark.quoteText?.trim().isNotEmpty == true)
          (quote, bookmark),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MoodSectionHeader(
          l10n.bestQuotesTitle,
          trailing: Text(
            l10n.bestQuotesCount(resolved.length, BestQuote.maxPerBook),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: tokens.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(height: 7),
        if (resolved.isEmpty)
          MoodDashedBorder(
            color: tokens.border,
            radius: 16,
            width: 1,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              child: Text(
                l10n.bestQuotesEmpty,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: tokens.textSecondary, height: 1.45),
              ),
            ),
          )
        else
          for (final (_, bookmark) in resolved)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 14, 4, 12),
                decoration: BoxDecoration(
                  color: tokens.surface,
                  border: Border.all(color: tokens.border),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '«${bookmark.quoteText!.trim()}»',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  fontFamily: 'Lora',
                                  fontSize: 14,
                                  height: 1.45,
                                ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            quoteMetaText(l10n, bookmark),
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: tokens.textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(
                      width: 44,
                      height: 44,
                      child: IconButton(
                        key: Key('quote-remove-${bookmark.id}'),
                        tooltip: l10n.removeQuoteTooltip,
                        icon: Icon(
                          LucideIcons.x,
                          size: 18,
                          color: tokens.textSecondary,
                        ),
                        onPressed: () {
                          ref
                              .read(bestQuoteRepositoryProvider)
                              .removeByBookmarkId(bookmark.id);
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
        if (resolved.length < BestQuote.maxPerBook)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Align(
              alignment: Alignment.centerLeft,
              child: MoodButton(
                key: const Key('quote-picker-open'),
                label: l10n.quotePickerOpen,
                kind: MoodButtonKind.ghost,
                onPressed: () => _openQuotePicker(context, ref),
              ),
            ),
          ),
      ],
    );
  }

  void _openQuotePicker(BuildContext context, WidgetRef ref) {
    final bookmarks =
        ref.read(bookmarksForBookProvider(book.id)).value ?? const <Bookmark>[];
    final quotes =
        ref.read(bestQuotesForBookProvider(book.id)).value ??
        const <BestQuote>[];
    final initial = quotes.map((quote) => quote.bookmarkId).toList();
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      builder: (sheetContext) {
        return BookQuotePickerSheet(
          book: book,
          bookmarks: bookmarks,
          initialSelection: initial,
        );
      },
    );
  }
}

String quoteMetaText(AppLocalizations l10n, Bookmark bookmark) {
  final chapter = l10n.chapterShort(bookmark.chapterIndex + 1);
  final page = bookmark.page;
  if (page == null) {
    return chapter;
  }
  return '$chapter · ${l10n.pageShort(page)}';
}

class BookQuotePickerSheet extends ConsumerStatefulWidget {
  const BookQuotePickerSheet({
    super.key,
    required this.book,
    required this.bookmarks,
    required this.initialSelection,
  });

  final Book book;
  final List<Bookmark> bookmarks;
  final List<String> initialSelection;

  @override
  ConsumerState<BookQuotePickerSheet> createState() =>
      BookQuotePickerSheetState();
}

class BookQuotePickerSheetState extends ConsumerState<BookQuotePickerSheet> {
  late final List<String> _selection = [...widget.initialSelection];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.moodTokens;
    final fragments = widget.bookmarks
        .where((item) => item.quoteText?.trim().isNotEmpty == true)
        .toList();

    return SafeArea(
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.78,
        ),
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          32 + MediaQuery.of(context).viewInsets.bottom,
        ),
        decoration: BoxDecoration(
          color: tokens.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.quotePickerOpen,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontFamily: 'Lora',
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              l10n.quotePickerCounter(_selection.length, BestQuote.maxPerBook),
              key: const Key('quote-picker-counter'),
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: tokens.textSecondary),
            ),
            const SizedBox(height: 10),
            Flexible(
              child: fragments.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 18,
                      ),
                      child: Text(
                        l10n.quotePickerEmptyFragments,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: tokens.textSecondary,
                          height: 1.45,
                        ),
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      itemCount: fragments.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final bookmark = fragments[index];
                        final selected = _selection.contains(bookmark.id);
                        return InkWell(
                          key: Key('quote-pick-${bookmark.id}'),
                          borderRadius: BorderRadius.circular(14),
                          onTap: () {
                            if (selected) {
                              setState(() => _selection.remove(bookmark.id));
                            } else if (_selection.length >=
                                BestQuote.maxPerBook) {
                              MoodToast.show(context, l10n.quoteLimitToast);
                            } else {
                              setState(() => _selection.add(bookmark.id));
                            }
                          },
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 56),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: tokens.canvas,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: selected ? tokens.active : tokens.border,
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 24,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(8),
                                    color: selected
                                        ? tokens.active
                                        : Colors.transparent,
                                    border: Border.all(
                                      color: selected
                                          ? tokens.active
                                          : tokens.textSecondary,
                                      width: 1.5,
                                    ),
                                  ),
                                  child: selected
                                      ? Icon(
                                          LucideIcons.check,
                                          size: 16,
                                          color: tokens.onAction,
                                        )
                                      : null,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '«${bookmark.quoteText!.trim()}»',
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall
                                            ?.copyWith(
                                              fontFamily: 'Lora',
                                              fontSize: 13,
                                              height: 1.4,
                                            ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        quoteMetaText(l10n, bookmark),
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelSmall
                                            ?.copyWith(
                                              color: tokens.textSecondary,
                                              fontWeight: FontWeight.w500,
                                              fontSize: 11,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
            const SizedBox(height: 10),
            MoodButton(
              key: const Key('quote-picker-done'),
              label: l10n.doneButton,
              expand: true,
              onPressed: () {
                ref
                    .read(bestQuoteRepositoryProvider)
                    .replaceForBook(widget.book.id, _selection);
                Navigator.of(context).pop();
              },
            ),
          ],
        ),
      ),
    );
  }
}
