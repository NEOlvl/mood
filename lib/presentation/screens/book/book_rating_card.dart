import 'package:material_ui/material_ui.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';

class BookRatingCard extends StatelessWidget {
  const BookRatingCard({
    super.key,
    required this.rating,
    required this.onChanged,
  });

  final int rating;
  final ValueChanged<int> onChanged;

  String _titleFor(AppLocalizations l10n, int value) {
    return switch (value) {
      1 => l10n.ratingTitle1,
      2 => l10n.ratingTitle2,
      3 => l10n.ratingTitle3,
      4 => l10n.ratingTitle4,
      5 => l10n.ratingTitle5,
      _ => l10n.ratePromptTitle,
    };
  }

  String _subtitleFor(AppLocalizations l10n, int value) {
    return switch (value) {
      1 => l10n.ratingSubtitle1,
      2 => l10n.ratingSubtitle2,
      3 => l10n.ratingSubtitle3,
      4 => l10n.ratingSubtitle4,
      5 => l10n.ratingSubtitle5,
      _ => l10n.ratePrompt,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.moodTokens;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: tokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.myRatingTitle,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: tokens.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(5, (index) {
              final value = index + 1;
              final color = Color.lerp(
                tokens.bookPill,
                tokens.bookAction,
                (value - 1) / 4,
              )!;
              final selected = value == rating;
              return Semantics(
                button: true,
                checked: selected,
                label: l10n.ratingOptionLabel(value, _titleFor(l10n, value)),
                child: InkWell(
                  key: Key('rating-dot-$value'),
                  customBorder: const CircleBorder(),
                  onTap: () => onChanged(value),
                  child: Container(
                    width: 48,
                    height: 48,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected ? color : Colors.transparent,
                        width: 1.5,
                      ),
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: color,
                        border: Border.all(
                          color: tokens.textPrimary.withValues(alpha: 0.22),
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 18),
          Center(
            child: Text(
              _titleFor(l10n, rating),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontFamily: 'Lora',
                fontSize: 22,
                height: 1.25,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Center(
            child: Text(
              _subtitleFor(l10n, rating),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: tokens.textSecondary,
                fontSize: 15,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
