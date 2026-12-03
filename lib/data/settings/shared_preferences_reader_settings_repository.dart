import 'package:mood/domain/entities/reader_settings.dart';
import 'package:mood/domain/repositories/reader_settings_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SharedPreferencesReaderSettingsRepository
    implements ReaderSettingsRepository {
  static const _fontSizeKey = 'reader.fontSize';
  static const _fontFamilyKey = 'reader.fontFamily';
  static const _themeKindKey = 'reader.themeKind';
  static const _lineHeightKey = 'reader.lineHeight';
  static const _readingModeKey = 'reader.readingMode';

  @override
  Future<ReaderSettings> load() async {
    final preferences = await SharedPreferences.getInstance();
    final fontSize = preferences.getDouble(_fontSizeKey);
    final fontFamilyValue = preferences.getString(_fontFamilyKey);
    final themeKindValue = preferences.getString(_themeKindKey);
    final lineHeightValue = preferences.getString(_lineHeightKey);
    final readingModeValue = preferences.getString(_readingModeKey);

    return ReaderSettings(
      fontSize: (fontSize ?? ReaderSettings.initial.fontSize).clamp(
        ReaderSettings.minFontSize,
        ReaderSettings.maxFontSize,
      ),
      fontFamily: fontFamilyValue == null
          ? ReaderSettings.initial.fontFamily
          : ReaderFontFamilyMapper.fromStorageValue(fontFamilyValue),
      themeKind: themeKindValue == null
          ? ReaderSettings.initial.themeKind
          : ReaderThemeKindMapper.fromStorageValue(themeKindValue),
      lineHeight: lineHeightValue == null
          ? ReaderSettings.initial.lineHeight
          : ReaderLineHeight.fromStorageValue(lineHeightValue),
      readingMode: readingModeValue == null
          ? ReaderSettings.initial.readingMode
          : ReaderReadingMode.fromStorageValue(readingModeValue),
    );
  }

  @override
  Future<void> save(ReaderSettings settings) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setDouble(_fontSizeKey, settings.fontSize);
    await preferences.setString(_fontFamilyKey, settings.fontFamily.name);
    await preferences.setString(_themeKindKey, settings.themeKind.name);
    await preferences.setString(_lineHeightKey, settings.lineHeight.name);
    await preferences.setString(_readingModeKey, settings.readingMode.name);
  }
}
