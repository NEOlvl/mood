import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/application/library/library_providers.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/components/book_cards.dart';
import 'package:mood/presentation/components/mood_empty_state.dart';
import 'package:mood/presentation/components/mood_page_header.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final favorites = ref.watch(favoriteBooksProvider);

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  MoodLayoutTokens.screenPadding,
                  MoodLayoutTokens.screenHeaderTopPadding,
                  MoodLayoutTokens.screenPadding,
                  18,
                ),
                child: MoodPageHeader(title: l10n.navFavorites),
              ),
            ),
            favorites.when(
              loading: () => const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 80),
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
              data: (books) {
                if (books.isEmpty) {
                  return SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: MoodLayoutTokens.screenPadding,
                        vertical: 20,
                      ),
                      child: MoodEmptyState(
                        title: l10n.favoritesEmptyTitle,
                        message: l10n.favoritesEmptyMessage,
                      ),
                    ),
                  );
                }
                return SliverPadding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: MoodLayoutTokens.screenPadding,
                  ),
                  sliver: SliverGrid(
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final book = books[index];
                      return BookGridTile(
                        book: book,
                        onTap: () => context.push('/books/${book.id}'),
                      );
                    }, childCount: books.length),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: MoodLayoutTokens.gridSpacing,
                          crossAxisSpacing: MoodLayoutTokens.gridSpacing,
                          childAspectRatio: 0.53,
                        ),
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
        ),
      ),
    );
  }
}
