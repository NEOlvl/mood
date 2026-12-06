import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/domain/entities/bookmark.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/components/bookmark_card.dart';
import 'package:mood/presentation/components/mood_empty_state.dart';
import 'package:mood/presentation/screens/reader/reader_sheets.dart';
import 'package:mood/presentation/theme/bookmark_color_palette.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';
import 'package:mood/presentation/theme/reader_theme_tokens.dart';

class BookmarkEditorSheet extends StatefulWidget {
  const BookmarkEditorSheet({
    required this.tokens,
    required this.quoteText,
    required this.metaText,
    required this.initialTitle,
    required this.initialNote,
    required this.isEditing,
    required this.onCancel,
    this.onSave,
    this.onSaveWithColor,
    this.initialColorOrNull,
    this.onDelete,
    super.key,
  }) : assert(
         onSave != null || onSaveWithColor != null,
         'A bookmark save callback is required',
       );

  final ReaderThemeTokens tokens;
  final String? quoteText;
  final String metaText;
  final String initialTitle;
  final String initialNote;
  final bool isEditing;

  /// Legacy two-argument save path kept for reader implementations that do
  /// not persist highlight colors yet.
  final void Function(String title, String note)? onSave;

  /// Full save path. The nullable color follows bookmark storage semantics:
  /// null is the classic highlight color.
  final void Function(String title, String note, String? colorOrNull)?
  onSaveWithColor;
  final String? initialColorOrNull;
  final VoidCallback onCancel;
  final VoidCallback? onDelete;

  @override
  State<BookmarkEditorSheet> createState() => _BookmarkEditorSheetState();
}

class _BookmarkEditorSheetState extends State<BookmarkEditorSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _noteController;
  late String? _selectedColorOrNull;
  bool _deleteArmed = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.initialTitle);
    _noteController = TextEditingController(text: widget.initialNote);
    _selectedColorOrNull = MoodBookmarkPalette.canonicalStoredColor(
      widget.initialColorOrNull,
    );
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
        if (_showsColorPicker) ...[
          const SizedBox(height: 14),
          Text(
            l10n.bookmarkColorFieldLabel,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: tokens.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final option in MoodBookmarkPalette.options)
                  _BookmarkColorSwatch(
                    key: Key('bookmark-color-${option.id}'),
                    option: option,
                    label: _colorLabel(l10n, option),
                    selected: _isSelected(option),
                    darkTheme: _usesDarkSwatches,
                    tokens: tokens,
                    onTap: () {
                      setState(() {
                        _selectedColorOrNull =
                            MoodBookmarkPalette.canonicalStoredColor(
                              option.hex,
                            );
                      });
                    },
                  ),
              ],
            ),
          ),
        ],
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
                onPressed: () {
                  final title = _titleController.text.trim();
                  final note = _noteController.text.trim();
                  final saveWithColor = widget.onSaveWithColor;
                  if (saveWithColor != null) {
                    saveWithColor(title, note, _selectedColorOrNull);
                  } else {
                    widget.onSave!(title, note);
                  }
                },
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

  bool get _showsColorPicker => widget.onSaveWithColor != null;

  bool get _usesDarkSwatches =>
      widget.tokens.background.computeLuminance() < 0.35;

  bool _isSelected(BookmarkColorOption option) {
    final selected = _selectedColorOrNull;
    if (selected == null) {
      return option.id == MoodBookmarkPalette.classic.id;
    }
    return option.hex == selected;
  }

  String _colorLabel(AppLocalizations l10n, BookmarkColorOption option) {
    return switch (option.id) {
      'copper' => l10n.bookmarkColorCopper,
      'pink' => l10n.bookmarkColorPink,
      'tan' => l10n.bookmarkColorTan,
      'blush' => l10n.bookmarkColorBlush,
      'vanilla' => l10n.bookmarkColorVanilla,
      'green' => l10n.bookmarkColorGreen,
      'mint' => l10n.bookmarkColorMint,
      _ => l10n.bookmarkColorBlack,
    };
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

class _BookmarkColorSwatch extends StatelessWidget {
  const _BookmarkColorSwatch({
    required this.option,
    required this.label,
    required this.selected,
    required this.darkTheme,
    required this.tokens,
    required this.onTap,
    super.key,
  });

  final BookmarkColorOption option;
  final String label;
  final bool selected;
  final bool darkTheme;
  final ReaderThemeTokens tokens;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = option.displayColor(darkTheme: darkTheme);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: MoodLayoutTokens.minTapTarget,
          height: MoodLayoutTokens.minTapTarget,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? tokens.primary : Colors.transparent,
              width: 2,
            ),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(
                color: tokens.textPrimary.withValues(alpha: 0.14),
              ),
            ),
          ),
        ),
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
          MoodDashedBorder(
            color: tokens.border,
            radius: 14,
            width: 1,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
              child: Text(
                emptyText,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: tokens.textSecondary),
              ),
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
                return BookmarkCard(
                  key: Key('reader-bookmark-row-${bookmark.id}'),
                  bookmark: bookmark,
                  compactMeta: true,
                  showRibbon: false,
                  onTap: () => onJump(bookmark),
                  onEdit: () => onEdit(bookmark),
                  editKeyPrefix: 'reader-bookmark-edit',
                );
              },
            ),
          ),
      ],
    );
  }
}
