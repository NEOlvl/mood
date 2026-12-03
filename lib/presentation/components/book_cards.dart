import 'package:material_ui/material_ui.dart';
import 'package:mood/domain/entities/book.dart';
import 'package:mood/presentation/components/mood_book_cover.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';

const bookGridCrossAxisCount = 3;
const bookGridMainAxisSpacing = 18.0;

/// Computes the shared book-grid cell ratio from the real narrow-screen cell
/// width rather than using one global constant. The calculation reserves room
/// for the 2:3 cover plus the two-line title/author block at the active text
/// scale, so the cover itself can always keep the same width and aspect in the
/// library, favorites and bookmarks grids.
double bookGridChildAspectRatio(BuildContext context) {
  final screenWidth = MediaQuery.sizeOf(context).width;
  final cellWidth =
      (screenWidth -
          MoodLayoutTokens.screenPadding * 2 -
          MoodLayoutTokens.gridSpacing * (bookGridCrossAxisCount - 1)) /
      bookGridCrossAxisCount;
  if (!cellWidth.isFinite || cellWidth <= 0) {
    return 0.46;
  }

  final textScaler = MediaQuery.textScalerOf(context);
  // Cover (2:3) + 6dp gap + up to two lines of the 12/1.25 Lora title +
  // 2dp gap + one 11dp author line + a small rounding allowance.
  final titleHeight = textScaler.scale(12 * 1.25 * 2);
  final authorHeight = textScaler.scale(11 * 1.3);
  final cellHeight = cellWidth * 1.5 + 6 + titleHeight + 2 + authorHeight + 4;
  if (!cellHeight.isFinite || cellHeight <= 0) {
    return 0.46;
  }
  return (cellWidth / cellHeight).clamp(0.35, 0.58).toDouble();
}

class BookGridTile extends StatelessWidget {
  const BookGridTile({required this.book, required this.onTap, super.key});

  final Book book;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.moodTokens;
    return Semantics(
      button: true,
      label: '${book.title}, ${book.author}',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(MoodLayoutTokens.coverRadius),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Grid cells have a fixed aspect ratio. Let the cover use the
            // space left after the two text blocks instead of forcing its
            // width-derived height; on narrow phones or with large system
            // text this prevents Flutter's black/yellow overflow ribbon.
            Expanded(
              child: Center(widthFactor: 1, child: MoodBookCover(book: book)),
            ),
            const SizedBox(height: 6),
            Text(
              book.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'Lora',
                fontSize: 12,
                fontWeight: FontWeight.w500,
                height: 1.25,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              book.author.trim().isEmpty ? ' ' : book.author,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: tokens.textSecondary, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}

class RecentBookCard extends StatelessWidget {
  const RecentBookCard({
    required this.book,
    required this.onTap,
    super.key,
    this.width = 104,
  });

  final Book book;
  final VoidCallback onTap;
  final double width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Semantics(
        button: true,
        label: '${book.title}, ${book.author}',
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(MoodLayoutTokens.coverRadius),
          child: MoodBookCover(book: book),
        ),
      ),
    );
  }
}
