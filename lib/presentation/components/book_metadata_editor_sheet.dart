import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/domain/entities/book.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/components/cover_cropper_page.dart';
import 'package:mood/presentation/components/mood_book_cover.dart';
import 'package:mood/presentation/components/mood_toast.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';
import 'package:path/path.dart' as p;

typedef BookMetadataSaveCallback = Future<void> Function({
  required String title,
  required String author,
  String? coverImagePath,
  bool removeCover,
});

/// Bottom-sheet editor for user-owned book metadata. The sheet only stages
/// cover changes; copying/removal happens atomically in the repository when
/// the user presses Save.
Future<bool?> showBookMetadataEditorSheet(
  BuildContext context, {
  required Book book,
  required BookMetadataSaveCallback onSave,
}) {
  final tokens = context.moodTokens;
  return showModalBottomSheet<bool>(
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
            child: BookMetadataEditorSheet(book: book, onSave: onSave),
          ),
        ),
      );
    },
  );
}

class BookMetadataEditorSheet extends StatefulWidget {
  const BookMetadataEditorSheet({
    required this.book,
    required this.onSave,
    super.key,
  });

  final Book book;
  final BookMetadataSaveCallback onSave;

  @override
  State<BookMetadataEditorSheet> createState() =>
      _BookMetadataEditorSheetState();
}

