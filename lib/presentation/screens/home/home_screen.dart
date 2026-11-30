import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/application/library/library_providers.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/components/book_cards.dart';
import 'package:mood/presentation/components/continue_reading_card.dart';
import 'package:mood/presentation/components/mood_buttons.dart';
import 'package:mood/presentation/components/mood_empty_state.dart';
import 'package:mood/presentation/components/mood_search_field.dart';
import 'package:mood/presentation/components/mood_section_header.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';
import 'package:mood/presentation/utils/reader_navigation.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: ref.read(librarySearchQueryProvider),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final bootstrap = ref.watch(libraryBootstrapProvider);

    return Scaffold(
      body: SafeArea(
        child: bootstrap.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stackTrace) => Padding(
            padding: const EdgeInsets.all(MoodLayoutTokens.screenPadding),
            child: MoodEmptyState(
              title: l10n.loadErrorTitle,
              message: error.toString(),
            ),
          ),
          data: (_) => _HomeContent(searchController: _searchController),
        ),
      ),
    );
  }
}

class _HomeContent extends ConsumerWidget {
  const _HomeContent({required this.searchController});

  final TextEditingController searchController;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final query = ref.watch(librarySearchQueryProvider);
    final isSearching = query.trim().isNotEmpty;
    final books = ref.watch(filteredBooksProvider);
    final recentBooks = ref.watch(recentBooksProvider);
    final continueReading = ref.watch(continueReadingProvider);
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final recentRowHeight =
        184 + (textScale - 1).clamp(0.0, 0.6).toDouble() * 48;

    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              MoodLayoutTokens.screenPadding,
              18,
              MoodLayoutTokens.screenPadding,
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  label: l10n.libraryTitle,
                  child: const SizedBox.shrink(),
                ),
                MoodSearchField(
                  controller: searchController,
                  hint: l10n.searchLibraryHint,
                  onChanged: (value) {
                    ref
                        .read(librarySearchQueryProvider.notifier)
                        .setQuery(value);
                  },
                ),
              ],
            ),
          ),
        ),
        if (!isSearching) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                MoodLayoutTokens.screenPadding,
                24,
                MoodLayoutTokens.screenPadding,
                0,
              ),
              child: continueReading.when(
                loading: () => const SizedBox.shrink(),
                error: (error, stackTrace) => const SizedBox.shrink(),
                data: (item) {
                  if (item == null) {
                    return const SizedBox.shrink();
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      MoodSectionHeader(l10n.continueReadingTitle),
                      const SizedBox(height: 10),
                      ContinueReadingCard(
                        item: item,
                        onOpenBook: () =>
                            context.push('/books/${item.book.id}'),
                        onRead: () => openBookInReader(context, item.book),
                      ),
                    ],
                  );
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
                0,
              ),
              child: recentBooks.when(
                loading: () => const SizedBox.shrink(),
                error: (error, stackTrace) => const SizedBox.shrink(),
                data: (items) {
                  if (items.isEmpty) {
                    return const SizedBox.shrink();
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      MoodSectionHeader(l10n.recentBooksTitle),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: recentRowHeight,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: items.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(width: 12),
                          itemBuilder: (context, index) {
                            final book = items[index];
                            return RecentBookCard(
                              book: book,
                              onTap: () => context.push('/books/${book.id}'),
                            );
                          },
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                MoodLayoutTokens.screenPadding,
                18,
                MoodLayoutTokens.screenPadding,
                8,
              ),
              child: Semantics(
                button: true,
                label: l10n.addBook,
                child: InkWell(
                  onTap: () => context.push('/add'),
                  borderRadius: BorderRadius.circular(20),
                  child: MoodEmptyState(
                    title: l10n.addBookDropTitle,
                    message: l10n.addBookFormats,
                    action: MoodButton(
                      label: l10n.addBook,
                      kind: MoodButtonKind.secondary,
                      onPressed: () => context.push('/add'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              MoodLayoutTokens.screenPadding,
              10,
              MoodLayoutTokens.screenPadding,
              10,
            ),
            child: MoodSectionHeader(
              isSearching ? l10n.searchResultsTitle : l10n.allBooksTitle,
            ),
          ),
        ),
        books.when(
          loading: () => const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 60),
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
                    title: isSearching
                        ? l10n.nothingFoundTitle
                        : l10n.emptyLibraryTitle,
                    message: isSearching
                        ? l10n.nothingFoundMessage
                        : l10n.emptyLibraryMessage,
                    action: isSearching
                        ? null
                        : MoodButton(
                            label: l10n.addBook,
                            onPressed: () => context.push('/add'),
                          ),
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
                  final book = items[index];
                  return BookGridTile(
                    book: book,
                    onTap: () => context.push('/books/${book.id}'),
                  );
                }, childCount: items.length),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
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
          child: SizedBox(height: MoodLayoutTokens.bottomNavigationClearance),
        ),
      ],
    );
  }
}
