import 'package:flutter_test/flutter_test.dart';
import 'package:mood/data/settings/shared_preferences_reader_settings_repository.dart';
import 'package:mood/domain/entities/reader_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('returns initial settings when nothing is stored', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final repository = SharedPreferencesReaderSettingsRepository();

    final settings = await repository.load();

    expect(settings, ReaderSettings.initial);
    expect(settings.fontSize, 18);
    expect(settings.fontFamily, ReaderFontFamily.literata);
    expect(settings.themeKind, ReaderThemeKind.light);
    expect(settings.lineHeight, ReaderLineHeight.normal);
    expect(settings.readingMode, ReaderReadingMode.pages);
  });

  test('persists and restores all settings', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final repository = SharedPreferencesReaderSettingsRepository();

    const stored = ReaderSettings(
      fontSize: 22,
      fontFamily: ReaderFontFamily.inter,
      themeKind: ReaderThemeKind.sepia,
      lineHeight: ReaderLineHeight.loose,
      readingMode: ReaderReadingMode.scroll,
    );
    await repository.save(stored);

    final restored = await repository.load();
    expect(restored, stored);
    expect(restored.lineHeight.value, 1.95);
  });

  test('clamps font size into the allowed range', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'reader.fontSize': 40.0,
    });
    final repository = SharedPreferencesReaderSettingsRepository();

    final settings = await repository.load();

    expect(settings.fontSize, ReaderSettings.maxFontSize);
  });

  test('falls back to defaults for unknown stored values', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'reader.fontFamily': 'handwritten',
      'reader.themeKind': 'neon',
      'reader.lineHeight': 'huge',
      'reader.readingMode': 'diagonal',
    });
    final repository = SharedPreferencesReaderSettingsRepository();

    final settings = await repository.load();

    expect(settings.fontFamily, ReaderFontFamily.literata);
    expect(settings.themeKind, ReaderThemeKind.light);
    expect(settings.lineHeight, ReaderLineHeight.normal);
    expect(settings.readingMode, ReaderReadingMode.pages);
  });
}