class _BookMetadataEditorSheetState extends State<BookMetadataEditorSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _authorController;
  String? _pickedCoverPath;
  var _removeCover = false;
  var _titleInvalid = false;
  var _saving = false;
  var _pickingCover = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.book.title);
    _authorController = TextEditingController(text: widget.book.author);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _authorController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.moodTokens;
    final hasStagedOrStoredCustomCover =
        !_removeCover &&
        (_pickedCoverPath != null || widget.book.hasCustomCover);

    return Column(
      key: const Key('book-metadata-editor'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.editBookTitle,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontFamily: 'Lora',
                  fontSize: 21,
                  color: tokens.textPrimary,
                ),
              ),
            ),
            SizedBox(
              width: MoodLayoutTokens.minTapTarget,
              height: MoodLayoutTokens.minTapTarget,
              child: IconButton(
                key: const Key('book-editor-close'),
                onPressed: _saving
                    ? null
                    : () => Navigator.of(context).pop(false),
                tooltip: l10n.cancelButton,
                padding: EdgeInsets.zero,
                icon: Icon(LucideIcons.x, size: 20, color: tokens.textPrimary),
                style: IconButton.styleFrom(
                  backgroundColor: tokens.textPrimary.withValues(alpha: 0.06),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        _FieldLabel(l10n.bookTitleFieldLabel),
        const SizedBox(height: 6),
        TextField(
          key: const Key('book-editor-title'),
          controller: _titleController,
          enabled: !_saving,
          textCapitalization: TextCapitalization.sentences,
          style: TextStyle(fontSize: 14, color: tokens.textPrimary),
          cursorColor: tokens.active,
          onChanged: (_) {
            if (_titleInvalid) {
              setState(() => _titleInvalid = false);
            }
          },
          decoration: _fieldDecoration(
            tokens,
            l10n.bookTitleFieldHint,
            errorText: _titleInvalid ? l10n.bookTitleRequiredError : null,
          ),
        ),
        const SizedBox(height: 6),
        _FieldLabel(l10n.bookAuthorFieldLabel),
        const SizedBox(height: 6),
        TextField(
          key: const Key('book-editor-author'),
          controller: _authorController,
          enabled: !_saving,
          textCapitalization: TextCapitalization.words,
          style: TextStyle(fontSize: 14, color: tokens.textPrimary),
          cursorColor: tokens.active,
          decoration: _fieldDecoration(tokens, l10n.bookAuthorFieldHint),
        ),
        const SizedBox(height: 8),
        _FieldLabel(l10n.bookCoverSectionTitle),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 82,
              child: MoodBookCover(
                key: const Key('book-editor-cover-preview'),
                book: _bookForCoverPreview(),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  OutlinedButton.icon(
                    key: const Key('book-cover-pick'),
                    onPressed: _saving || _pickingCover ? null : _pickCover,
                    icon: Icon(
                      _pickingCover
                          ? LucideIcons.loaderCircle
                          : LucideIcons.imagePlus,
                      size: 17,
                    ),
                    label: Text(l10n.chooseCoverButton),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: tokens.active,
                      side: BorderSide(color: tokens.border),
                      minimumSize: const Size(0, 44),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  if (hasStagedOrStoredCustomCover) ...[
                    const SizedBox(height: 8),
                    TextButton.icon(
                      key: const Key('book-cover-remove'),
                      onPressed: _saving
                          ? null
                          : () {
                              setState(() {
                                _pickedCoverPath = null;
                                _removeCover = true;
                              });
                            },
                      icon: const Icon(LucideIcons.imageOff, size: 17),
                      label: Text(l10n.removeCoverButton),
                      style: TextButton.styleFrom(
                        foregroundColor: tokens.textSecondary,
                        minimumSize: const Size(0, 40),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                key: const Key('book-editor-cancel'),
                onPressed: _saving
                    ? null
                    : () => Navigator.of(context).pop(false),
                style: OutlinedButton.styleFrom(
                  foregroundColor: tokens.textPrimary,
                  side: BorderSide(color: tokens.border),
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
                key: const Key('book-editor-save'),
                onPressed: _saving ? null : _save,
                style: FilledButton.styleFrom(
                  backgroundColor: tokens.bookAction,
                  foregroundColor: tokens.onAction,
                  minimumSize: const Size(0, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: _saving
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: tokens.onAction,
                        ),
                      )
                    : Text(l10n.saveButton),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _pickCover() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _pickingCover = true);
    try {
      final result = await FilePicker.pickFile(type: FileType.image);
      final path = result?.path;
      if (!mounted || path == null || path.isEmpty) {
        return;
      }
      var extension = p.extension(path).replaceFirst('.', '').toLowerCase();
      if (extension.isEmpty) {
        extension = p
            .extension(result?.name ?? '')
            .replaceFirst('.', '')
            .toLowerCase();
      }
      // Some document providers hand us a cache file without its original
      // suffix. The repository validates PNG/JPEG magic bytes in that case;
      // explicit non-image suffixes are rejected here before save.
      if (extension.isNotEmpty &&
          !const {'png', 'jpg', 'jpeg'}.contains(extension)) {
        MoodToast.show(context, l10n.invalidCoverTypeToast);
        return;
      }
      final coverExists = await File(path).exists();
      if (!mounted) {
        return;
      }
      if (!coverExists) {
        MoodToast.show(context, l10n.bookEditSaveErrorToast);
        return;
      }
      final croppedPath = await showCoverCropperPage(
        context,
        sourcePath: path,
      );
      if (!mounted || croppedPath == null) {
        return;
      }
      setState(() {
        _pickedCoverPath = croppedPath;
        _removeCover = false;
      });
    } catch (_) {
      if (mounted) {
        MoodToast.show(context, l10n.bookEditSaveErrorToast);
      }
    } finally {
      if (mounted) {
        setState(() => _pickingCover = false);
      }
    }
  }

  Future<void> _save() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _titleInvalid = true);
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.onSave(
        title: title,
        author: _authorController.text.trim(),
        coverImagePath: _pickedCoverPath,
        removeCover: _removeCover,
      );
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (_) {
      if (mounted) {
        MoodToast.show(
          context,
          AppLocalizations.of(context).bookEditSaveErrorToast,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Book _bookForCoverPreview() {
    final coverPath = _removeCover
        ? null
        : (_pickedCoverPath ?? widget.book.coverPath);
    final book = widget.book;
    return Book(
      id: book.id,
      contentHash: book.contentHash,
      title: book.title,
      author: book.author,
      format: book.format,
      filePath: book.filePath,
      coverPath: coverPath,
      addedAt: book.addedAt,
      lastOpenedAt: book.lastOpenedAt,
      deletedAt: book.deletedAt,
      isFavorite: book.isFavorite,
      rating: book.rating,
      totalLocations: book.totalLocations,
      updatedAt: book.updatedAt,
    );
  }

  InputDecoration _fieldDecoration(
    MoodThemeTokens tokens,
    String hint, {
    String? errorText,
  }) {
    return InputDecoration(
      hintText: hint,
      errorText: errorText,
      counterText: '',
      filled: true,
      fillColor: tokens.canvas,
      hintStyle: TextStyle(color: tokens.textSecondary, fontSize: 14),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: tokens.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: tokens.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: tokens.active),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: tokens.bookAction),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: tokens.bookAction),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = context.moodTokens;
    return Text(
      label,
      style: Theme.of(context).textTheme.labelSmall
          ?.copyWith(color: tokens.textSecondary, fontWeight: FontWeight.w600),
    );
  }
}
