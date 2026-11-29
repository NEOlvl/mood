import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/application/library/library_providers.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/components/bookmark_card.dart';
import 'package:mood/presentation/components/continue_reading_card.dart';
import 'package:mood/presentation/components/mood_book_cover.dart';
import 'package:mood/presentation/components/mood_buttons.dart';
import 'package:mood/presentation/components/mood_empty_state.dart';
import 'package:mood/presentation/components/mood_page_header.dart';
import 'package:mood/presentation/components/mood_rating.dart';
import 'package:mood/presentation/components/mood_section_header.dart';
import 'package:mood/presentation/components/mood_toast.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';
import 'package:mood/presentation/utils/location_utils.dart';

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

            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      MoodLayoutTokens.screenPadding,
                      18,
                      MoodLayoutTokens.screenPadding,
                      18,
                    ),
                    child: MoodPageHeader(
                      title: l10n.bookPageTitle,
                      onBack: () => Navigator.of(context).maybePop(),
                      trailing: MoodIconButton(
                        icon: LucideIcons.heart,
                        tooltip: item.isFavorite
                            ? l10n.removeFromFavorites
                            : l10n.addToFavorites,
                        selected: item.isFavorite,
                        onPressed: () {
                          ref
                              .read(libraryRepositoryProvider)
                              .setFavorite(item.id, !item.isFavorite);
                        },
                      ),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: MoodLayoutTokens.screenPadding,
                    ),
                    child: Column(
                      children: [
                        SizedBox(width: 150, child: MoodBookCover(book: item)),
                        const SizedBox(height: 18),
                        Text(
                          item.title,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 5),
                        Text(
                          item.author,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: context.moodTokens.textSecondary,
                              ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: context.moodTokens.bookPill,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            item.format.name.toUpperCase(),
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: context.moodTokens.active,
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        progress.when(
                          loading: () => const SizedBox(height: 6),
                          error: (error, stackTrace) =>
                              const SizedBox(height: 6),
                          data: (entry) {
                            if (entry == null) {
                              return const SizedBox(height: 6);
                            }
                            final page = locationPageNumber(entry.location);
                            return Column(
                              children: [
                                MoodProgressBar(value: entry.percent),
                                const SizedBox(height: 7),
                                Text(
                                  page == null
                                      ? formatPercent(entry.percent)
                                      : l10n.pageOf(page, item.totalLocations),
                                  style: Theme.of(context).textTheme.labelSmall
                                      ?.copyWith(
                                        color: context.moodTokens.textSecondary,
                                      ),
                                ),
                                const SizedBox(height: 12),
                              ],
                            );
                          },
                        ),
                        MoodButton(
                          label: l10n.readAction,
                          icon: LucideIcons.bookOpen,
                          expand: true,
                          onPressed: () {
                            ref
                                .read(libraryRepositoryProvider)
                                .markOpened(item.id, DateTime.now().toUtc());
                            MoodToast.show(context, l10n.readerStageComingSoon);
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      MoodLayoutTokens.screenPadding,
                      24,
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
                      24,
                      MoodLayoutTokens.screenPadding,
                      10,
                    ),
                    child: MoodSectionHeader(l10n.bookBookmarksTitle),
                  ),
                ),
                bookmarks.when(
                  loading: () => const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  ),
                  error: (error, stackTrace) => SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: MoodLayoutTokens.screenPadding,
                      ),
                      child: MoodEmptyState(
                        title: l10n.loadErrorTitle,
                        message: error.toString(),
                      ),
                    ),
                  ),
                  data: (items) {
                    if (items.isEmpty) {
                      return SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: MoodLayoutTokens.screenPadding,
                          ),
                          child: MoodEmptyState(
                            title: l10n.bookBookmarksEmptyTitle,
                            message: l10n.bookBookmarksEmptyMessage,
                          ),
                        ),
                      );
                    }
                    return SliverList.separated(
                      itemCount: items.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 9),
                      itemBuilder: (context, index) {
                        final bookmark = items[index];
                        return Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: MoodLayoutTokens.screenPadding,
                          ),
                          child: BookmarkCard(
                            bookmark: bookmark,
                            compactMeta: true,
                            showRibbon: false,
                            onTap: () => MoodToast.show(
                              context,
                              l10n.readerStageComingSoon,
                            ),
                            onEdit: () => MoodToast.show(
                              context,
                              l10n.bookmarkEditComingSoon,
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 32)),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _RatingCard extends StatelessWidget {
  const _RatingCard({required this.rating, required this.onChanged});

  final int rating;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.moodTokens;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: tokens.border),
      ),
      child: Column(
        children: [
          Text(
            l10n.myRatingTitle,
            style: Theme.of(context).textTheme.labelLarge
                ?.copyWith(color: tokens.active, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          MoodRatingDots(value: rating, onChanged: onChanged),
          const SizedBox(height: 10),
          Text(
            rating == 0 ? l10n.ratePrompt : l10n.ratingValue(rating),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
