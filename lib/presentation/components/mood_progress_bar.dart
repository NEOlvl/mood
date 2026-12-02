import 'package:material_ui/material_ui.dart';
import 'package:mood/presentation/theme/mood_card_palette.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';

/// Visual context for [MoodProgressBar], matching the prototype's
/// `.m-track`/`.m-fill` (library), `.bk-prog` (book page) and
/// `.c-track`/`.c-fill` (second-palette screens) variants.
enum MoodProgressVariant { library, book, card }

class MoodProgressBar extends StatelessWidget {
  const MoodProgressBar({
    required this.value,
    super.key,
    this.variant = MoodProgressVariant.library,
    this.height = 6,
  });

  final double value;
  final MoodProgressVariant variant;

  /// Track height: 6px in library/book contexts, 4px for the reader progress.
  final double height;

  @override
  Widget build(BuildContext context) {
    final tokens = context.moodTokens;
    final (trackColor, fillColor) = switch (variant) {
      MoodProgressVariant.library => (
        tokens.textPrimary.withValues(alpha: 0.13),
        tokens.active,
      ),
      MoodProgressVariant.book => (
        tokens.bookAction.withValues(alpha: 0.13),
        tokens.bookAction,
      ),
      MoodProgressVariant.card => (
        MoodCardPalette.border,
        MoodCardPalette.primary,
      ),
    };
    final normalized = value.isFinite ? value.clamp(0.0, 1.0).toDouble() : 0.0;
    final safeHeight = height.isFinite && height > 0 ? height : 6.0;
    final radius = BorderRadius.circular(safeHeight / 2);
    return SizedBox(
      height: safeHeight,
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(color: trackColor, borderRadius: radius),
          ),
          FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: normalized,
            child: DecoratedBox(
              decoration: BoxDecoration(color: fillColor, borderRadius: radius),
            ),
          ),
        ],
      ),
    );
  }
}
