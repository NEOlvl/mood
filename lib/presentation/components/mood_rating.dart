import 'package:material_ui/material_ui.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';

class MoodRatingDots extends StatelessWidget {
  const MoodRatingDots({
    required this.value,
    required this.onChanged,
    super.key,
  });

  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.moodTokens;
    return Semantics(
      label: l10n.ratingControlLabel(value),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(5, (index) {
          final rating = index + 1;
          final selected = rating <= value;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: InkWell(
              onTap: () => onChanged(rating == value ? 0 : rating),
              borderRadius: BorderRadius.circular(999),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? tokens.highlight : Colors.transparent,
                  border: Border.all(
                    color: selected ? tokens.active : tokens.border,
                    width: selected ? 1.5 : 1,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
