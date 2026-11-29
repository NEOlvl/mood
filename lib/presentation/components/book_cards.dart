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
            Expanded(child: MoodBookCover(book: book, compact: true)),
            const SizedBox(height: 8),
            Text(
              book.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelLarge
                  ?.copyWith(fontSize: 12, height: 1.2),
            ),
            const SizedBox(height: 2),
            Text(
              book.author,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: tokens.textSecondary, fontSize: 10.5),
            ),
          ],
        ),
      ),
    );
  }
}

class RecentBookCard extends StatelessWidget {
  const RecentBookCard({required this.book, required this.onTap, super.key});

  final Book book;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.moodTokens;
    return SizedBox(
      width: 98,
      child: Semantics(
        button: true,
        label: '${book.title}, ${book.author}',
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(MoodLayoutTokens.coverRadius),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MoodBookCover(book: book, compact: true, borderRadius: 12),
              const SizedBox(height: 7),
              Text(
                book.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelLarge
                    ?.copyWith(fontSize: 11.5),
              ),
              Text(
                book.author,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: tokens.textSecondary, fontSize: 10),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
