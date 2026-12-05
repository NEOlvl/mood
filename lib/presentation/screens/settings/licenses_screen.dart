import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/components/mood_page_header.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';

/// Licenses screen with the same scrolling-header behaviour as the privacy
/// policy: the header is part of the scrollable content instead of a fixed
/// app bar.
class LicensesScreen extends StatefulWidget {
  const LicensesScreen({super.key});

  @override
  State<LicensesScreen> createState() => _LicensesScreenState();
}

class _LicensesScreenState extends State<LicensesScreen> {
  late final Future<_LicenseLibrary> _licenses = _loadLicenses();

  static Future<_LicenseLibrary> _loadLicenses() {
    return LicenseRegistry.licenses
        .fold<_LicenseLibrary>(
          _LicenseLibrary(),
          (library, entry) => library..add(entry),
        )
        .then((library) => library..sortPackages());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.moodTokens;

    return Scaffold(
      body: SafeArea(
        child: FutureBuilder<_LicenseLibrary>(
          future: _licenses,
          builder: (context, snapshot) {
            final library = snapshot.data;
            return ListView(
              padding: const EdgeInsets.fromLTRB(
                MoodLayoutTokens.screenPadding,
                MoodLayoutTokens.screenHeaderTopPadding,
                MoodLayoutTokens.screenPadding,
                32,
              ),
              children: [
                MoodPageHeader(
                  title: l10n.settingsAboutLicenses,
                  wrapTitle: true,
                  onBack: context.pop,
                ),
                const SizedBox(height: 18),
                if (library == null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 80),
                    child: Center(
                      child: CircularProgressIndicator(color: tokens.active),
                    ),
                  )
                else
                  for (final packageName in library.packageNames)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _LicensePackageCard(
                        packageName: packageName,
                        entries: library.entriesFor(packageName),
                      ),
                    ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _LicensePackageCard extends StatefulWidget {
  const _LicensePackageCard({required this.packageName, required this.entries});

  final String packageName;
  final List<LicenseEntry> entries;

  @override
  State<_LicensePackageCard> createState() => _LicensePackageCardState();
}

class _LicensePackageCardState extends State<_LicensePackageCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final tokens = context.moodTokens;
    return Container(
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => setState(() => _expanded = !_expanded),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 13,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.packageName,
                        style: Theme.of(context).textTheme.labelLarge
                            ?.copyWith(color: tokens.textPrimary),
                      ),
                    ),
                    Icon(
                      _expanded
                          ? LucideIcons.chevronUp
                          : LucideIcons.chevronDown,
                      size: 18,
                      color: tokens.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_expanded)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Divider(height: 1, color: tokens.border),
                  const SizedBox(height: 13),
                  for (final entry in widget.entries)
                    for (final paragraph in entry.paragraphs)
                      Padding(
                        padding: EdgeInsets.only(
                          left:
                              paragraph.indent ==
                                  LicenseParagraph.centeredIndent
                              ? 0
                              : paragraph.indent * 12,
                          bottom: 9,
                        ),
                        child: Text(
                          paragraph.text,
                          textAlign:
                              paragraph.indent ==
                                  LicenseParagraph.centeredIndent
                              ? TextAlign.center
                              : TextAlign.start,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: tokens.textPrimary,
                                height: 1.45,
                              ),
                        ),
                      ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _LicenseLibrary {
  final Map<String, List<LicenseEntry>> _entriesByPackage = {};
  final List<String> packageNames = [];

  void add(LicenseEntry entry) {
    for (final package in entry.packages) {
      final entries = _entriesByPackage.putIfAbsent(
        package,
        () => <LicenseEntry>[],
      );
      if (!entries.contains(entry)) {
        entries.add(entry);
      }
    }
  }

  List<LicenseEntry> entriesFor(String packageName) =>
      _entriesByPackage[packageName] ?? const <LicenseEntry>[];

  void sortPackages() {
    packageNames
      ..clear()
      ..addAll(_entriesByPackage.keys)
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  }
}
