import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/domain/entities/bookmark.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/screens/reader/reader_sheets.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';
import 'package:mood/presentation/theme/reader_theme_tokens.dart';
import 'package:mood/presentation/utils/color_utils.dart';

class BookmarkEditorSheet extends StatefulWidget {
  const BookmarkEditorSheet({
    required this.tokens,
    required this.quoteText,
    required this.metaText,
    required this.initialTitle,
    required this.initialNote,
    required this.isEditing,
    required this.onSave,
    required this.onCancel,
    this.onDelete,
    super.key,
  });

  final ReaderThemeTokens tokens;
  final String? quoteText;
  final String metaText;
  final String initialTitle;
  final String initialNote;
  final bool isEditing;
  final void Function(String title, String note) onSave;
  final VoidCallback onCancel;
  final VoidCallback? onDelete;

  @override
  State<BookmarkEditorSheet> createState() => _BookmarkEditorSheetState();
}

class _BookmarkEditorSheetState extends State<BookmarkEditorSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _noteController;
  bool _deleteArmed = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.initialTitle);
    _noteController = TextEditingController(text: widget.initialNote);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = widget.tokens;
    final quote = widget.quoteText?.trim();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: ReaderSheetTitle(
                widget.isEditing
                    ? l10n.editBookmark
                    : l10n.readerNewBookmarkTitle,
                tokens: tokens,
              ),
            ),
            SizedBox(
              width: MoodLayoutTokens.minTapTarget,
              height: MoodLayoutTokens.minTapTarget,
              child: IconButton(
                key: const Key('bookmark-editor-close'),
                icon: const Icon(LucideIcons.x, size: 20),
                color: tokens.textPrimary,
                tooltip: l10n.cancelButton,
                style: IconButton.styleFrom(
                  backgroundColor: tokens.textPrimary.withValues(alpha: 0.06),
                ),
                onPressed: widget.onCancel,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (quote != null && quote.isNotEmpty)
          Container(
            width: double.infinity,
            constraints: const BoxConstraints(maxHeight: 88),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              color: tokens.background,
              borderRadius: BorderRadius.circular(10),
              border: Border(left: BorderSide(color: tokens.primary, width: 4)),
            ),
            child: SingleChildScrollView(
              child: Text(
                quote,
                style: TextStyle(
                  fontFamily: 'Literata',
                  fontSize: 14,
                  height: 1.5,
                  color: tokens.textPrimary,
                ),
              ),
            ),
          ),
        if (widget.metaText.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              widget.metaText,
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: tokens.textSecondary),
            ),
          ),
        const SizedBox(height: 14),
        Text(
          l10n.bookmarkTitleFieldLabel,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: tokens.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          key: const Key('bookmark-editor-title'),
          controller: _titleController,
          maxLength: 60,
          style: TextStyle(fontSize: 14, color: tokens.textPrimary),
          cursorColor: tokens.primary,
          decoration: _fieldDecoration(tokens, l10n.bookmarkTitleFieldHint),
        ),
        const SizedBox(height: 6),
        Text(
          l10n.bookmarkNoteFieldLabel,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: tokens.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          key: const Key('bookmark-editor-note'),
          controller: _noteController,
          minLines: 2,
          maxLines: 4,
          style: TextStyle(fontSize: 14, color: tokens.textPrimary),
          cursorColor: tokens.primary,
          decoration: _fieldDecoration(tokens, l10n.bookmarkNoteFieldHint),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                key: const Key('bookmark-editor-cancel'),
                onPressed: widget.onCancel,
                style: OutlinedButton.styleFrom(
                  foregroundColor: tokens.primary,
                  side: BorderSide(color: tokens.primary),
                  minimumSize: const Size(0, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(l10n.cancelButton),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton(
                key: const Key('bookmark-editor-save'),
                onPressed: () => widget.onSave(
                  _titleController.text.trim(),
                  _noteController.text.trim(),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: tokens.primary,
                  foregroundColor: tokens.onPrimary,
                  minimumSize: const Size(0, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(l10n.saveButton),
              ),
            ),
          ],
        ),
        if (widget.onDelete != null)
          SizedBox(
            width: double.infinity,
            child: TextButton(
              key: const Key('bookmark-editor-delete'),
              onPressed: () {
                if (_deleteArmed) {
                  widget.onDelete!();
                } else {
                  setState(() => _deleteArmed = true);
                }
              },
              style: TextButton.styleFrom(
                foregroundColor: _deleteArmed
                    ? tokens.onPrimary
                    : tokens.primary,
                backgroundColor: _deleteArmed
                    ? tokens.primary
                    : Colors.transparent,
                minimumSize: const Size(0, 44),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                _deleteArmed
                    ? l10n.deleteBookmarkArmed
                    : l10n.deleteBookmarkButton,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
      ],
    );
  }

  InputDecoration _fieldDecoration(ReaderThemeTokens tokens, String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: tokens.textSecondary, fontSize: 14),
      filled: true,
      fillColor: tokens.surface,
      counterText: '',
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: tokens.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: tokens.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: tokens.primary),
      ),
    );
  }
}

