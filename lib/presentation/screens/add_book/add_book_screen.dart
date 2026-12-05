import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/application/import/book_import_providers.dart';
import 'package:mood/domain/entities/book_import.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/components/mood_buttons.dart';
import 'package:mood/presentation/components/mood_empty_state.dart';
import 'package:mood/presentation/components/mood_progress_bar.dart';
import 'package:mood/presentation/components/mood_toast.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';

class AddBookScreen extends ConsumerStatefulWidget {
  const AddBookScreen({this.incomingUri, super.key});

  final String? incomingUri;

  @override
  ConsumerState<AddBookScreen> createState() => _AddBookScreenState();
}

class _AddBookScreenState extends ConsumerState<AddBookScreen> {
  var _externalImportStarted = false;

  @override
  void initState() {
    super.initState();
    final incoming = widget.incomingUri;
    if (incoming != null && incoming.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _startExternalImport(incoming);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.moodTokens;
    final import = ref.watch(bookImportControllerProvider);

    ref.listen(bookImportControllerProvider, (previous, next) {
      if (previous?.status == next.status) {
        return;
      }
      if (next.status == BookImportUiStatus.success) {
        MoodToast.show(context, l10n.bookAddedToast);
      } else if (next.status == BookImportUiStatus.duplicate) {
        MoodToast.show(context, l10n.bookDuplicateToast);
      }
    });

    return Scaffold(
      backgroundColor: tokens.canvas,
      body: SafeArea(
        child: Column(
          children: [
            _AddBookHeader(
              title: l10n.addBook,
              onBack: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: Column(
                  children: [
                    if (import.status == BookImportUiStatus.idle ||
                        import.status == BookImportUiStatus.picking)
                      _DropZone(
                        picking: import.status == BookImportUiStatus.picking,
                        onPick: () => ref
                            .read(bookImportControllerProvider.notifier)
                            .pickAndImport(),
                      )
                    else ...[
                      _ImportStatusCard(state: import),
                      // A finished import must not monopolize this screen. Keep
                      // the result visible, but restore the dashed picker right
                      // away so several books can be imported in one visit.
                      if (import.status == BookImportUiStatus.success ||
                          import.status == BookImportUiStatus.duplicate) ...[
                        const SizedBox(height: 16),
                        _DropZone(
                          picking: false,
                          onPick: () => ref
                              .read(bookImportControllerProvider.notifier)
                              .pickAndImport(),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _startExternalImport(String value) {
    if (_externalImportStarted) {
      return;
    }
    _externalImportStarted = true;
    final uri = Uri.tryParse(value);
    if (uri == null) {
      MoodToast.show(context, AppLocalizations.of(context).importIoError);
      return;
    }
    ref.read(bookImportControllerProvider.notifier).importUri(uri);
  }
}

class _AddBookHeader extends StatelessWidget {
  const _AddBookHeader({required this.title, required this.onBack});

  final String title;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final tokens = context.moodTokens;
    return Padding(
      // `.c-hd`: small transparent icon button followed by a Literata title.
      padding: const EdgeInsets.fromLTRB(
        8,
        MoodLayoutTokens.compactHeaderTopPadding,
        8,
        12,
      ),
      child: Row(
        children: [
          SizedBox(
            width: 44,
            height: 44,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onBack,
                borderRadius: BorderRadius.circular(12),
                child: Icon(
                  LucideIcons.chevronLeft,
                  size: 24,
                  color: tokens.textPrimary,
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Literata',
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                  color: tokens.textPrimary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DropZone extends StatelessWidget {
  const _DropZone({required this.picking, required this.onPick});

  final bool picking;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.moodTokens;
    return MoodDashedBorder(
      color: tokens.bookAction,
      radius: 20,
      width: 1.5,
      child: Padding(
        // Keep the opaque surface just inside the painted dash ring; the
        // shared dashed painter draws behind its child.
        padding: const EdgeInsets.all(1.5),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
          decoration: BoxDecoration(
            color: tokens.surface,
            borderRadius: BorderRadius.circular(18.5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(LucideIcons.upload, size: 32, color: tokens.bookAction),
              const SizedBox(height: 10),
              Text(
                l10n.addBookDropTitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Literata',
                  fontSize: 19,
                  fontWeight: FontWeight.w600,
                  color: tokens.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                l10n.addBookFormats,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  color: tokens.textSecondary,
                ),
              ),
              const SizedBox(height: 18),
              MoodButton(
                label: picking ? l10n.openingFilePicker : l10n.chooseFile,
                kind: MoodButtonKind.cardPrimary,
                expand: true,
                onPressed: picking ? null : onPick,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ImportStatusCard extends ConsumerWidget {
  const _ImportStatusCard({required this.state});

  final BookImportState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.moodTokens;
    final isError = state.status == BookImportUiStatus.error;
    final isDone =
        state.status == BookImportUiStatus.success ||
        state.status == BookImportUiStatus.duplicate;

    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 64),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: tokens.canvas,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: tokens.border),
                ),
                child: Icon(
                  isError
                      ? LucideIcons.circleAlert
                      : isDone
                      ? LucideIcons.circleCheck
                      : LucideIcons.loaderCircle,
                  size: 21,
                  color: tokens.bookAction,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      state.fileName ?? l10n.bookFileFallbackName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: tokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _statusText(context),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        color: tokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${(state.progress * 100).round()}%',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: tokens.bookAction,
                    ),
                  ),
                  if (isDone || isError)
                    IconButton(
                      key: const Key('import-clear-result'),
                      tooltip: l10n.importClearResult,
                      onPressed: () => ref
                          .read(bookImportControllerProvider.notifier)
                          .reset(),
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints.tightFor(
                        width: 34,
                        height: 34,
                      ),
                      padding: EdgeInsets.zero,
                      icon: Icon(
                        LucideIcons.x,
                        size: 18,
                        color: tokens.textSecondary,
                      ),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          MoodProgressBar(
            value: state.progress,
            variant: MoodProgressVariant.card,
          ),
          if (isError) ...[
            const SizedBox(height: 12),
            Text(
              _errorText(context, state.errorCode),
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 14,
                height: 1.4,
                color: tokens.bookAction,
              ),
            ),
          ],
          if (isDone || isError) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                if (state.book != null && !isError)
                  Expanded(
                    child: MoodButton(
                      label: state.status == BookImportUiStatus.duplicate
                          ? l10n.openExistingBook
                          : l10n.openBook,
                      kind: MoodButtonKind.cardPrimary,
                      onPressed: () => context.push('/books/${state.book!.id}'),
                    ),
                  ),
                if (isError)
                  Expanded(
                    child: MoodButton(
                      label: l10n.tryAgain,
                      kind: MoodButtonKind.cardGhost,
                      onPressed: () => ref
                          .read(bookImportControllerProvider.notifier)
                          .reset(),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  String _statusText(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return switch (state.status) {
      BookImportUiStatus.importing => l10n.importingBook,
      BookImportUiStatus.success => l10n.bookAddedToast,
      BookImportUiStatus.duplicate => l10n.bookDuplicateToast,
      BookImportUiStatus.error => l10n.importFailedTitle,
      _ => l10n.addBookFormats,
    };
  }

  String _errorText(BuildContext context, BookImportErrorCode? code) {
    final l10n = AppLocalizations.of(context);
    return switch (code) {
      BookImportErrorCode.unsupportedFormat => l10n.importUnsupportedError,
      BookImportErrorCode.corruptedFile => l10n.importCorruptedError,
      BookImportErrorCode.drmProtected => l10n.importDrmError,
      BookImportErrorCode.cancelled => l10n.importCancelled,
      _ => l10n.importIoError,
    };
  }
}
