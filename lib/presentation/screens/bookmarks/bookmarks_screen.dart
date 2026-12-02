import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/application/library/library_providers.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/components/book_cards.dart';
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
            final scaleExtra = (MediaQuery.textScalerOf(context).scale(1) - 1)
                .clamp(0.0, 0.6)
                .toDouble();
            final gridAspectRatio = 0.5 / (1 + scaleExtra * 0.22);

            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      MoodLayoutTokens.screenPadding,
                      MoodLayoutTokens.screenHeaderTopPadding,
                      MoodLayoutTokens.screenPadding,
                      14,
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
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      MoodLayoutTokens.screenPadding,
                      0,
                      MoodLayoutTokens.screenPadding,
                      24,
                    ),
                    sliver: SliverGrid(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final group = items[index];
                        return BookGridTile(
                          book: group.book,
                          onTap: () =>
                              context.push('/bookmarks/book/${group.book.id}'),
                        );
                      }, childCount: items.length),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        mainAxisSpacing: 18,
                        crossAxisSpacing: MoodLayoutTokens.gridSpacing,
                        childAspectRatio: gridAspectRatio,
                      ),
                    ),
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
