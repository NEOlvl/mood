import 'package:material_ui/material_ui.dart';
import 'package:mood/presentation/theme/mood_card_palette.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';

enum MoodButtonKind {
  /// Library primary button (`.m-btn`): accent background, dark text.
  primary,

  /// Muted book-pill surface with active-colored text.
  secondary,

  /// Transparent with a border (`.m-btn.ghost`).
  ghost,

  /// Book-page action context: deep wine background, white text.
  /// Only for places where the prototype uses `--book-action` buttons.
  bookAction,

  /// Second-palette primary button (`.c-btn`): used on add-book/reader-card
  /// context screens.
  cardPrimary,

  /// Transparent second-palette action with the card border/primary colors.
  cardGhost,
}

class MoodButton extends StatelessWidget {
  const MoodButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.kind = MoodButtonKind.primary,
    this.icon,
    this.expand = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final MoodButtonKind kind;
  final IconData? icon;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final tokens = context.moodTokens;
    final background = switch (kind) {
      MoodButtonKind.primary => tokens.accent,
      MoodButtonKind.secondary => tokens.bookPill,
      MoodButtonKind.ghost => Colors.transparent,
      MoodButtonKind.bookAction => tokens.bookAction,
      MoodButtonKind.cardPrimary => MoodCardPalette.primary,
      MoodButtonKind.cardGhost => Colors.transparent,
    };
    final foreground = switch (kind) {
      MoodButtonKind.primary => tokens.textPrimary,
      MoodButtonKind.secondary => tokens.active,
      MoodButtonKind.ghost => tokens.textPrimary,
      MoodButtonKind.bookAction => tokens.onAction,
      MoodButtonKind.cardPrimary => MoodCardPalette.onPrimary,
      MoodButtonKind.cardGhost => MoodCardPalette.primary,
    };
    final isCard =
        kind == MoodButtonKind.cardPrimary || kind == MoodButtonKind.cardGhost;

    return SizedBox(
      width: expand ? double.infinity : null,
      // `.c-btn` is 52px tall; other buttons keep a 46px touch-friendly
      // minimum (prototype: 44px).
      height: isCard ? 52 : 46,
      child: TextButton.icon(
        onPressed: onPressed,
        icon: icon == null
            ? const SizedBox.shrink()
            : Icon(icon, size: 18, color: foreground),
        label: Text(label),
        style: TextButton.styleFrom(
          backgroundColor: background,
          foregroundColor: foreground,
          disabledForegroundColor: tokens.textSecondary,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(MoodLayoutTokens.buttonRadius),
            side: kind == MoodButtonKind.ghost
                ? BorderSide(color: tokens.border)
                : kind == MoodButtonKind.cardGhost
                ? const BorderSide(color: MoodCardPalette.border)
                : BorderSide.none,
          ),
          textStyle: TextStyle(
            fontFamily: 'Inter',
            fontSize: isCard ? 16 : 15,
            fontWeight: FontWeight.w600,
            height: 1.2,
          ),
        ),
      ),
    );
  }
}

class MoodIconButton extends StatelessWidget {
  const MoodIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    super.key,
    this.selected = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final tokens = context.moodTokens;
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      icon: Icon(icon, size: 21),
      color: selected ? tokens.active : tokens.textSecondary,
      style: IconButton.styleFrom(
        minimumSize: const Size.square(MoodLayoutTokens.minTapTarget),
        backgroundColor: selected ? tokens.bookPill : Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
