import 'package:material_ui/material_ui.dart';
import 'package:mood/application/library/library_providers.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/components/mood_book_cover.dart';
import 'package:mood/presentation/components/mood_buttons.dart';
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
    final page = locationPageNumber(item.progress.location);
    final percentLabel = formatPercent(item.progress.percent);

    return Semantics(
      button: true,
      label:
          '${item.book.title}, ${item.book.author}, '
          '${l10n.readingProgressLabel(percentLabel)}',
      child: Material(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          onTap: onOpenBook,
          borderRadius: BorderRadius.circular(22),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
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
            child: Row(
              children: [
                SizedBox(
                  width: 72,
                  child: MoodBookCover(book: item.book, compact: true),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.book.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontSize: 17),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.book.author,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 12),
                      Semantics(
                        label: l10n.readingProgressLabel(percentLabel),
                        child: MoodProgressBar(value: item.progress.percent),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        page == null
                            ? percentLabel
                            : l10n.pageOf(page, item.book.totalLocations),
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: tokens.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                MoodButton(label: l10n.readAction, onPressed: onRead),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class MoodProgressBar extends StatelessWidget {
  const MoodProgressBar({required this.value, super.key});

  final double value;

  @override
  Widget build(BuildContext context) {
    final tokens = context.moodTokens;
    final normalized = value.clamp(0.0, 1.0);
    return SizedBox(
      height: 6,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Stack(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: tokens.textPrimary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const SizedBox.expand(),
              ),
              FractionallySizedBox(
                widthFactor: normalized,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: tokens.highlight,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const SizedBox.expand(),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
