import 'package:material_ui/material_ui.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';

class MoodToast {
  const MoodToast._();

  static void show(BuildContext context, String message) {
    final tokens = context.moodTokens;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: tokens.textPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          content: Text(
            message,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: tokens.surface),
          ),
        ),
      );
  }
}
