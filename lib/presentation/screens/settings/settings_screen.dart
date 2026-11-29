import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/components/mood_page_header.dart';
import 'package:mood/presentation/components/mood_settings_tile.dart';
import 'package:mood/presentation/components/mood_toast.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            MoodLayoutTokens.screenPadding,
            22,
            MoodLayoutTokens.screenPadding,
            MoodLayoutTokens.bottomNavigationClearance,
          ),
          children: [
            MoodPageHeader(title: l10n.navSettings),
            const SizedBox(height: 22),
            MoodSettingsTile(
              icon: LucideIcons.palette,
              title: l10n.settingsThemes,
              subtitle: l10n.settingsThemesSubtitle,
              badge: l10n.comingSoonBadge,
              onTap: () =>
                  MoodToast.show(context, l10n.settingsStageComingSoon),
            ),
            const SizedBox(height: 12),
            MoodSettingsTile(
              icon: LucideIcons.uploadCloud,
              title: l10n.settingsStorage,
              subtitle: l10n.settingsStorageSubtitle,
              badge: l10n.comingSoonBadge,
              onTap: () =>
                  MoodToast.show(context, l10n.settingsStageComingSoon),
            ),
            const SizedBox(height: 12),
            MoodSettingsTile(
              icon: LucideIcons.bookOpen,
              title: l10n.settingsReader,
              subtitle: l10n.settingsReaderSubtitle,
              badge: l10n.comingSoonBadge,
              onTap: () =>
                  MoodToast.show(context, l10n.settingsStageComingSoon),
            ),
            const SizedBox(height: 12),
            MoodSettingsTile(
              icon: LucideIcons.info,
              title: l10n.settingsAbout,
              subtitle: l10n.settingsAboutSubtitle,
              onTap: () => showAboutDialog(
                context: context,
                applicationName: l10n.appTitle,
                applicationVersion: '1.0.0',
                applicationLegalese: 'Mood',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
