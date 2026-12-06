import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/presentation/components/mood_empty_state.dart';
import 'package:mood/presentation/theme/reader_theme_tokens.dart';

/// Failure panel shared by the EPUB and PDF readers. The first message stays
/// user-facing; [details] preserves the underlying exception in small print so
/// a support screenshot identifies the actual failing layer/file.
class ReaderErrorState extends StatelessWidget {
  const ReaderErrorState({
    required this.title,
    required this.message,
    required this.tokens,
    this.details,
    super.key,
  });

  final String title;
  final String message;
  final String? details;
  final ReaderThemeTokens tokens;

  @override
  Widget build(BuildContext context) {
    final trimmedDetails = details?.trim() ?? '';
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        MoodEmptyState(title: title, message: message),
        if (trimmedDetails.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(
            trimmedDetails,
            maxLines: 5,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 10.5,
              height: 1.35,
              color: tokens.textSecondary.withValues(alpha: 0.78),
            ),
          ),
        ],
      ],
    );
  }
}

class ReaderTopChrome extends StatelessWidget {
  const ReaderTopChrome({
    required this.visible,
    required this.dimmed,
    required this.title,
    required this.bookmarked,
    required this.tokens,
    required this.animationDuration,
    required this.backTooltip,
    required this.bookmarkTooltip,
    required this.onBack,
    required this.onBookmark,
    super.key,
  });

  final bool visible;
  final bool dimmed;
  final String title;
  final bool bookmarked;
  final ReaderThemeTokens tokens;
  final Duration animationDuration;
  final String backTooltip;
  final String bookmarkTooltip;
  final VoidCallback onBack;
  final VoidCallback onBookmark;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: AnimatedOpacity(
        key: const Key('reader-top-opacity'),
        opacity: visible ? (dimmed ? 0.45 : 1) : 0,
        duration: animationDuration,
        child: IgnorePointer(
          ignoring: !visible,
          child: Container(
            key: const Key('reader-top-surface'),
            decoration: BoxDecoration(
              color: tokens.surface,
              border: Border(bottom: BorderSide(color: tokens.border)),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(LucideIcons.chevronLeft, size: 22),
                    tooltip: backTooltip,
                    color: tokens.textPrimary,
                    onPressed: onBack,
                  ),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: tokens.textSecondary,
                      ),
                    ),
                  ),
                  IconButton(
                    key: const Key('reader-quick-bookmark'),
                    icon: Icon(
                      bookmarked
                          ? LucideIcons.bookmarkCheck
                          : LucideIcons.bookmark,
                      size: 20,
                    ),
                    tooltip: bookmarkTooltip,
                    color: bookmarked ? tokens.accent : tokens.textPrimary,
                    onPressed: onBookmark,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ReaderBottomChrome extends StatelessWidget {
  const ReaderBottomChrome({
    required this.visible,
    required this.tokens,
    required this.animationDuration,
    required this.fraction,
    required this.pageLabel,
    required this.sliderLabel,
    required this.previousLabel,
    required this.nextLabel,
    required this.previousEnabled,
    required this.nextEnabled,
    required this.onPrevious,
    required this.onNext,
    required this.onFractionChangeStart,
    required this.onFractionChanged,
    required this.onFractionChangeEnd,
    required this.actions,
    super.key,
  });

  final bool visible;
  final ReaderThemeTokens tokens;
  final Duration animationDuration;
  final double fraction;
  final String pageLabel;
  final String sliderLabel;
  final String previousLabel;
  final String nextLabel;
  final bool previousEnabled;
  final bool nextEnabled;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final ValueChanged<double> onFractionChangeStart;
  final ValueChanged<double> onFractionChanged;
  final ValueChanged<double> onFractionChangeEnd;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: AnimatedOpacity(
        key: const Key('reader-bottom-opacity'),
        opacity: visible ? 1 : 0,
        duration: animationDuration,
        child: IgnorePointer(
          ignoring: !visible,
          child: Container(
            decoration: BoxDecoration(
              color: tokens.surface,
              border: Border(top: BorderSide(color: tokens.border)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          ReaderPageButton(
                            label: previousLabel,
                            icon: LucideIcons.chevronLeft,
                            tokens: tokens,
                            onTap: previousEnabled ? onPrevious : null,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: SizedBox(
                              height: 34,
                              child: Semantics(
                                label: sliderLabel,
                                child: SliderTheme(
                                  data: SliderTheme.of(context).copyWith(
                                    trackHeight: 4,
                                    trackShape:
                                        const RoundedRectSliderTrackShape(),
                                    thumbShape: const RoundSliderThumbShape(
                                      enabledThumbRadius: 5,
                                    ),
                                    activeTrackColor: tokens.primary,
                                    inactiveTrackColor: tokens.border,
                                    thumbColor: tokens.primary,
                                    overlayColor: tokens.primary.withValues(
                                      alpha: 0.16,
                                    ),
                                  ),
                                  child: Slider(
                                    key: const Key('reader-progress-slider'),
                                    value: fraction.clamp(0.0, 1.0),
                                    onChangeStart: onFractionChangeStart,
                                    onChanged: onFractionChanged,
                                    onChangeEnd: onFractionChangeEnd,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          ReaderPageButton(
                            label: nextLabel,
                            icon: LucideIcons.chevronRight,
                            tokens: tokens,
                            onTap: nextEnabled ? onNext : null,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        pageLabel,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 6, bottom: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      for (final action in actions) Expanded(child: action),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ReaderPageButton extends StatelessWidget {
  const ReaderPageButton({
    required this.label,
    required this.icon,
    required this.tokens,
    required this.onTap,
    super.key,
  });

  final String label;
  final IconData icon;
  final ReaderThemeTokens tokens;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: Material(
        color: tokens.surface,
        shape: CircleBorder(side: BorderSide(color: tokens.border)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 34,
            height: 34,
            child: Icon(
              icon,
              size: 19,
              color: enabled
                  ? tokens.textPrimary
                  : tokens.textSecondary.withValues(alpha: 0.38),
            ),
          ),
        ),
      ),
    );
  }
}

class ReaderViewIcon extends StatelessWidget {
  const ReaderViewIcon({required this.tokens, super.key});

  final ReaderThemeTokens tokens;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 24,
      child: Center(
        child: Text(
          'Aa',
          style: TextStyle(
            fontFamily: 'Literata',
            fontSize: 20,
            height: 1,
            color: tokens.textPrimary.withValues(alpha: 0.75),
          ),
        ),
      ),
    );
  }
}

class SelectionBookmarkPill extends StatelessWidget {
  const SelectionBookmarkPill({
    required this.label,
    required this.tokens,
    required this.onTap,
    super.key,
  });

  final String label;
  final ReaderThemeTokens tokens;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        key: const Key('selection-pill'),
        color: tokens.primary,
        borderRadius: BorderRadius.circular(999),
        elevation: 6,
        shadowColor: tokens.textPrimary.withValues(alpha: 0.28),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  LucideIcons.bookmarkPlus,
                  size: 17,
                  color: tokens.onPrimary,
                ),
                const SizedBox(width: 7),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: tokens.onPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ReaderBarButton extends StatelessWidget {
  const ReaderBarButton({
    required this.icon,
    required this.label,
    required this.tokens,
    required this.onTap,
    super.key,
  });

  final Widget icon;
  final String label;
  final ReaderThemeTokens tokens;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44, minWidth: 64),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconTheme(
                    data: IconThemeData(
                      color: tokens.textPrimary.withValues(alpha: 0.75),
                      size: 24,
                    ),
                    child: icon,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: tokens.textPrimary.withValues(alpha: 0.75),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
