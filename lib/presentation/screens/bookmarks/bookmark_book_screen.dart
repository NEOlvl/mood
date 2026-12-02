import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/application/library/library_providers.dart';
import 'package:mood/domain/entities/bookmark.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/components/bookmark_card.dart';
import 'package:mood/presentation/components/bookmark_editor_modal.dart';
import 'package:mood/presentation/components/mood_empty_state.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';
import 'package:mood/presentation/utils/chapter_label_utils.dart';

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
                      MoodLayoutTokens.compactHeaderTopPadding,
                      MoodLayoutTokens.screenPadding,
                      12,
                    ),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: _BackToBooksButton(
                        label: l10n.allBooksTitle,
                        onTap: () => Navigator.of(context).maybePop(),
                      ),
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
                              Padding(
                                padding: EdgeInsets.fromLTRB(
                                  2,
                                  index == 0 ? 2 : 10,
                                  0,
                                  7,
                                ),
                                child: Text(
                                  formatChapterLabel(
                                    chapterNumber: group.chapterIndex + 1,
                                    chapterTitle: group.chapterTitle,
                                    chapterLabel: l10n.chapterLabel,
                                    chapterLabelTitled: l10n.chapterLabelTitled,
                                  ),
                                  style: Theme.of(context).textTheme.titleSmall
                                      ?.copyWith(
                                        color: context.moodTokens.active,
                                        fontFamily: 'Lora',
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                              ),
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
                                const SizedBox(height: 12),
                              ],
                              const SizedBox(height: 8),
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

class _BackToBooksButton extends StatelessWidget {
  const _BackToBooksButton({required this.label, required this.onTap});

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
          borderRadius: BorderRadius.circular(999),
          child: Container(
            constraints: const BoxConstraints(minHeight: 36),
            padding: const EdgeInsets.symmetric(horizontal: 13),
            decoration: BoxDecoration(
              color: tokens.surface.withValues(alpha: 0.72),
              border: Border.all(color: tokens.border),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(LucideIcons.chevronLeft, size: 16, color: tokens.active),
                const SizedBox(width: 7),
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: tokens.textPrimary,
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
