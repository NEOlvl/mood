import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/application/library/library_providers.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/components/mood_book_cover.dart';
import 'package:mood/presentation/components/mood_empty_state.dart';
import 'package:mood/presentation/components/mood_page_header.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';

class BookmarksScreen extends ConsumerWidget {
  const BookmarksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final groups = ref.watch(bookmarkGroupsProvider);

    return Scaffold(
      body: SafeArea(
        child: groups.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => Padding(
            padding: const EdgeInsets.all(MoodLayoutTokens.screenPadding),
            child: MoodEmptyState(
              title: l10n.loadErrorTitle,
              message: error.toString(),
            ),
          ),
          data: (items) {
            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      MoodLayoutTokens.screenPadding,
                      22,
                      MoodLayoutTokens.screenPadding,
                      18,
                    ),
                    child: MoodPageHeader(title: l10n.navBookmarks),
                  ),
                ),
                if (items.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: MoodLayoutTokens.screenPadding,
                        vertical: 20,
                      ),
                      child: MoodEmptyState(
                        title: l10n.bookmarksEmptyTitle,
                        message: l10n.bookmarksEmptyMessage,
                      ),
                    ),
                  )
                else
                  SliverList.separated(
                    itemCount: items.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final group = items[index];
                      return Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: MoodLayoutTokens.screenPadding,
                        ),
                        child: _BookmarkBookCard(
                          group: group,
                          onTap: () =>
                              context.push('/bookmarks/book/${group.book.id}'),
                        ),
                      );
                    },
                  ),
                const SliverToBoxAdapter(
                  child: SizedBox(
                    height: MoodLayoutTokens.bottomNavigationClearance,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _BookmarkBookCard extends StatelessWidget {
  const _BookmarkBookCard({required this.group, required this.onTap});

  final BookmarkGroup group;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.moodTokens;
    final latest = group.bookmarks.first;
    return Semantics(
      button: true,
      label:
          '${group.book.title}, ${group.book.author}, '
          '${l10n.bookmarkCount(group.bookmarks.length)}',
      child: Material(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: tokens.border),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 58,
                  child: MoodBookCover(book: group.book, compact: true),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        group.book.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontSize: 15),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        group.book.author,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        latest.quoteText ??
                            latest.title ??
                            l10n.bookmarkFallbackTitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontFamily: 'Lora',
                          fontSize: 12,
                          color: tokens.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.bookPill,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    l10n.bookmarkCount(group.bookmarks.length),
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: tokens.active,
                      fontWeight: FontWeight.w700,
                    ),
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
