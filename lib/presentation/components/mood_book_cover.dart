import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:mood/domain/entities/book.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';

/// Book cover matching the prototype's `.cov`:
/// 2:3 aspect, 8px radius, 1px border, soft shadow, bottom-aligned white
/// title/author over a saturated fallback color, or a full-bleed cover image.
class MoodBookCover extends StatelessWidget {
  const MoodBookCover({required this.book, super.key});

  final Book book;

  @override
  Widget build(BuildContext context) {
    final tokens = context.moodTokens;
    final radius = BorderRadius.circular(MoodLayoutTokens.coverRadius);
    return Semantics(
      image: true,
      label: '${book.title}, ${book.author}',
      child: AspectRatio(
        aspectRatio: 2 / 3,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: tokens.border),
            boxShadow: [
              BoxShadow(
                color: tokens.textPrimary.withValues(alpha: 0.10),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: _CoverContent(book: book),
          ),
        ),
      ),
    );
  }
}

class _CoverContent extends StatelessWidget {
  const _CoverContent({required this.book});

  final Book book;

  @override
  Widget build(BuildContext context) {
    final path = _coverPath(book.coverPath);
    if (path != null) {
      // Real cover image: full-bleed, object-fit cover. Per the prototype
      // (`.cov-img` z-index 2) it sits above the spine/glare overlays, so no
      // gradients are drawn on top of it.
      return Image.file(
        File(path),
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        // Covers are currently never wider than 104 logical pixels. Decode a
        // shared 128dp thumbnail instead of the original EPUB/photo bitmap;
        // otherwise a handful of large covers can evict each other from the
        // image cache and cause repeated full-resolution decodes while grids
        // are scrolling.
        cacheWidth: 128,
        useLogicalCacheSize: true,
        gaplessPlayback: true,
        errorBuilder: (context, error, stackTrace) =>
            _CoverFallback(book: book),
      );
    }
    return _CoverFallback(book: book);
  }

  static String? _coverPath(String? path) {
    if (path == null || path.startsWith('demo://')) {
      return null;
    }
    return path;
  }
}

class _CoverFallback extends StatelessWidget {
  const _CoverFallback({required this.book});

  final Book book;

  @override
  Widget build(BuildContext context) {
    final tokens = context.moodTokens;
    final palette = tokens.coverPalette;
    final fallbackColor = palette.isEmpty
        ? tokens.active
        : palette[book.contentHash.codeUnits.fold<int>(
                0,
                (sum, unit) => sum + unit,
              ) %
              palette.length];

    return Container(
      color: fallbackColor,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // `.cov::before` — spine shadow + glare, only on fallback covers.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  Color(0x38000000), // rgba(0,0,0,.22)
                  Color(0x0D000000), // rgba(0,0,0,.05)
                  Color(0x14FFFFFF), // rgba(255,255,255,.08)
                  Color(0x00FFFFFF),
                ],
                stops: [0.0, 0.06, 0.08, 0.12],
              ),
            ),
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                // CSS 105deg: mostly to the right, slightly downwards.
                begin: Alignment(-0.97, -0.26),
                end: Alignment(0.97, 0.26),
                colors: [Color(0x1FFFFFFF), Color(0x00FFFFFF)],
                stops: [0.0, 0.4],
              ),
            ),
          ),
          // Bottom-left aligned title/author. Positioned inside the stack
          // (rather than a full-height column) so long text is clipped by
          // the cover's ClipRRect instead of overflowing, matching the
          // prototype's `overflow: hidden` on `.cov`.
          Positioned(
            left: 9,
            right: 9,
            bottom: 9,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  book.title,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Lora',
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    height: 1.25,
                    color: Colors.white,
                    shadows: [
                      Shadow(
                        offset: Offset(0, 1),
                        blurRadius: 3,
                        color: Color(0x4D000000),
                      ),
                    ],
                  ),
                ),
                if (book.author.trim().isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Opacity(
                    opacity: 0.85,
                    child: Text(
                      book.author,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 9,
                        fontWeight: FontWeight.w400,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
