import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/presentation/components/mood_buttons.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';

class MoodPageHeader extends StatelessWidget {
  const MoodPageHeader({
    required this.title,
    super.key,
    this.subtitle,
    this.onBack,
    this.trailing,
    this.wrapTitle = false,
  });

  final String title;
  final String? subtitle;
  final bool wrapTitle;
  final VoidCallback? onBack;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final tokens = context.moodTokens;
    final titleText = Semantics(
      header: true,
      child: Text(
        title,
        maxLines: wrapTitle ? null : 1,
        overflow: wrapTitle ? null : TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.headlineSmall,
      ),
    );
    final subtitleText = subtitle == null
        ? null
        : Text(
            subtitle!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: tokens.textSecondary),
          );

    if (wrapTitle) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (onBack != null || trailing != null) ...[
            Row(
              children: [
                if (onBack != null)
                  MoodIconButton(
                    icon: LucideIcons.chevronLeft,
                    tooltip: MaterialLocalizations.of(context)
                        .backButtonTooltip,
                    onPressed: onBack,
                  ),
                const Spacer(),
                ?trailing,
              ],
            ),
            const SizedBox(height: 8),
          ],
          titleText,
          if (subtitleText != null) ...[
            const SizedBox(height: 3),
            subtitleText,
          ],
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (onBack != null) ...[
          MoodIconButton(
            icon: LucideIcons.chevronLeft,
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: onBack,
          ),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              titleText,
              if (subtitleText != null) ...[
                const SizedBox(height: 3),
                subtitleText,
              ],
            ],
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 10), trailing!],
      ],
    );
  }
}
