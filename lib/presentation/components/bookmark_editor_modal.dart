import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/application/library/library_providers.dart';
import 'package:mood/domain/entities/bookmark.dart';
import 'package:mood/presentation/screens/reader/reader_bookmark_sheets.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';
import 'package:mood/presentation/components/mood_toast.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/theme/reader_theme_tokens.dart';

ReaderThemeTokens readerTokensFromMood(MoodThemeTokens tokens) {
  return ReaderThemeTokens(
    background: tokens.canvas,
    surface: tokens.surface,
    border: tokens.border,
    primary: tokens.active,
    textPrimary: tokens.textPrimary,
    textSecondary: tokens.textSecondary,
    focus: tokens.active,
    onPrimary: tokens.onAction,
  );
}

Future<void> showBookmarkEditorModal(
  BuildContext context, {
  required Bookmark bookmark,
  required void Function(String title, String note) onSave,
  required VoidCallback onDelete,
}) {
  final tokens = readerTokensFromMood(context.moodTokens);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: tokens.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) {
      return SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: 20 + MediaQuery.of(sheetContext).viewInsets.bottom,
          ),
          child: SingleChildScrollView(
            child: BookmarkEditorSheet(
              tokens: tokens,
              quoteText: bookmark.quoteText,
              metaText: bookmark.chapterTitle ?? '',
              initialTitle: bookmark.title ?? '',
              initialNote: bookmark.note ?? '',
              isEditing: true,
              onSave: (title, note) {
                Navigator.of(sheetContext).pop();
                onSave(title, note);
              },
              onCancel: () => Navigator.of(sheetContext).pop(),
              onDelete: () {
                Navigator.of(sheetContext).pop();
                onDelete();
              },
            ),
          ),
        ),
      );
    },
  );
}

void openBookmarkEditor(
  BuildContext context,
  WidgetRef ref,
  Bookmark bookmark,
) {
  final l10n = AppLocalizations.of(context);
  showBookmarkEditorModal(
    context,
    bookmark: bookmark,
    onSave: (title, note) {
      final updated = Bookmark(
        id: bookmark.id,
        bookId: bookmark.bookId,
        chapterIndex: bookmark.chapterIndex,
        location: bookmark.location,
        color: bookmark.color,
        createdAt: bookmark.createdAt,
        updatedAt: DateTime.now().toUtc(),
        quoteText: bookmark.quoteText,
        title: title.isNotEmpty
            ? title
            : (bookmark.quoteText != null && bookmark.quoteText!.length > 40
                  ? bookmark.quoteText!.substring(0, 40)
                  : bookmark.quoteText),
        note: note.isNotEmpty ? note : null,
        page: bookmark.page,
        chapterTitle: bookmark.chapterTitle,
      );
      ref.read(bookmarkRepositoryProvider).upsertBookmark(updated);
      MoodToast.show(context, l10n.bookmarkUpdatedToast);
    },
    onDelete: () {
      ref.read(bookmarkRepositoryProvider).deleteBookmark(bookmark.id);
      MoodToast.show(context, l10n.bookmarkDeletedToast);
    },
  );
}
