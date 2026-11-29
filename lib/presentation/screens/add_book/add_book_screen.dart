import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/components/mood_buttons.dart';
import 'package:mood/presentation/components/mood_empty_state.dart';
import 'package:mood/presentation/components/mood_page_header.dart';
import 'package:mood/presentation/components/mood_toast.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';

class AddBookScreen extends StatelessWidget {
  const AddBookScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.moodTokens;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(MoodLayoutTokens.screenPadding),
          child: Column(
            children: [
              MoodPageHeader(
                title: l10n.addBook,
                onBack: () => Navigator.of(context).maybePop(),
              ),
              const SizedBox(height: 28),
              MoodEmptyState(
                title: l10n.addBookDropTitle,
                message: l10n.addBookFormats,
                action: MoodButton(
                  label: l10n.chooseFile,
                  icon: LucideIcons.upload,
                  onPressed: () =>
                      MoodToast.show(context, l10n.importStageComingSoon),
                ),
              ),
              const SizedBox(height: 18),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: tokens.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: tokens.border),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(LucideIcons.bookOpen, size: 22, color: tokens.active),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        l10n.addBookSupportMessage,
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(color: tokens.textSecondary),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
