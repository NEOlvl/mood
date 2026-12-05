import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/application/settings/settings_providers.dart';
import 'package:mood/application/theme/app_theme_controller.dart';
import 'package:mood/data/backup/backup_service.dart';
import 'package:mood/domain/theme/app_theme_settings.dart';
import 'package:mood/data/settings/storage_service.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/components/mood_page_header.dart';
import 'package:mood/presentation/components/mood_settings_tile.dart';
import 'package:mood/presentation/components/mood_toast.dart';
import 'package:mood/presentation/theme/app_icon_catalog.dart';
import 'package:mood/presentation/theme/mood_theme_catalog.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';
import 'package:package_info_plus/package_info_plus.dart';

class SettingsThemesScreen extends ConsumerWidget {
  const SettingsThemesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.moodTokens;
    final appThemeSettings = ref.watch(appThemeControllerProvider);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            MoodLayoutTokens.screenPadding,
            MoodLayoutTokens.screenHeaderTopPadding,
            MoodLayoutTokens.screenPadding,
            32,
          ),
          children: [
            MoodPageHeader(title: l10n.settingsThemes, onBack: context.pop),
            const SizedBox(height: 22),
            Text(
              l10n.settingsThemesAppSection,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            for (final definition in MoodThemeCatalog.themes.values) ...[
              _AppThemeChoiceCard(
                key: Key('app-theme-${definition.id}'),
                title: switch (definition.id) {
                  MoodThemeCatalog.iceThemeId => l10n.settingsIceTheme,
                  MoodThemeCatalog.blueNightThemeId =>
                    l10n.settingsBlueNightTheme,
                  _ => l10n.settingsPowderRose,
                },
                note: switch (definition.id) {
                  MoodThemeCatalog.iceThemeId => l10n.settingsIceThemeNote,
                  MoodThemeCatalog.blueNightThemeId =>
                    l10n.settingsBlueNightThemeNote,
                  _ => l10n.settingsPowderRoseNote,
                },
                themeTokens: definition.forcedBrightness == Brightness.dark
                    ? (definition.dark ?? definition.light)
                    : definition.light,
                icon: switch (definition.id) {
                  MoodThemeCatalog.iceThemeId => LucideIcons.snowflake,
                  MoodThemeCatalog.blueNightThemeId => LucideIcons.moonStar,
                  _ => LucideIcons.rose,
                },
                darkThemeTokens: definition.forcedBrightness == null
                    ? definition.dark
                    : null,
                selected: appThemeSettings.themeId == definition.id,
                tokens: tokens,
                onTap: () => ref
                    .read(appThemeControllerProvider.notifier)
                    .setThemeId(definition.id),
                modeSelector: definition.forcedBrightness != null
                    ? null
                    : _ModeSegmentedControl(
                        mode: appThemeSettings.mode,
                        tokens: tokens,
                        onChanged: (mode) {
                          final controller = ref.read(
                            appThemeControllerProvider.notifier,
                          );
                          if (appThemeSettings.themeId != definition.id) {
                            controller.setThemeId(definition.id);
                          }
                          controller.setMode(mode);
                        },
                      ),
              ),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 26),
            Text(
              l10n.settingsThemesIconSection,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: tokens.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: tokens.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final definition in MoodAppIconCatalog.definitions)
                        _AppIconChoiceCard(
                          key: Key('app-icon-${definition.id}'),
                          definition: definition,
                          selected: appThemeSettings.iconId == definition.id,
                          tokens: tokens,
                          label: switch (definition.id) {
                            'powder-alt' => l10n.settingsIconPowderAlt,
                            'light' => l10n.settingsIconLight,
                            'dark' => l10n.settingsIconDark,
                            _ => l10n.settingsIconDefault,
                          },
                          onTap: definition.available
                              ? () => ref
                                  .read(appThemeControllerProvider.notifier)
                                  .setIconId(definition.id)
                              : null,
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    l10n.settingsIconNote,
                    style: TextStyle(fontSize: 12, color: tokens.textSecondary),
                  ),
                ],
              ),
            ),
                    ],
        ),
      ),
    );
  }
}

class _AppThemeChoiceCard extends StatelessWidget {
  const _AppThemeChoiceCard({
    required this.title,
    required this.note,
    required this.themeTokens,
    required this.selected,
    required this.tokens,
    required this.onTap,
    required this.icon,
    this.darkThemeTokens,
    this.modeSelector,
    super.key,
  });

  final String title;
  final String note;
  final MoodThemeTokens themeTokens;
  final IconData icon;
  final bool selected;
  final MoodThemeTokens tokens;
  final VoidCallback onTap;

  /// Dark mode counterpart of the theme, when it has one: the preview square
  /// becomes a two-tone split signalling the dual nature of the theme.
  final MoodThemeTokens? darkThemeTokens;

