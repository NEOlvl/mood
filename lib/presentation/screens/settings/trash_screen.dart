import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/application/library/library_providers.dart';
import 'package:mood/domain/entities/book.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/components/mood_book_cover.dart';
import 'package:mood/presentation/components/mood_empty_state.dart';
import 'package:mood/presentation/components/mood_page_header.dart';
import 'package:mood/presentation/components/mood_toast.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';

class TrashScreen extends ConsumerWidget {
  const TrashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final trashedBooks = ref.watch(trashedBooksProvider);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                MoodLayoutTokens.screenPadding,
                MoodLayoutTokens.screenHeaderTopPadding,
                MoodLayoutTokens.screenPadding,
                18,
              ),
              child: MoodPageHeader(
                title: l10n.settingsTrash,
                onBack: context.pop,
              ),
            ),
            Expanded(
              child: trashedBooks.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, stackTrace) => Padding(
                  padding: const EdgeInsets.all(MoodLayoutTokens.screenPadding),
                  child: MoodEmptyState(
                    title: l10n.loadErrorTitle,
                    message: error.toString(),
                  ),
                ),
                data: (books) {
                  if (books.isEmpty) {
                    return ListView(
                      padding: const EdgeInsets.all(
                        MoodLayoutTokens.screenPadding,
                      ),
                      children: [
                        const SizedBox(height: 48),
                        MoodEmptyState(
                          title: l10n.trashEmptyTitle,
                          message: l10n.trashEmptyMessage,
                        ),
                      ],
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      MoodLayoutTokens.screenPadding,
                      0,
                      MoodLayoutTokens.screenPadding,
                      32,
                    ),
                    itemCount: books.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final book = books[index];
                      return _TrashBookCard(
                        key: Key('trash-book-row-${book.id}'),
                        book: book,
                        onRestore: () =>
                            unawaited(_restoreBook(context, ref, book)),
                        onDeleteForever: () => unawaited(
                          _confirmDeleteForever(context, ref, book),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _restoreBook(
  BuildContext context,
  WidgetRef ref,
  Book book,
) async {
  await ref.read(libraryRepositoryProvider).restoreBook(book.id);
  if (!context.mounted) {
    return;
  }
  MoodToast.show(context, AppLocalizations.of(context).bookRestoredToast);
}

Future<void> _confirmDeleteForever(
  BuildContext context,
  WidgetRef ref,
  Book book,
) async {
  final l10n = AppLocalizations.of(context);
  final tokens = context.moodTokens;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      key: const Key('trash-delete-forever-dialog'),
      title: Text(l10n.deleteForeverConfirmTitle),
      content: Text(l10n.deleteForeverConfirmMessage),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(l10n.cancelButton),
        ),
        TextButton(
          key: const Key('trash-delete-forever-confirm'),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          style: TextButton.styleFrom(foregroundColor: tokens.bookAction),
          child: Text(l10n.deleteForeverAction),
        ),
      ],
    ),
  );
  if (confirmed != true) {
    return;
  }
  await ref.read(libraryRepositoryProvider).deleteBookForever(book.id);
  if (!context.mounted) {
    return;
  }
  MoodToast.show(context, l10n.bookDeletedForeverToast);
}

class _TrashBookCard extends StatelessWidget {
  const _TrashBookCard({
    required this.book,
    required this.onRestore,
    required this.onDeleteForever,
    super.key,
  });

  final Book book;
  final VoidCallback onRestore;
  final VoidCallback onDeleteForever;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.moodTokens;
    final deletedAt = book.deletedAt;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tokens.border),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: 46, child: MoodBookCover(book: book)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      book.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontFamily: 'Lora',
                        fontSize: 15,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      book.author,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: tokens.textSecondary),
                    ),
                    if (deletedAt != null) ...[
                      const SizedBox(height: 5),
                      Text(
                        l10n.trashDeletedAt(
                          DateFormat('dd.MM.yyyy').format(deletedAt.toLocal()),
                        ),
                        style: Theme.of(context).textTheme.labelSmall
                            ?.copyWith(color: tokens.textSecondary),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: Key('trash-restore-${book.id}'),
                  onPressed: onRestore,
                  icon: const Icon(LucideIcons.undo2, size: 16),
                  label: Text(
                    l10n.restoreBookAction,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: tokens.active,
                    side: BorderSide(color: tokens.active),
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    textStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  key: Key('trash-delete-${book.id}'),
                  onPressed: onDeleteForever,
                  icon: const Icon(LucideIcons.trash2, size: 16),
                  label: Text(
                    l10n.deleteForeverAction,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: tokens.bookAction,
                    side: BorderSide(
                      color: tokens.bookAction.withValues(alpha: 0.72),
                    ),
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    textStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
