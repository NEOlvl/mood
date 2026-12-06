import 'package:material_ui/material_ui.dart';
import 'package:mood/application/reader/pdf_engine.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/screens/reader/reader_sheets.dart';
import 'package:mood/presentation/theme/reader_theme_tokens.dart';

class PdfOutlineSheet extends StatelessWidget {
  const PdfOutlineSheet({
    required this.outline,
    required this.currentChapterIndex,
    required this.tokens,
    required this.onItemTap,
    super.key,
  });

  final List<PdfOutlineItem> outline;
  final int currentChapterIndex;
  final ReaderThemeTokens tokens;
  final ValueChanged<PdfOutlineItem> onItemTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ReaderSheetTitle(
          AppLocalizations.of(context).readerTocLabel,
          tokens: tokens,
        ),
        const SizedBox(height: 10),
        Flexible(
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: outline.length,
            itemBuilder: (context, index) {
              final item = outline[index];
              final current = index == currentChapterIndex;
              return InkWell(
                key: Key('pdf-outline-$index'),
                borderRadius: BorderRadius.circular(10),
                onTap: () => onItemTap(item),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 44),
                  padding: EdgeInsets.only(
                    left: 12.0 + item.depth * 16,
                    right: 12,
                    top: 10,
                    bottom: 10,
                  ),
                  decoration: BoxDecoration(
                    color: current
                        ? tokens.accent.withValues(alpha: 0.1)
                        : null,
                    borderRadius: BorderRadius.circular(10),
                    border: current
                        ? Border.all(color: tokens.accent, width: 1.5)
                        : null,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            color: tokens.textPrimary,
                            fontWeight: current
                                ? FontWeight.w700
                                : FontWeight.w400,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        AppLocalizations.of(context).pageShort(item.page),
                        style: TextStyle(
                          fontSize: 11,
                          color: tokens.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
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

class PdfOutlineEmptyState extends StatelessWidget {
  const PdfOutlineEmptyState({required this.tokens, super.key});

  final ReaderThemeTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ReaderSheetTitle(
          AppLocalizations.of(context).readerTocLabel,
          tokens: tokens,
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          decoration: BoxDecoration(
            border: Border.all(color: tokens.border),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            AppLocalizations.of(context).pdfNoOutlineState,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              height: 1.45,
              color: tokens.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}
