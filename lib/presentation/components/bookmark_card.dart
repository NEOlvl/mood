import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/domain/entities/bookmark.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';
import 'package:mood/presentation/utils/color_utils.dart';
import 'package:mood/presentation/utils/location_utils.dart';

class BookmarkCard extends StatelessWidget {
  const BookmarkCard({
    required this.bookmark,
    required this.onTap,
    super.key,
    this.bookTitle,
    this.onEdit,
    this.compactMeta = false,
    this.showRibbon = true,
  });

  final Bookmark bookmark;
  final String? bookTitle;
  final VoidCallback onTap;
  final VoidCallback? onEdit;
  final bool compactMeta;
  final bool showRibbon;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.moodTokens;
    final bookmarkColor = parseMoodColor(bookmark.color) ?? tokens.accent;
    final page = locationPageNumber(bookmark.location);
    final title = bookmark.title?.trim().isNotEmpty == true
        ? bookmark.title!
        : l10n.bookmarkFallbackTitle;

    return Semantics(
      button: true,
      label: [title, ?bookTitle].join(', '),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.fromLTRB(17, 11, 12, 10),
            decoration: BoxDecoration(
              color: tokens.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: tokens.textPrimary.withValues(alpha: 0.13),
              ),
              boxShadow: [
                BoxShadow(
                  color: tokens.textPrimary.withValues(alpha: 0.08),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Stack(
              children: [
                Positioned(
                  left: -17,
                  top: 0,
                  bottom: 0,
                  child: Container(width: 5, color: bookmarkColor),
                ),
                if (showRibbon)
                  Positioned(
                    right: 1,
                    top: -11,
                    child: _BookmarkRibbon(color: bookmarkColor),
                  ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (compactMeta && page != null)
                          Container(
                            margin: const EdgeInsets.only(top: 1, right: 8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: tokens.textPrimary.withValues(alpha: 0.09),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              l10n.pageShort(page),
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    color: tokens.active,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ),
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                              right: showRibbon ? 18 : 0,
                            ),
                            child: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.labelLarge
                                  ?.copyWith(
                                    color: tokens.active,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ),
                        ),
                        if (onEdit != null)
                          SizedBox(
                            width: MoodLayoutTokens.minTapTarget,
                            height: MoodLayoutTokens.minTapTarget,
                            child: IconButton(
                              key: Key('bookmark-edit-${bookmark.id}'),
                              onPressed: onEdit,
                              tooltip: l10n.editBookmark,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              icon: Icon(
                                LucideIcons.squarePen,
                                size: 16,
                                color: tokens.textSecondary,
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (bookmark.quoteText != null &&
                        bookmark.quoteText!.trim().isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(
                        '«${bookmark.quoteText!.trim()}»',
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontFamily: 'Lora',
                          fontSize: 14,
                          height: 1.45,
                        ),
                      ),
                    ],
                    if (bookmark.note != null &&
                        bookmark.note!.trim().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.highlight.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(8),
                          border: Border(
                            left: BorderSide(color: tokens.highlight, width: 3),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.noteLabel,
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    color: tokens.textSecondary,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              bookmark.note!.trim(),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: tokens.textPrimary,
                                    fontSize: 12,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (!compactMeta) ...[
                      const SizedBox(height: 9),
                      Container(
                        padding: const EdgeInsets.only(top: 7),
                        decoration: BoxDecoration(
                          border: Border(
                            top: BorderSide(
                              color: tokens.textPrimary.withValues(alpha: 0.08),
                            ),
                          ),
                        ),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            if (bookTitle != null) _MetaText(bookTitle!),
                            _MetaText(
                              l10n.chapterShort(bookmark.chapterIndex + 1),
                            ),
                            if (page != null) _MetaText(l10n.pageShort(page)),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MetaText extends StatelessWidget {
  const _MetaText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: context.moodTokens.textSecondary,
        fontSize: 11,
        fontWeight: FontWeight.w500,
      ),
    );
  }
}

class _BookmarkRibbon extends StatelessWidget {
  const _BookmarkRibbon({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return ClipPath(
      clipper: _RibbonClipper(),
      child: Container(
        width: 13,
        height: 25,
        color: color.withValues(alpha: 0.72),
      ),
    );
  }
}

class _RibbonClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    return Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(size.width / 2, size.height * 0.72)
      ..lineTo(0, size.height)
      ..close();
  }

  @override
  bool shouldReclip(_RibbonClipper oldClipper) => false;
}
