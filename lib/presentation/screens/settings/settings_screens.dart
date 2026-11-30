import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/application/reader/reader_providers.dart';
import 'package:mood/application/settings/settings_providers.dart';
import 'package:mood/data/backup/backup_service.dart';
import 'package:mood/data/settings/storage_service.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/components/mood_page_header.dart';
import 'package:mood/presentation/components/mood_settings_tile.dart';
import 'package:mood/presentation/components/mood_toast.dart';
import 'package:mood/presentation/screens/reader/reader_sheets.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';
import 'package:mood/presentation/theme/reader_theme_tokens.dart';
import 'package:package_info_plus/package_info_plus.dart';

class SettingsThemesScreen extends ConsumerWidget {
  const SettingsThemesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.moodTokens;
    final settings = ref.watch(readerSettingsControllerProvider);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            MoodLayoutTokens.screenPadding,
            22,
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
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: tokens.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: tokens.bookAction, width: 2),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: tokens.bookPill,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: tokens.border),
                    ),
                    child: Icon(
                      LucideIcons.check,
                      size: 20,
                      color: tokens.bookAction,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.settingsPowderRose,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: tokens.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.settingsPowderRoseNote,
                          style: TextStyle(
                            fontSize: 12,
                            color: tokens.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.only(left: 4),
              child: Text(
                l10n.settingsMoreThemesSoon,
                style: TextStyle(fontSize: 12, color: tokens.textSecondary),
              ),
            ),
            const SizedBox(height: 26),
            Text(
              l10n.settingsThemesReaderSection,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: tokens.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: tokens.border),
              ),
              child: ReaderThemeSwatchRow(
                selected: settings.themeKind,
                tokens: ReaderThemeTokens.forKind(settings.themeKind),
                onThemeKind: (kind) => ref
                    .read(readerSettingsControllerProvider.notifier)
                    .setThemeKind(kind),
              ),
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.only(left: 4),
              child: Text(
                l10n.settingsThemesEmptyNote,
                style: TextStyle(fontSize: 12, color: tokens.textSecondary),
              ),
            ),
          ],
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
            22,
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
            22,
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
              subtitle: '',
              onTap: () => context.push('/settings/policy'),
            ),
            const SizedBox(height: 12),
            MoodSettingsTile(
              key: const Key('about-licenses-tile'),
              icon: LucideIcons.scale,
              title: l10n.settingsAboutLicenses,
              subtitle: '',
              onTap: () => showLicensePage(
                context: context,
                applicationName: l10n.appTitle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