  /// Optional footer control embedded in the card (the brightness mode
  /// segmented control for dual-mode themes).
  final Widget? modeSelector;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: tokens.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? tokens.bookAction : tokens.border,
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: tokens.border),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: darkThemeTokens == null
                            ? [themeTokens.canvas, themeTokens.surface]
                            : [themeTokens.canvas, darkThemeTokens!.canvas],
                      ),
                    ),
                    child: Center(
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: themeTokens.active,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Icon(
                            icon,
                            size: 14,
                            color: themeTokens.onAction,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: tokens.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          note,
                          style: TextStyle(
                            fontSize: 12,
                            color: tokens.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Icon(
                    selected ? LucideIcons.circleCheck : LucideIcons.circle,
                    size: 20,
                    color: selected ? tokens.bookAction : tokens.textSecondary,
                  ),
                ],
              ),
              if (modeSelector != null) ...[
                const SizedBox(height: 12),
                Divider(height: 1, color: tokens.border),
                const SizedBox(height: 12),
                modeSelector!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Light/dark segmented control embedded in the powder-rose theme card.
/// Tapping a segment also selects the parent theme: the user's intent in
/// this control is unambiguous ("I want this theme in this mode").
class _ModeSegmentedControl extends StatelessWidget {
  const _ModeSegmentedControl({
    required this.mode,
    required this.tokens,
    required this.onChanged,
  });

  final AppThemeModePreference mode;
  final MoodThemeTokens tokens;
  final ValueChanged<AppThemeModePreference> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final entries = [
      (
        AppThemeModePreference.light,
        l10n.settingsThemeModeLight,
        LucideIcons.sun,
      ),
      (
        AppThemeModePreference.dark,
        l10n.settingsThemeModeDark,
        LucideIcons.moon,
      ),
    ];
    return Container(
      height: 40,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: tokens.bookPill,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          for (final entry in entries) ...[
            Expanded(
              child: _ModeSegment(
                key: Key('theme-mode-${entry.$1.name}'),
                label: entry.$2,
                icon: entry.$3,
                selected: mode == entry.$1,
                tokens: tokens,
                onTap: () => onChanged(entry.$1),
              ),
            ),
            if (entry != entries.last) const SizedBox(width: 3),
          ],
        ],
      ),
    );
  }
}

class _ModeSegment extends StatelessWidget {
  const _ModeSegment({
    required this.label,
    required this.icon,
    required this.selected,
    required this.tokens,
    required this.onTap,
    super.key,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final MoodThemeTokens tokens;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? tokens.active : Colors.transparent,
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: onTap,
        child: SizedBox(
          height: 34,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 15,
                color: selected ? tokens.onAction : tokens.textSecondary,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: selected ? tokens.onAction : tokens.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AppIconChoiceCard extends StatelessWidget {
  const _AppIconChoiceCard({
    required this.definition,
    required this.selected,
    required this.tokens,
    required this.label,
    required this.onTap,
    super.key,
  });

  final MoodAppIconDefinition definition;
  final bool selected;
  final MoodThemeTokens tokens;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Opacity(
      opacity: enabled ? 1 : 0.48,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            width: 72,
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected ? tokens.bookAction : tokens.border,
                width: selected ? 2 : 1,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: definition.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: tokens.border),
                  ),
                  child: definition.assetPath == null
                      ? Icon(
                          LucideIcons.moon,
                          size: 22,
                          color: definition.foreground,
                        )
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(11),
                          child: Image.asset(
                            definition.assetPath!,
                            fit: BoxFit.cover,
                          ),
                        ),
                ),
                const SizedBox(height: 7),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? tokens.bookAction : tokens.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SettingsStorageScreen extends ConsumerStatefulWidget {
  const SettingsStorageScreen({super.key});

  @override
  ConsumerState<SettingsStorageScreen> createState() =>
      _SettingsStorageScreenState();
}

class _SettingsStorageScreenState extends ConsumerState<SettingsStorageScreen> {
  bool _busy = false;

  Future<void> _clearCache() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.settingsClearCacheConfirmTitle),
        content: Text(l10n.settingsClearCacheConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancelButton),
          ),
          TextButton(
            key: const Key('clear-cache-confirm'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.settingsClearCacheConfirmAction),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    setState(() => _busy = true);
    final service = await ref.read(storageServiceProvider.future);
    final freed = await service.clearCache();
    ref.invalidate(storageUsageProvider);
    if (mounted) {
      setState(() => _busy = false);
      MoodToast.show(
        context,
        l10n.settingsCacheClearedToast(formatBytes(freed)),
      );
    }
  }

