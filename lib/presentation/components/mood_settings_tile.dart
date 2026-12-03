import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';

/// Settings row matching the prototype's `.m-rowitem`: radius 14,
/// min-height 56, compact horizontal padding, a plain active-colored icon,
/// a wrapping 15/500 title and a text2 chevron. The title is allowed to grow
/// to additional lines instead of being clipped: Russian legal labels are
/// wider than the prototype's short English rows, especially at large system
/// font scales.
class MoodSettingsTile extends StatelessWidget {
  const MoodSettingsTile({
    required this.icon,
    required this.title,
    required this.onTap,
    super.key,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final tokens = context.moodTokens;
    return Semantics(
      button: true,
      label: title,
      child: Material(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: tokens.border),
            ),
            child: Row(
              children: [
                Icon(icon, size: 21, color: tokens.active),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    softWrap: true,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      height: 1.25,
                      color: tokens.textPrimary,
                    ),
                  ),
                ),
                if (trailing != null) ...[const SizedBox(width: 8), trailing!],
                const SizedBox(width: 8),
                Icon(
                  LucideIcons.chevronRight,
                  size: 19,
                  color: tokens.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
