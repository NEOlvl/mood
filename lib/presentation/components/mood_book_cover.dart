import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:mood/domain/entities/book.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';

class MoodBookCover extends StatelessWidget {
  const MoodBookCover({
    required this.book,
    super.key,
    this.borderRadius = MoodLayoutTokens.coverRadius,
    this.compact = false,
  });

  final Book book;
  final double borderRadius;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final tokens = context.moodTokens;
    return Semantics(
      image: true,
      label: '${book.title}, ${book.author}',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: AspectRatio(
          aspectRatio: 2 / 3,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: _coverGradient(tokens),
              border: Border.all(color: tokens.border),
            ),
            child: _coverPath(book.coverPath) != null
                ? Image.file(
                    File(_coverPath(book.coverPath)!),
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        _CoverFallback(book: book, compact: compact),
                  )
                : _CoverFallback(book: book, compact: compact),
          ),
        ),
      ),
    );
  }

  String? _coverPath(String? path) {
    if (path == null || path.startsWith('demo://')) {
      return null;
    }
    return path;
  }

  LinearGradient _coverGradient(MoodThemeTokens tokens) {
    final variant =
        book.contentHash.codeUnits.fold<int>(0, (sum, unit) => sum + unit) % 4;
    final base = switch (variant) {
      0 => tokens.accent,
      1 => tokens.highlight,
      2 => Color.alphaBlend(
        tokens.active.withValues(alpha: 0.22),
        tokens.accent,
      ),
      _ => Color.alphaBlend(
        tokens.highlight.withValues(alpha: 0.58),
        tokens.accent,
      ),
    };
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color.alphaBlend(base.withValues(alpha: 0.34), tokens.surface),
        Color.alphaBlend(base.withValues(alpha: 0.76), tokens.surface),
      ],
    );
  }
}

class _CoverFallback extends StatelessWidget {
  const _CoverFallback({required this.book, required this.compact});

  final Book book;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final tokens = context.moodTokens;
    return Stack(
      children: [
        Positioned(
          left: 0,
          top: 0,
          bottom: 0,
          child: Container(
            width: 6,
            color: tokens.active.withValues(alpha: 0.24),
          ),
        ),
        Positioned(
          right: compact ? 7 : 10,
          top: compact ? 7 : 10,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            decoration: BoxDecoration(
              color: tokens.surface.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              book.format.name.toUpperCase(),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: tokens.active,
                fontSize: compact ? 8 : 9,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.4,
              ),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            compact ? 12 : 18,
            compact ? 12 : 18,
            compact ? 8 : 12,
            compact ? 10 : 14,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Spacer(flex: 2),
              Text(
                book.title,
                maxLines: compact ? 3 : 4,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontSize: compact ? 12 : 15,
                  height: 1.18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: compact ? 4 : 7),
              Text(
                book.author,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: tokens.textSecondary,
                  fontSize: compact ? 9 : 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Container(
                width: compact ? 24 : 34,
                height: 3,
                decoration: BoxDecoration(
                  color: tokens.active.withValues(alpha: 0.32),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
