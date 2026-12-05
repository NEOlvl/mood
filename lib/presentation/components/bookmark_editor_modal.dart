import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/application/library/library_providers.dart';
import 'package:mood/domain/entities/bookmark.dart';
import 'package:mood/presentation/screens/reader/reader_bookmark_sheets.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';
import 'package:mood/presentation/components/mood_toast.dart';
import 'package:mood/l10n/generated/app_localizations.dart';

Future<void> showBookmarkEditorModal(
  BuildContext context, {
  required Bookmark bookmark,
  required void Function(String title, String note, String? colorOrNull) onSave,
  required VoidCallback onDelete,
}) {
  // Library-level bookmark editing follows the selected application theme;
  // in-reader editing continues to use the independent reader theme.
  final tokens = context.moodTokens.toReaderTokens();
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: tokens.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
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
              initialColorOrNull: bookmark.colorOrNull,
              isEditing: true,
              onSaveWithColor: (title, note, colorOrNull) {
                Navigator.of(sheetContext).pop();
                onSave(title, note, colorOrNull);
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
    onSave: (title, note, colorOrNull) {
      final updated = Bookmark(
        id: bookmark.id,
        bookId: bookmark.bookId,
        chapterIndex: bookmark.chapterIndex,
        location: bookmark.location,
        color: colorOrNull,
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
