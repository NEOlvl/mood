import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/application/library/library_providers.dart';
import 'package:mood/domain/entities/best_quote.dart';
import 'package:mood/domain/entities/book.dart';
import 'package:mood/domain/entities/bookmark.dart';
import 'package:mood/domain/entities/reading_progress.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/components/book_metadata_editor_sheet.dart';
import 'package:mood/presentation/components/mood_book_cover.dart';
import 'package:mood/presentation/components/mood_buttons.dart';
import 'package:mood/presentation/components/mood_empty_state.dart';
import 'package:mood/presentation/components/mood_progress_bar.dart';
import 'package:mood/presentation/components/mood_section_header.dart';
import 'package:mood/presentation/components/mood_toast.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';
import 'package:mood/presentation/utils/location_utils.dart';
import 'package:mood/presentation/utils/reader_navigation.dart';

class BookScreen extends ConsumerWidget {
  const BookScreen({required this.bookId, super.key});

  final String bookId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final book = ref.watch(bookProvider(bookId));
    final progress = ref.watch(progressForBookProvider(bookId));
    final bookmarks = ref.watch(bookmarksForBookProvider(bookId));

    return Scaffold(
      body: SafeArea(
        child: book.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => Padding(
            padding: const EdgeInsets.all(MoodLayoutTokens.screenPadding),
            child: MoodEmptyState(
              title: l10n.loadErrorTitle,
              message: error.toString(),
            ),
          ),
          data: (item) {
            if (item == null) {
              return Padding(
                padding: const EdgeInsets.all(MoodLayoutTokens.screenPadding),
                child: MoodEmptyState(
                  title: l10n.bookNotFoundTitle,
                  message: l10n.bookNotFoundMessage,
                ),
              );
            }

            final bookmarkItems = bookmarks.value ?? const <Bookmark>[];
            final progressEntry = progress.value;

            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: _BookScreenHeader(
                    title: l10n.bookPageTitle,
                    onBack: () => Navigator.of(context).maybePop(),
                    onEdit: () => unawaited(_editBook(context, ref, item)),
                    onDelete: () =>
                        unawaited(_confirmAndDeleteBook(context, ref, item)),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      MoodLayoutTokens.screenPadding,
                      6,
                      MoodLayoutTokens.screenPadding,
                      0,
                    ),
                    child: _BookHero(
                      book: item,
                      progress: progressEntry,
                      bookmarkCount: bookmarkItems.length,
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      MoodLayoutTokens.screenPadding,
                      20,
                      MoodLayoutTokens.screenPadding,
                      0,
                    ),
                    child: _RatingCard(
                      rating: item.rating,
                      onChanged: (rating) {
                        ref
                            .read(libraryRepositoryProvider)
                            .setRating(item.id, rating);
                      },
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      MoodLayoutTokens.screenPadding,
                      20,
                      MoodLayoutTokens.screenPadding,
                      0,
                    ),
                    child: _BestQuotesSection(book: item),
                  ),
                ),
                // The prototype keeps bookmarks on the dedicated two-level
                // bookmarks screen; they are intentionally not repeated here.
                const SliverToBoxAdapter(child: SizedBox(height: 32)),
              ],
            );
          },
        ),
      ),
    );
  }
}

Future<void> _editBook(BuildContext context, WidgetRef ref, Book book) async {
  final l10n = AppLocalizations.of(context);
  final saved = await showBookMetadataEditorSheet(
    context,
    book: book,
    onSave:
        ({
          required String title,
          required String author,
          String? coverImagePath,
          bool removeCover = false,
        }) {
          return ref
              .read(libraryRepositoryProvider)
              .updateBookDetails(
                bookId: book.id,
                title: title,
                author: author,
                coverImagePath: coverImagePath,
                removeCover: removeCover,
              );
        },
  );
  if (saved == true && context.mounted) {
    MoodToast.show(context, l10n.bookUpdatedToast);
  }
}