  Future<void> _exportBackup() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final json = await ref.read(backupServiceProvider).exportToJson();
      final stamp = DateFormat('yyyyMMdd').format(DateTime.now());
      final saved = await ref
          .read(backupFileGatewayProvider)
          .saveBackup('mood-backup-$stamp.json', json);
      if (!mounted) {
        return;
      }
      MoodToast.show(
        context,
        saved
            ? l10n.settingsBackupExportedToast
            : l10n.settingsBackupExportCancelled,
      );
    } catch (_) {
      if (mounted) {
        MoodToast.show(context, l10n.settingsBackupImportError);
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _importBackup() async {
    setState(() => _busy = true);
    try {
      final content = await ref.read(backupFileGatewayProvider).pickBackup();
      if (content != null) {
        await _runImport(content);
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _runImport(String content) async {
    final l10n = AppLocalizations.of(context);
    try {
      final result = await ref
          .read(backupServiceProvider)
          .importFromJson(content);
      if (!mounted) {
        return;
      }
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          key: const Key('backup-result-dialog'),
          title: Text(l10n.settingsBackupResultTitle),
          content: Text(
            l10n.settingsBackupResultBody(
              result.importedBookmarks,
              result.skippedBooks,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.closeButton),
            ),
          ],
        ),
      );
    } on BackupFormatException catch (error) {
      if (!mounted) {
        return;
      }
      MoodToast.show(
        context,
        error.error == BackupError.newerVersion
            ? l10n.settingsBackupNewerVersion
            : l10n.settingsBackupInvalidFile,
      );
    } catch (_) {
      if (mounted) {
        MoodToast.show(context, l10n.settingsBackupImportError);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.moodTokens;
    final usage = ref.watch(storageUsageProvider);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            MoodLayoutTokens.screenPadding,
            MoodLayoutTokens.screenHeaderTopPadding,
            MoodLayoutTokens.screenPadding,
            32,
          ),
          children: [
            MoodPageHeader(title: l10n.settingsStorage, onBack: context.pop),
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: tokens.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: tokens.border),
              ),
              child: usage.when(
                loading: () => Text(
                  l10n.settingsStorageCalculating,
                  style: TextStyle(color: tokens.textSecondary),
                ),
                error: (_, _) => const SizedBox.shrink(),
                data: (data) => Column(
                  children: [
                    _UsageRow(
                      label: l10n.settingsStorageBooks,
                      value: formatBytes(data.booksBytes),
                      tokens: tokens,
                    ),
                    _UsageRow(
                      label: l10n.settingsStorageCovers,
                      value: formatBytes(data.coversBytes),
                      tokens: tokens,
                    ),
                    _UsageRow(
                      label: l10n.settingsStorageCache,
                      value: formatBytes(data.cacheBytes),
                      tokens: tokens,
                    ),
                    const Divider(height: 20),
                    _UsageRow(
                      label: l10n.settingsStorageUsed,
                      value: formatBytes(data.totalBytes),
                      tokens: tokens,
                      bold: true,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            _ActionButton(
              key: const Key('clear-cache-button'),
              icon: LucideIcons.trash2,
              label: l10n.settingsClearCache,
              tokens: tokens,
              busy: _busy,
              onTap: _clearCache,
            ),
            const SizedBox(height: 20),
            Text(
              l10n.settingsBackupNote,
              style: TextStyle(
                fontSize: 12,
                height: 1.45,
                color: tokens.textSecondary,
              ),
            ),
            const SizedBox(height: 10),
            _ActionButton(
              key: const Key('backup-export-button'),
              icon: LucideIcons.upload,
              label: l10n.settingsBackupExport,
              tokens: tokens,
              busy: _busy,
              onTap: _exportBackup,
            ),
            const SizedBox(height: 10),
            _ActionButton(
              key: const Key('backup-import-button'),
              icon: LucideIcons.download,
              label: l10n.settingsBackupImport,
              tokens: tokens,
              busy: _busy,
              onTap: _importBackup,
            ),
          ],
        ),
      ),
    );
  }
}

class _UsageRow extends StatelessWidget {
  const _UsageRow({
    required this.label,
    required this.value,
    required this.tokens,
    this.bold = false,
  });

  final String label;
  final String value;
  final MoodThemeTokens tokens;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
                color: tokens.textPrimary,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: bold ? tokens.bookAction : tokens.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.tokens,
    required this.busy,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String label;
  final MoodThemeTokens tokens;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: tokens.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: busy ? null : onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: tokens.border),
          ),
          child: Row(
            children: [
              Icon(icon, size: 18, color: tokens.bookAction),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: tokens.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SettingsAboutScreen extends StatelessWidget {
  const SettingsAboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.moodTokens;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            MoodLayoutTokens.screenPadding,
            MoodLayoutTokens.screenHeaderTopPadding,
            MoodLayoutTokens.screenPadding,
            32,
          ),
          children: [
            MoodPageHeader(title: l10n.settingsAbout, onBack: context.pop),
            const SizedBox(height: 22),
            FutureBuilder<PackageInfo>(
              future: PackageInfo.fromPlatform(),
              builder: (context, snapshot) {
                final info = snapshot.data;
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: tokens.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: tokens.border),
                  ),
                  child: Text(
                    info == null
                        ? l10n.appTitle
                        : l10n.settingsAboutVersion(
                            info.buildNumber,
                            info.version,
                          ),
                    key: const Key('about-version'),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: tokens.textPrimary,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 14),
            MoodSettingsTile(
              key: const Key('about-policy-tile'),
              icon: LucideIcons.shieldCheck,
              title: l10n.settingsAboutPolicy,
              onTap: () => context.push('/settings/policy'),
            ),
            const SizedBox(height: 10),
            MoodSettingsTile(
              key: const Key('about-licenses-tile'),
              icon: LucideIcons.scale,
              title: l10n.settingsAboutLicenses,
              onTap: () => context.push('/settings/licenses'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Segmented system/light/dark brightness control. Disabled when the
/// selected application theme forces its own brightness.
