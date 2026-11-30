import 'package:material_ui/material_ui.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';

enum MoodButtonKind { primary, secondary, ghost }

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
      MoodButtonKind.primary => tokens.bookAction,
      MoodButtonKind.secondary => tokens.bookPill,
      MoodButtonKind.ghost => Colors.transparent,
    };
    final foreground = switch (kind) {
      MoodButtonKind.primary => tokens.onAction,
      MoodButtonKind.secondary => tokens.active,
      MoodButtonKind.ghost => tokens.active,
    };

    return SizedBox(
      width: expand ? double.infinity : null,
      height: 46,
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
                : BorderSide.none,
          ),
          textStyle: Theme.of(context).textTheme.labelLarge
              ?.copyWith(fontWeight: FontWeight.w700),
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
