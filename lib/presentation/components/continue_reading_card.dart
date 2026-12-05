import 'package:material_ui/material_ui.dart';
import 'package:mood/application/library/library_providers.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/components/mood_book_cover.dart';
import 'package:mood/presentation/components/mood_buttons.dart';
import 'package:mood/presentation/components/mood_progress_bar.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';
import 'package:mood/presentation/utils/location_utils.dart';

class ContinueReadingCard extends StatelessWidget {
  const ContinueReadingCard({
    required this.item,
    required this.onOpenBook,
    required this.onRead,
    super.key,
  });

  final ContinueReading item;
  final VoidCallback onOpenBook;
  final VoidCallback onRead;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.moodTokens;
    final page = readingProgressPageNumber(
      location: item.progress.location,
      percent: item.progress.percent,
      totalLocations: item.book.totalLocations,
    );
    final percentLabel = formatPercent(item.progress.percent);
    final chapter = item.progress.chapterIndex >= 0
        ? item.progress.chapterIndex + 1
        : null;
    final progressText = page == null || item.book.totalLocations <= 0
        ? percentLabel
        : chapter == null
        ? l10n.pageOf(page, item.book.totalLocations)
        : l10n.pageOfChapter(page, item.book.totalLocations, chapter);

    return Material(
      color: tokens.surface,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(18)),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 96,
                child: InkWell(
                  onTap: onOpenBook,
                  borderRadius: BorderRadius.circular(
                    MoodLayoutTokens.coverRadius,
                  ),
                  child: MoodBookCover(book: item.book),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: onOpenBook,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.book.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(
                                      fontFamily: 'Lora',
                                      fontSize: 17,
                                      fontWeight: FontWeight.w600,
                                      height: 1.25,
                                    ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                item.book.author,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: tokens.textSecondary,
                                      fontSize: 13,
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          label: l10n.readingProgressLabel(percentLabel),
                          child: MoodProgressBar(value: item.progress.percent),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          progressText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: tokens.textSecondary,
                                fontSize: 13,
                              ),
                        ),
                        const SizedBox(height: 10),
                        MoodButton(
                          label: l10n.readAction,
                          expand: true,
                          onPressed: onRead,
                        ),
                      ],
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
}
