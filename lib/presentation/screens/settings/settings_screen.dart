import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/application/library/library_providers.dart';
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
    final trashCount = ref.watch(trashedBooksProvider).value?.length ?? 0;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            MoodLayoutTokens.screenPadding,
            MoodLayoutTokens.screenHeaderTopPadding,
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
              onTap: () => context.push('/settings/themes'),
            ),
            const SizedBox(height: 10),
            MoodSettingsTile(
              key: const Key('settings-storage-tile'),
              icon: LucideIcons.uploadCloud,
              title: l10n.settingsStorage,
              onTap: () => context.push('/settings/storage'),
            ),
            const SizedBox(height: 10),
            MoodSettingsTile(
              key: const Key('settings-trash-tile'),
              icon: LucideIcons.trash2,
              title: l10n.settingsTrash,
              trailing: trashCount == 0 ? null : _CountBadge(count: trashCount),
              onTap: () => context.push('/settings/trash'),
            ),

            const SizedBox(height: 10),
            MoodSettingsTile(
              icon: LucideIcons.info,
              title: l10n.settingsAbout,
              key: const Key('settings-about-tile'),
              onTap: () => context.push('/settings/about'),
            ),
          ],
        ),
      ),
    );
  }
}

class _CountBadge extends StatelessWidget {
  const _CountBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final tokens = context.moodTokens;
    return Container(
      constraints: const BoxConstraints(minWidth: 24),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: tokens.bookPill,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '$count',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: tokens.active,
        ),
      ),
    );
  }
}