Future<void> _confirmAndDeleteBook(
  BuildContext context,
  WidgetRef ref,
  Book book,
) async {
  final l10n = AppLocalizations.of(context);
  final tokens = context.moodTokens;
  final confirmed = await showModalBottomSheet<bool>(
    context: context,
    useRootNavigator: true,
    backgroundColor: tokens.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (sheetContext) {
      return SafeArea(
        top: false,
        child: Padding(
          key: const Key('book-delete-sheet'),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.deleteBookConfirmTitle,
                style: Theme.of(sheetContext).textTheme.titleLarge?.copyWith(
                  fontFamily: 'Lora',
                  fontSize: 21,
                  color: tokens.textPrimary,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                l10n.deleteBookConfirmMessage,
                style: Theme.of(sheetContext).textTheme.bodyMedium
                    ?.copyWith(color: tokens.textSecondary, height: 1.4),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      key: const Key('book-delete-cancel'),
                      onPressed: () => Navigator.of(sheetContext).pop(false),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: tokens.textPrimary,
                        side: BorderSide(color: tokens.border),
                        minimumSize: const Size(0, 48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(l10n.cancelButton),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      key: const Key('book-delete-confirm'),
                      onPressed: () => Navigator.of(sheetContext).pop(true),
                      style: FilledButton.styleFrom(
                        backgroundColor: tokens.bookAction,
                        foregroundColor: tokens.onAction,
                        minimumSize: const Size(0, 48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(l10n.deleteBookConfirmAction),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
  if (confirmed != true) {
    return;
  }
  await ref.read(libraryRepositoryProvider).softDeleteBook(book.id);
  if (!context.mounted) {
    return;
  }
  MoodToast.show(context, l10n.bookMovedToTrashToast);
  unawaited(Navigator.of(context).maybePop());
}

class _BookScreenHeader extends StatelessWidget {
  const _BookScreenHeader({
    required this.title,
    required this.onBack,
    required this.onEdit,
    required this.onDelete,
  });

  final String title;
  final VoidCallback onBack;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final tokens = context.moodTokens;
    return Padding(
      // `.bk-hd`: compact controls rather than a full page title.
      padding: const EdgeInsets.fromLTRB(
        12,
        MoodLayoutTokens.compactHeaderTopPadding,
        12,
        8,
      ),
      child: Row(
        children: [
          SizedBox(
            width: 40,
            height: 40,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onBack,
                borderRadius: BorderRadius.circular(12),
                child: Icon(
                  LucideIcons.chevronLeft,
                  size: 24,
                  color: tokens.textPrimary,
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: tokens.textSecondary,
                ),
              ),
            ),
          ),
          SizedBox(
            width: 40,
            height: 40,
            child: IconButton(
              key: const Key('book-edit-button'),
              onPressed: onEdit,
              tooltip: AppLocalizations.of(context).editBookTooltip,
              padding: EdgeInsets.zero,
              icon: Icon(
                LucideIcons.pencil,
                size: 18,
                color: tokens.textSecondary,
              ),
              style: IconButton.styleFrom(
                backgroundColor: tokens.surface.withValues(alpha: 0.48),
                shape: CircleBorder(side: BorderSide(color: tokens.border)),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 40,
            height: 40,
            child: IconButton(
              key: const Key('book-delete-button'),
              onPressed: onDelete,
              tooltip: AppLocalizations.of(context).deleteBookTooltip,
              padding: EdgeInsets.zero,
              icon: Icon(
                LucideIcons.trash2,
                size: 18,
                color: tokens.textSecondary,
              ),
              style: IconButton.styleFrom(
                backgroundColor: tokens.surface.withValues(alpha: 0.48),
                shape: CircleBorder(side: BorderSide(color: tokens.border)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BookHero extends ConsumerWidget {
  const _BookHero({
    required this.book,
    required this.progress,
    required this.bookmarkCount,
  });

  final Book book;
  final ReadingProgress? progress;
  final int bookmarkCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.moodTokens;
    final isEmpty = book.totalLocations == 0;
    final percent = progress == null
        ? 0
        : (progress!.percent.clamp(0.0, 1.0) * 100).round();

    String continueMeta;
    if (isEmpty) {
      continueMeta = l10n.bookEmptyMeta;
    } else if (progress == null) {
      continueMeta = l10n.continueMetaStart;
    } else {
      final page = readingProgressPageNumber(
        location: progress!.location,
        percent: progress!.percent,
        totalLocations: book.totalLocations,
      );
      continueMeta = page == null
          ? l10n.continueMetaChapter(progress!.chapterIndex + 1)
          : l10n.continueMetaChapterPage(progress!.chapterIndex + 1, page);
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: 92, child: MoodBookCover(book: book)),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      book.title,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontFamily: 'Lora',
                        fontSize: 21,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      book.author,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: tokens.textSecondary),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        // Chapter totals are not stored offline. Keep the
                        // prototype's next truthful stats instead of exposing
                        // the raw file format as a pseudo-statistic.
                        if (book.totalLocations > 0)
                          _StatPill(l10n.pagesCount(book.totalLocations)),
                        _StatPill(l10n.bookmarkCount(bookmarkCount)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Semantics(
                  label: l10n.readingProgressSemantic,
                  value: '$percent%',
                  child: MoodProgressBar(
                    value: percent / 100,
                    variant: MoodProgressVariant.book,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 34),
                child: Text(
                  l10n.percentValue(percent),
                  textAlign: TextAlign.right,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: tokens.textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Opacity(
                  opacity: isEmpty ? 0.55 : 1,
                  child: Material(
                    color: tokens.bookAction,
                    borderRadius: BorderRadius.circular(18),
                    child: InkWell(
                      key: const Key('book-continue-button'),
                      borderRadius: BorderRadius.circular(18),
                      onTap: () {
                        if (isEmpty) {
                          MoodToast.show(context, l10n.bookEmptyToast);
                          return;
                        }
                        openBookInReader(context, book);
                      },
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 60),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: tokens.onAction.withValues(alpha: 0.2),
                              ),
                              child: Icon(
                                LucideIcons.play,
                                size: 19,
                                color: tokens.onAction,
                              ),
                            ),
                            const SizedBox(width: 13),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    l10n.continueAction,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(
                                          color: tokens.onAction,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                        ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    continueMeta,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(
                                          color: tokens.onAction.withValues(
                                            alpha: 0.88,
                                          ),
                                          fontSize: 12,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 13),
              _FavoriteButton(book: book),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = context.moodTokens;
    return Container(
      constraints: const BoxConstraints(minHeight: 24),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: tokens.bookPill,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: tokens.active,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _FavoriteButton extends ConsumerWidget {
  const _FavoriteButton({required this.book});

  final Book book;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.moodTokens;
    final favorite = book.isFavorite;
    return Material(
      color: favorite
          ? tokens.bookAction.withValues(alpha: 0.07)
          : Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: tokens.bookAction, width: 2),
      ),
      child: InkWell(
        key: const Key('book-favorite-button'),
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          ref.read(libraryRepositoryProvider).setFavorite(book.id, !favorite);
          MoodToast.show(
            context,
            favorite
                ? l10n.removedFromFavoritesToast
                : l10n.addedToFavoritesToast,
          );
        },
        child: Container(
          width: 62,
          constraints: const BoxConstraints(minHeight: 60),
          alignment: Alignment.center,
          child: Semantics(
            button: true,
            toggled: favorite,
            label: favorite ? l10n.removeFromFavorites : l10n.addToFavorites,
            child: ExcludeSemantics(
              child: _HeartIcon(filled: favorite, color: tokens.bookAction),
            ),
          ),
        ),
      ),
    );
  }
}

/// Lucide's heart is an outline-only font icon, so Flutter's variable-font
/// `Icon.fill` does not produce the filled state from the prototype. Draw the
/// Lucide heart path directly; it is small, deterministic and can switch
/// between stroke-only and filled rendering.
class _HeartIcon extends StatelessWidget {
  const _HeartIcon({required this.filled, required this.color});

  final bool filled;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size.square(27),
      painter: _HeartPainter(filled: filled, color: color),
    );
  }
}

class _HeartPainter extends CustomPainter {
  const _HeartPainter({required this.filled, required this.color});

  final bool filled;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 ||
        size.height <= 0 ||
        !size.width.isFinite ||
        !size.height.isFinite) {
      return;
    }
    final scale = math.min(size.width, size.height) / 24;
    if (!scale.isFinite || scale <= 0) {
      return;
    }

    canvas.save();
    canvas.translate(
      (size.width - 24 * scale) / 2,
      (size.height - 24 * scale) / 2,
    );
    canvas.scale(scale);

    // Lucide heart, normalized to its 24x24 viewbox:
    // M19 14c1.49-1.46 3-3.21 3-5.5A5.5 5.5 0 0 0 16.5 3c-1.76
    // 0-3 .5-4.5 2-1.5-1.5-2.74-2-4.5-2A5.5 5.5 0 0 0 2 8.5c0
    // 2.3 1.5 4.05 3 5.5l7 7Z
    final path = Path()
      ..moveTo(19, 14)
      ..cubicTo(20.49, 12.54, 22, 10.79, 22, 8.5)
      ..arcToPoint(
        const Offset(16.5, 3),
        radius: const Radius.circular(5.5),
        clockwise: false,
      )
      ..cubicTo(14.74, 3, 13.5, 3.5, 12, 5)
      ..cubicTo(10.5, 3.5, 9.26, 3, 7.5, 3)
      ..arcToPoint(
        const Offset(2, 8.5),
        radius: const Radius.circular(5.5),
        clockwise: false,
      )
      ..cubicTo(2, 10.8, 3.51, 12.55, 5, 14)
      ..lineTo(12, 21)
      ..close();

    if (filled) {
      canvas.drawPath(path, Paint()..color = color);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_HeartPainter oldDelegate) {
    return oldDelegate.filled != filled || oldDelegate.color != color;
  }
}

class _RatingCard extends StatelessWidget {
  const _RatingCard({required this.rating, required this.onChanged});

  final int rating;
  final ValueChanged<int> onChanged;

  String _titleFor(AppLocalizations l10n, int value) {
    return switch (value) {
      1 => l10n.ratingTitle1,
      2 => l10n.ratingTitle2,
      3 => l10n.ratingTitle3,
      4 => l10n.ratingTitle4,
      5 => l10n.ratingTitle5,
      _ => l10n.ratePromptTitle,
    };
  }

  String _subtitleFor(AppLocalizations l10n, int value) {
    return switch (value) {
      1 => l10n.ratingSubtitle1,
      2 => l10n.ratingSubtitle2,
      3 => l10n.ratingSubtitle3,
      4 => l10n.ratingSubtitle4,
      5 => l10n.ratingSubtitle5,
      _ => l10n.ratePrompt,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.moodTokens;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: tokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.myRatingTitle,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: tokens.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(5, (index) {
              final value = index + 1;
              final color = Color.lerp(
                tokens.bookPill,
                tokens.bookAction,
                (value - 1) / 4,
              )!;
              final selected = value == rating;
              return Semantics(
                button: true,
                checked: selected,
                label: l10n.ratingOptionLabel(value, _titleFor(l10n, value)),
                child: InkWell(
                  key: Key('rating-dot-$value'),
                  customBorder: const CircleBorder(),
                  onTap: () => onChanged(value),
                  child: Container(
                    width: 48,
                    height: 48,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected ? color : Colors.transparent,
                        width: 1.5,
                      ),
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: color,
                        border: Border.all(
                          color: tokens.textPrimary.withValues(alpha: 0.22),
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 18),
          Center(
            child: Text(
              _titleFor(l10n, rating),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontFamily: 'Lora',
                fontSize: 22,
                height: 1.25,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Center(
            child: Text(
              _subtitleFor(l10n, rating),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: tokens.textSecondary,
                fontSize: 15,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BestQuotesSection extends ConsumerWidget {
  const _BestQuotesSection({required this.book});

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
            padding: const EdgeInsets.only(top: 2),
            child: MoodButton(
              key: const Key('quote-picker-open'),
              label: l10n.quotePickerOpen,
              kind: MoodButtonKind.ghost,
              onPressed: () => _openQuotePicker(context, ref),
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
        return _QuotePickerSheet(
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

class _QuotePickerSheet extends ConsumerStatefulWidget {
  const _QuotePickerSheet({
    required this.book,
    required this.bookmarks,
    required this.initialSelection,
  });

  final Book book;
  final List<Bookmark> bookmarks;
  final List<String> initialSelection;

  @override
  ConsumerState<_QuotePickerSheet> createState() => _QuotePickerSheetState();
}

class _QuotePickerSheetState extends ConsumerState<_QuotePickerSheet> {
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
