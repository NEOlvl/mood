import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/application/import/book_import_providers.dart';
import 'package:mood/domain/entities/book_import.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/components/continue_reading_card.dart';
import 'package:mood/presentation/components/mood_buttons.dart';
import 'package:mood/presentation/components/mood_empty_state.dart';
import 'package:mood/presentation/components/mood_page_header.dart';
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
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(MoodLayoutTokens.screenPadding),
          child: Column(
            children: [
              MoodPageHeader(
                title: l10n.addBook,
                onBack: () => Navigator.of(context).maybePop(),
              ),
              const SizedBox(height: 28),
              if (import.status == BookImportUiStatus.idle ||
                  import.status == BookImportUiStatus.picking)
                MoodEmptyState(
                  title: l10n.addBookDropTitle,
                  message: l10n.addBookFormats,
                  action: MoodButton(
                    label: import.status == BookImportUiStatus.picking
                        ? l10n.openingFilePicker
                        : l10n.chooseFile,
                    icon: LucideIcons.upload,
                    onPressed: import.status == BookImportUiStatus.picking
                        ? null
                        : () => ref
                              .read(bookImportControllerProvider.notifier)
                              .pickAndImport(),
                  ),
                )
              else
                _ImportStatusCard(state: import),
              const SizedBox(height: 18),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: tokens.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: tokens.border),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(LucideIcons.bookOpen, size: 22, color: tokens.active),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        l10n.addBookSupportMessage,
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(color: tokens.textSecondary),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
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
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: tokens.border),
        boxShadow: [
          BoxShadow(
            color: tokens.textPrimary.withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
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
                  color: isError
                      ? tokens.highlight.withValues(alpha: .28)
                      : tokens.bookPill,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(
                  isError
                      ? LucideIcons.circleAlert
                      : isDone
                      ? LucideIcons.circleCheck
                      : LucideIcons.loaderCircle,
                  size: 21,
                  color: isError ? tokens.textPrimary : tokens.active,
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
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontFamily: 'Inter',
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _statusText(context),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Text(
                '${(state.progress * 100).round()}%',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: tokens.active,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          MoodProgressBar(value: state.progress),
          if (isError) ...[
            const SizedBox(height: 12),
            Text(
              _errorText(context, state.errorCode),
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: tokens.active),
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
                      onPressed: () => context.push('/books/${state.book!.id}'),
                    ),
                  ),
                if (isError)
                  Expanded(
                    child: MoodButton(
                      label: l10n.tryAgain,
                      kind: MoodButtonKind.secondary,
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
