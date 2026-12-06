import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mood/application/settings/settings_providers.dart';
import 'package:mood/data/backup/backup_service.dart';
import 'package:mood/data/settings/storage_service.dart';
import 'package:mood/presentation/components/mood_page_header.dart';
import 'package:mood/presentation/components/mood_settings_tile.dart';
import 'package:mood/presentation/screens/settings/licenses_screen.dart';
import 'package:mood/presentation/screens/settings/privacy_policy_screen.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:mood/l10n/generated/app_localizations.dart';
import 'package:mood/presentation/screens/settings/settings_screens.dart';
import 'package:mood/presentation/theme/mood_theme_catalog.dart';
import 'package:mood/presentation/theme/mood_theme_factory.dart';
import 'package:mood/presentation/theme/mood_theme_tokens.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('formatBytes formats ru units', () {
    expect(formatBytes(512), '512 Б');
    expect(formatBytes(2048), '2 КБ');
    expect(formatBytes(5 * 1024 * 1024), '5 МБ');
    expect(formatBytes((2.5 * 1024 * 1024 * 1024).round()), '2,5 ГБ');
  });

  test('storage service computes usage and clears only cache dirs', () async {
    final support = await Directory.systemTemp.createTemp('support');
    final cache = await Directory.systemTemp.createTemp('cache');
    addTearDown(() async {
      await support.delete(recursive: true);
      await cache.delete(recursive: true);
    });

    final books = Directory('${support.path}/library/books')
      ..createSync(recursive: true);
    final covers = Directory('${support.path}/library/covers')
      ..createSync(recursive: true);
    File('${books.path}/book.epub').writeAsBytesSync(List.filled(1000, 1));
    File('${covers.path}/cover.jpg').writeAsBytesSync(List.filled(500, 1));
    final converted = Directory('${support.path}/converted')
      ..createSync(recursive: true);
    File('${converted.path}/fb2.epub').writeAsBytesSync(List.filled(300, 1));
    final incoming = Directory('${cache.path}/incoming')
      ..createSync(recursive: true);
    File('${incoming.path}/tmp.pdf').writeAsBytesSync(List.filled(200, 1));

    final service = StorageService(
      supportDirectory: support,
      cacheDirectory: cache,
    );
    final usage = await service.computeUsage();
    expect(usage.booksBytes, 1000);
    expect(usage.coversBytes, 500);
    expect(usage.cacheBytes, 500);

    final freed = await service.clearCache();
    expect(freed, 500);
    // books/covers untouched
    expect(File('${books.path}/book.epub').existsSync(), isTrue);
    expect(File('${covers.path}/cover.jpg').existsSync(), isTrue);
    expect(converted.existsSync(), isFalse);
    expect(incoming.existsSync(), isFalse);
  });

  testWidgets('themes screen selects app themes and reader theme swatches', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: MoodThemeFactory.resolve(
            themeId: 'ice',
            brightness: Brightness.light,
          ),
          localizationsDelegates: <LocalizationsDelegate<dynamic>>[
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: const SettingsThemesScreen(),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Светлая'), findsWidgets);
    expect(find.text('Тёмная'), findsWidgets);
    expect(find.text('Скоро больше тем'), findsNothing);
    expect(find.byKey(const Key('app-theme-blue-night')), findsOneWidget);
    expect(find.byKey(const Key('app-icon-light')), findsOneWidget);
    // Reader-theme swatches live exclusively in the reader now; the settings
    // screen only offers the application themes.
    expect(find.byKey(const Key('reader-theme-sepia')), findsNothing);

    await tester.tap(find.byKey(const Key('app-theme-blue-night')));
    await tester.pump();
    var prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('theme.id'), MoodThemeCatalog.blueNightThemeId);



    // launcher icon selection persists
    await tester.tap(find.byKey(const Key('app-icon-dark')));
    await tester.pump();
    prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('theme.iconId'), 'dark');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('storage screen: usage, clear-cache confirm, backup actions', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final storage = FakeStorageService();
    final backup = FakeBackupService();
    final gateway = FakeBackupFileGateway();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storageUsageProvider.overrideWith(
            (ref) async => const StorageUsage(
              booksBytes: 2048,
              coversBytes: 512,
              cacheBytes: 1024,
            ),
          ),
          storageServiceProvider.overrideWith((ref) async => storage),
          backupServiceProvider.overrideWithValue(backup),
          backupFileGatewayProvider.overrideWithValue(gateway),
        ],
        child: MaterialApp(
          theme: MoodThemeFactory.resolve(
            themeId: 'ice',
            brightness: Brightness.light,
          ),
          localizationsDelegates: <LocalizationsDelegate<dynamic>>[
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: const SettingsStorageScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    // usage numbers from the fake
    expect(find.text('2 КБ'), findsOneWidget);
    expect(find.byKey(const Key('backup-export-button')), findsOneWidget);
    expect(find.byKey(const Key('backup-import-button')), findsOneWidget);

    // clear-cache: confirm dialog, confirm, fake called, toast shown
    await tester.tap(find.byKey(const Key('clear-cache-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Очистить кэш?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('clear-cache-confirm')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(storage.clearCacheCalls, 1);
    expect(find.textContaining('Освобождено'), findsOneWidget);

    // export: fake backup service serialises, gateway receives the file
    await tester.tap(find.byKey(const Key('backup-export-button')));
    await tester.pump();
    await tester.pump();
    expect(backup.exportCalls, 1);
    expect(gateway.savedFileName, isNotNull);
    expect(gateway.savedFileName, contains('mood-backup-'));
    expect(gateway.savedContent, '{"ok":true}');

    // import: gateway content goes through the backup service
    await tester.pump(const Duration(seconds: 5));
    await tester.pump();
    await tester.tap(find.byKey(const Key('backup-import-button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(backup.importCalls, 1);
    expect(backup.lastImportContent, '{"import":true}');
    // summary dialog shows counts
    expect(find.byKey(const Key('backup-result-dialog')), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('about screen: version, policy row, licenses row', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    PackageInfo.setMockInitialValues(
      appName: 'Mood',
      packageName: 'app.mood.reader',
      version: '1.2.3',
      buildNumber: '45',
      buildSignature: '',
    );
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: MoodThemeFactory.resolve(
            themeId: 'ice',
            brightness: Brightness.light,
          ),
          localizationsDelegates: <LocalizationsDelegate<dynamic>>[
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: const SettingsAboutScreen(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('Версия 1.2.3 (45)'), findsOneWidget);
    expect(find.text('Политика конфиденциальности'), findsOneWidget);
    expect(find.text('Лицензии открытого ПО'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('settings tile wraps long legal labels at large text scale', (
    tester,
  ) async {
    const title = 'Политика конфиденциальности';
    await tester.pumpWidget(
      MaterialApp(
        theme: MoodThemeFactory.resolve(
          themeId: 'ice',
          brightness: Brightness.light,
        ),
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
          child: Scaffold(
            body: Center(
              child: SizedBox(
                width: 320,
                child: MoodSettingsTile(
                  icon: LucideIcons.shieldCheck,
                  title: title,
                  onTap: () {},
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    final text = tester.widget<Text>(find.text(title));
    expect(text.maxLines, isNull);
    expect(text.overflow, isNull);
    expect(
      tester.getSize(find.byType(MoodSettingsTile)).height,
      greaterThan(56),
    );

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('privacy policy screen renders the policy text', (tester) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: MoodThemeFactory.resolve(
            themeId: 'ice',
            brightness: Brightness.light,
          ),
          localizationsDelegates: <LocalizationsDelegate<dynamic>>[
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: const PrivacyPolicyScreen(),
        ),
      ),
    );
    await tester.pump();
    expect(find.textContaining('полностью автономное'), findsOneWidget);
    expect(find.textContaining('vlad.k.o.262@yandex.ru'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('privacy policy wrapped title starts at the content edge', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: MoodThemeFactory.resolve(
            themeId: 'ice',
            brightness: Brightness.light,
          ),
          localizationsDelegates: <LocalizationsDelegate<dynamic>>[
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: const PrivacyPolicyScreen(),
        ),
      ),
    );
    await tester.pump();

    final titleLeft = tester
        .getTopLeft(find.text('Политика конфиденциальности'))
        .dx;
    final bodyLeft = tester
        .getTopLeft(find.textContaining('полностью автономное'))
        .dx;
    expect(titleLeft, bodyLeft);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('licenses and privacy policy share scrolling header structure', (
    tester,
  ) async {
    const expectedPadding = EdgeInsets.fromLTRB(
      MoodLayoutTokens.screenPadding,
      MoodLayoutTokens.screenHeaderTopPadding,
      MoodLayoutTokens.screenPadding,
      32,
    );

    Future<EdgeInsetsGeometry?> pumpAndReadPadding(Widget screen) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: MoodThemeFactory.resolve(
              themeId: 'ice',
              brightness: Brightness.light,
            ),
            localizationsDelegates: <LocalizationsDelegate<dynamic>>[
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: screen,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final headerFinder = find.descendant(
        of: find.byType(ListView),
        matching: find.byType(MoodPageHeader),
      );
      expect(headerFinder, findsOneWidget);
      expect(tester.widget<MoodPageHeader>(headerFinder).wrapTitle, isTrue);
      final titleText = tester.widget<Text>(
        find.descendant(of: headerFinder, matching: find.byType(Text)),
      );
      expect(titleText.maxLines, isNull);
      expect(titleText.overflow, isNull);
      return tester.widget<ListView>(find.byType(ListView)).padding;
    }

    final policyPadding = await pumpAndReadPadding(const PrivacyPolicyScreen());
    final licensesPadding = await pumpAndReadPadding(const LicensesScreen());

    expect(policyPadding, expectedPadding);
    expect(licensesPadding, expectedPadding);
    expect(licensesPadding, policyPadding);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });
}

class FakeStorageService extends StorageService {
  FakeStorageService()
    : super(
        supportDirectory: Directory.systemTemp,
        cacheDirectory: Directory.systemTemp,
      );

  int clearCacheCalls = 0;

  @override
  Future<int> clearCache() async {
    clearCacheCalls++;
    return 1024;
  }
}

class FakeBackupService implements BackupService {
  int exportCalls = 0;
  int importCalls = 0;
  String? lastImportContent;

  @override
  Future<String> exportToJson() async {
    exportCalls++;
    return '{"ok":true}';
  }

  @override
  Future<BackupImportResult> importFromJson(String jsonText) async {
    importCalls++;
    lastImportContent = jsonText;
    return const BackupImportResult(
      matchedBooks: 2,
      skippedBooks: 1,
      importedBookmarks: 5,
    );
  }

  @override
  Map<String, Object?> parse(String jsonText) => const {};
}

class FakeBackupFileGateway implements BackupFileGateway {
  String? savedFileName;
  String? savedContent;

  @override
  Future<bool> saveBackup(String fileName, String jsonContent) async {
    savedFileName = fileName;
    savedContent = jsonContent;
    return true;
  }

  @override
  Future<String?> pickBackup() async => '{"import":true}';
}
