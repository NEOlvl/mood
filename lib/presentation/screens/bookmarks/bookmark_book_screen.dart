import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/application/library/library_providers.dart';
import 'package:mood/domain/entities/bookmark.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/components/bookmark_card.dart';
import 'package:mood/presentation/components/bookmark_editor_modal.dart';
import 'package:mood/presentation/components/mood_empty_state.dart';
import 'package:mood/presentation/components/mood_page_header.dart';
import 'package:mood/presentation/components/mood_section_header.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';

class BookmarkBookScreen extends ConsumerWidget {
  const BookmarkBookScreen({required this.bookId, super.key});

  final String bookId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final book = ref.watch(bookProvider(bookId));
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
                      16,
                    ),
                    child: MoodPageHeader(
                      title: item.title,
                      subtitle: item.author,
                      onBack: () => Navigator.of(context).maybePop(),
                    ),
                  ),
                ),
                bookmarks.when(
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
                  data: (items) {
                    if (items.isEmpty) {
                      return SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: MoodLayoutTokens.screenPadding,
                          ),
                          child: MoodEmptyState(
                            title: l10n.bookmarksEmptyTitle,
                            message: l10n.bookmarksEmptyMessage,
                          ),
                        ),
                      );
                    }
                    final groups = _chapterGroups(items);
                    return SliverList.builder(
                      itemCount: groups.length,
                      itemBuilder: (context, index) {
                        final group = groups[index];
                        return Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: MoodLayoutTokens.screenPadding,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              MoodSectionHeader(
                                group.chapterTitle == null
                                    ? l10n.chapterLabel(group.chapterIndex + 1)
                                    : l10n.chapterLabelTitled(
                                        group.chapterIndex + 1,
                                        group.chapterTitle!,
                                      ),
                              ),
                              const SizedBox(height: 7),
                              for (final bookmark in group.bookmarks) ...[
                                BookmarkCard(
                                  bookmark: bookmark,
                                  compactMeta: true,
                                  showRibbon: false,
                                  onTap: () => context.push(
                                    '/reader/${bookmark.bookId}'
                                    '?cfi=${Uri.encodeComponent(bookmark.location)}',
                                  ),
                                  onEdit: () => openBookmarkEditor(
                                    context,
                                    ref,
                                    bookmark,
                                  ),
                                ),
                                const SizedBox(height: 9),
                              ],
                              const SizedBox(height: 9),
                            ],
                          ),
                        );
                      },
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

  List<_ChapterGroup> _chapterGroups(List<Bookmark> bookmarks) {
    final byChapter = <int, List<Bookmark>>{};
    for (final bookmark in bookmarks) {
      byChapter
          .putIfAbsent(bookmark.chapterIndex, () => <Bookmark>[])
          .add(bookmark);
    }
    final chapters = byChapter.keys.toList()..sort();
    return chapters
        .map(
          (chapter) => _ChapterGroup(
            chapterIndex: chapter,
            bookmarks: byChapter[chapter]!,
          ),
        )
        .toList();
  }
}

class _ChapterGroup {
  const _ChapterGroup({required this.chapterIndex, required this.bookmarks});

  final int chapterIndex;
  final List<Bookmark> bookmarks;

  String? get chapterTitle {
    for (final bookmark in bookmarks) {
      final title = bookmark.chapterTitle?.trim();
      if (title != null && title.isNotEmpty) {
        return title;
      }
    }
    return null;
  }
}
