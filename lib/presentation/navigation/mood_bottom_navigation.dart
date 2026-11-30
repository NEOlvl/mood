import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';

class MoodBottomNavigation extends StatelessWidget {
  const MoodBottomNavigation({
    required this.currentIndex,
    required this.labels,
    required this.semanticLabel,
    required this.onSelect,
    super.key,
  });

  final int currentIndex;
  final List<String> labels;
  final String semanticLabel;
  final ValueChanged<int> onSelect;

  static const _icons = [
    LucideIcons.home,
    LucideIcons.heart,
    LucideIcons.bookmark,
    LucideIcons.settings,
  ];

  @override
  Widget build(BuildContext context) {
    final tokens = context.moodTokens;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 0, 10, 12),
        child: Semantics(
          container: true,
          label: semanticLabel,
          child: Container(
            height: MoodLayoutTokens.bottomNavigationHeight,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            decoration: BoxDecoration(
              color: tokens.accent,
              borderRadius: BorderRadius.circular(
                MoodLayoutTokens.navigationRadius,
              ),
              boxShadow: [
                BoxShadow(
                  color: tokens.textPrimary.withValues(alpha: 0.18),
                  blurRadius: 22,
                  offset: const Offset(0, 9),
                ),
              ],
            ),
            child: Row(
              children: List.generate(labels.length, (index) {
                return Expanded(
                  child: _NavigationItem(
                    icon: _icons[index],
                    label: labels[index],
                    selected: index == currentIndex,
                    onTap: () => onSelect(index),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavigationItem extends StatelessWidget {
  const _NavigationItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.moodTokens;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: SizedBox(
          height: 44,
          child: Center(
            child: AnimatedContainer(
              duration: MediaQuery.maybeOf(context)?.disableAnimations ?? false
                  ? Duration.zero
                  : const Duration(milliseconds: 170),
              curve: Curves.easeOut,
              width: selected ? 54 : 40,
              height: selected ? 34 : 40,
              decoration: BoxDecoration(
                color: selected ? tokens.surface : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
                border: selected
                    ? Border.all(
                        color: tokens.textPrimary.withValues(alpha: 0.14),
                      )
                    : null,
              ),
              alignment: Alignment.center,
              child: Icon(
                icon,
                size: 21,
                color: selected
                    ? tokens.active
                    : tokens.textPrimary.withValues(alpha: 0.52),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
