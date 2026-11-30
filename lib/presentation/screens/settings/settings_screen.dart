import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/components/mood_page_header.dart';
import 'package:mood/presentation/components/mood_settings_tile.dart';
import 'package:go_router/go_router.dart';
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
              key: const Key('settings-themes-tile'),
              icon: LucideIcons.palette,
              title: l10n.settingsThemes,
              subtitle: l10n.settingsThemesSubtitle,
              onTap: () => context.push('/settings/themes'),
            ),
            const SizedBox(height: 12),
            MoodSettingsTile(
              key: const Key('settings-storage-tile'),
              icon: LucideIcons.uploadCloud,
              title: l10n.settingsStorage,
              subtitle: l10n.settingsStorageSubtitle,
              onTap: () => context.push('/settings/storage'),
            ),

            const SizedBox(height: 12),
            MoodSettingsTile(
              icon: LucideIcons.info,
              title: l10n.settingsAbout,
              subtitle: l10n.settingsAboutSubtitle,
              key: const Key('settings-about-tile'),
              onTap: () => context.push('/settings/about'),
            ),
          ],
        ),
      ),
    );
  }
}
