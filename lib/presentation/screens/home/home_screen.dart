import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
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
    final tokens = context.moodTokens;
    final query = ref.watch(librarySearchQueryProvider);
    final isSearching = query.trim().isNotEmpty;
    final books = ref.watch(filteredBooksProvider);
    final recentBooks = ref.watch(recentBooksProvider);
    final continueReading = ref.watch(continueReadingProvider);
    final gridAspectRatio = _libraryGridAspectRatio(context);

    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            // Keep the search capsule close to the status bar; the prototype's
            // larger browser chrome is already represented by the SafeArea.
            padding: const EdgeInsets.fromLTRB(
              18,
              MoodLayoutTokens.homeSearchTopPadding,
              18,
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
        SliverToBoxAdapter(
          child: Padding(
            // The search field reserves six extra pixels for its touch target;
            // compensate here so the visible label starts at the prototype's
            // 14px gap below the 38px capsule.
            padding: const EdgeInsets.fromLTRB(
              MoodLayoutTokens.screenPadding,
              8,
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
                    const SizedBox(height: 12),
                    ContinueReadingCard(
                      item: item,
                      onOpenBook: () => context.push('/books/${item.book.id}'),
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
              14,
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
                final visible = items.take(3).toList();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MoodSectionHeader(l10n.recentBooksTitle),
                    const SizedBox(height: 12),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        const gap = 14.0;
                        final cardWidth = math.min(
                          104.0,
                          math.max(0.0, (constraints.maxWidth - gap * 2) / 3),
                        );
                        return Row(
                          children: [
                            for (
                              var index = 0;
                              index < visible.length;
                              index++
                            ) ...[
                              if (index > 0) const SizedBox(width: gap),
                              RecentBookCard(
                                book: visible[index],
                                width: cardWidth,
                                onTap: () =>
                                    context.push('/books/${visible[index].id}'),
                              ),
                            ],
                          ],
                        );
                      },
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
              0,
            ),
            child: _AddBookButton(
              label: l10n.addBook,
              onTap: () => context.push('/add'),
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
              padding: const EdgeInsets.fromLTRB(
                MoodLayoutTokens.screenPadding,
                18,
                MoodLayoutTokens.screenPadding,
                0,
              ),
              child: MoodEmptyState(
                title: l10n.loadErrorTitle,
                message: error.toString(),
              ),
            ),
          ),
          data: (items) {
            if (items.isEmpty) {
              if (isSearching) {
                return SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: MoodLayoutTokens.screenPadding,
                      vertical: 32,
                    ),
                    child: Text(
                      l10n.nothingFoundTitle,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium
                          ?.copyWith(color: tokens.textSecondary, fontSize: 14),
                    ),
                  ),
                );
              }
              return SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    MoodLayoutTokens.screenPadding,
                    18,
                    MoodLayoutTokens.screenPadding,
                    0,
                  ),
                  child: MoodEmptyState(
                    title: l10n.emptyLibraryTitle,
                    message: l10n.emptyLibraryMessage,
                    action: MoodButton(
                      label: l10n.addBook,
                      onPressed: () => context.push('/add'),
                    ),
                  ),
                ),
              );
            }
            return SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                MoodLayoutTokens.screenPadding,
                18,
                MoodLayoutTokens.screenPadding,
                24,
              ),
              sliver: SliverGrid(
                delegate: SliverChildBuilderDelegate((context, index) {
                  final book = items[index];
                  return BookGridTile(
                    book: book,
                    onTap: () => context.push('/books/${book.id}'),
                  );
                }, childCount: items.length),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 18,
                  crossAxisSpacing: MoodLayoutTokens.gridSpacing,
                  childAspectRatio: gridAspectRatio,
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

/// Computes the grid cell ratio from the real narrow-screen cell width rather
/// than using one global constant. A fixed 0.5 ratio fits wide emulators but
/// under-allocates the two-line title/author block on 320–360dp phones, which
/// makes debug builds paint Flutter's black/yellow overflow ribbon.
double _libraryGridAspectRatio(BuildContext context) {
  const crossAxisCount = 3;
  final screenWidth = MediaQuery.sizeOf(context).width;
  final cellWidth =
      (screenWidth -
          MoodLayoutTokens.screenPadding * 2 -
          MoodLayoutTokens.gridSpacing * (crossAxisCount - 1)) /
      crossAxisCount;
  if (!cellWidth.isFinite || cellWidth <= 0) {
    return 0.46;
  }

  final textScaler = MediaQuery.textScalerOf(context);
  // Cover (2:3) + 6dp gap + up to two lines of the 12/1.25 Lora title +
  // 2dp gap + one 11dp author line + a small rounding allowance.
  final titleHeight = textScaler.scale(12 * 1.25 * 2);
  final authorHeight = textScaler.scale(11 * 1.3);
  final cellHeight = cellWidth * 1.5 + 6 + titleHeight + 2 + authorHeight + 4;
  if (!cellHeight.isFinite || cellHeight <= 0) {
    return 0.46;
  }
  return (cellWidth / cellHeight).clamp(0.35, 0.58).toDouble();
}

class _AddBookButton extends StatelessWidget {
  const _AddBookButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.moodTokens;
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: MoodDashedBorder(
            color: tokens.active,
            radius: 14,
            width: 1.5,
            child: Container(
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 52),
              alignment: Alignment.center,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(LucideIcons.plus, size: 20, color: tokens.active),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: tokens.active,
                      ),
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
