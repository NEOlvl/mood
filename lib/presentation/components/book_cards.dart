import 'package:material_ui/material_ui.dart';
import 'package:mood/domain/entities/book.dart';
import 'package:mood/presentation/components/mood_book_cover.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';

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