class ReaderBookmarksSheet extends StatelessWidget {
  const ReaderBookmarksSheet({
    required this.title,
    required this.bookmarks,
    required this.tokens,
    required this.emptyText,
    required this.onJump,
    required this.onEdit,
    super.key,
  });

  final String title;
  final List<Bookmark> bookmarks;
  final ReaderThemeTokens tokens;
  final String emptyText;
  final ValueChanged<Bookmark> onJump;
  final ValueChanged<Bookmark> onEdit;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ReaderSheetTitle(title, tokens: tokens),
        const SizedBox(height: 18),
        if (bookmarks.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
            decoration: BoxDecoration(
              border: Border.all(color: tokens.border),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              emptyText,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: tokens.textSecondary),
            ),
          )
        else
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 390),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: bookmarks.length,
              separatorBuilder: (_, _) => const SizedBox(height: 9),
              itemBuilder: (context, index) {
                final bookmark = bookmarks[index];
                final color = parseMoodColor(bookmark.color) ?? tokens.primary;
                final bookmarkTitle = bookmark.title?.trim().isNotEmpty == true
                    ? bookmark.title!
                    : (bookmark.quoteText ?? '').trim().isNotEmpty
                    ? bookmark.quoteText!
                    : '—';
                return Semantics(
                  button: true,
                  label: bookmarkTitle,
                  child: Material(
                    color: tokens.surface,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      key: Key('reader-bookmark-row-${bookmark.id}'),
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => onJump(bookmark),
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 58),
                        padding: const EdgeInsets.fromLTRB(16, 10, 6, 10),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: tokens.border),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 5,
                              height: 38,
                              margin: const EdgeInsets.only(right: 11, top: 2),
                              decoration: BoxDecoration(
                                color: color,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    bookmark.title?.trim().isNotEmpty == true
                                        ? bookmark.title!
                                        : (bookmark.quoteText ?? '')
                                              .trim()
                                              .isNotEmpty
                                        ? bookmark.quoteText!
                                        : '—',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelLarge
                                        ?.copyWith(
                                          color: tokens.primary,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                  ),
                                  if (bookmark.quoteText?.trim().isNotEmpty ==
                                      true)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 3),
                                      child: Text(
                                        bookmark.quoteText!,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontFamily: 'Literata',
                                          fontSize: 13,
                                          height: 1.4,
                                          color: tokens.textPrimary,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            SizedBox(
                              width: 44,
                              height: 44,
                              child: IconButton(
                                key: Key('reader-bookmark-edit-${bookmark.id}'),
                                icon: const Icon(LucideIcons.pencil, size: 17),
                                color: tokens.textSecondary,
                                tooltip: AppLocalizations.of(context)
                                    .editBookmark,
                                onPressed: () => onEdit(bookmark),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}
