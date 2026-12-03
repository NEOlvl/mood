enum ReaderThemeKind { light, sepia, dark }

enum ReaderFontFamily { literata, inter, system }

enum ReaderLineHeight {
  tight(1.45),
  normal(1.7),
  loose(1.95);

  const ReaderLineHeight(this.value);

  final double value;

  static ReaderLineHeight fromStorageValue(String value) {
    return ReaderLineHeight.values.firstWhere(
      (height) => height.name == value,
      orElse: () => ReaderLineHeight.normal,
    );
  }
}

enum ReaderReadingMode {
  pages,
  scroll;

  static ReaderReadingMode fromStorageValue(String value) {
    return ReaderReadingMode.values.firstWhere(
      (mode) => mode.name == value,
      orElse: () => ReaderReadingMode.pages,
    );
  }
}

extension ReaderThemeKindMapper on ReaderThemeKind {
  static ReaderThemeKind fromStorageValue(String value) {
    return ReaderThemeKind.values.firstWhere(
      (kind) => kind.name == value,
      orElse: () => ReaderThemeKind.light,
    );
  }
}

extension ReaderFontFamilyMapper on ReaderFontFamily {
  static ReaderFontFamily fromStorageValue(String value) {
    return ReaderFontFamily.values.firstWhere(
      (family) => family.name == value,
      orElse: () => ReaderFontFamily.literata,
    );
  }
}

class ReaderSettings {
  const ReaderSettings({
    required this.fontSize,
    required this.fontFamily,
    required this.themeKind,
    required this.lineHeight,
    required this.readingMode,
  });

  static const minFontSize = 14.0;
  static const maxFontSize = 26.0;

  static const initial = ReaderSettings(
    fontSize: 18,
    fontFamily: ReaderFontFamily.literata,
    themeKind: ReaderThemeKind.light,
    lineHeight: ReaderLineHeight.normal,
    readingMode: ReaderReadingMode.pages,
  );

  final double fontSize;
  final ReaderFontFamily fontFamily;
  final ReaderThemeKind themeKind;
  final ReaderLineHeight lineHeight;
  final ReaderReadingMode readingMode;

  ReaderSettings copyWith({
    double? fontSize,
    ReaderFontFamily? fontFamily,
    ReaderThemeKind? themeKind,
    ReaderLineHeight? lineHeight,
    ReaderReadingMode? readingMode,
  }) {
    return ReaderSettings(
      fontSize: fontSize ?? this.fontSize,
      fontFamily: fontFamily ?? this.fontFamily,
      themeKind: themeKind ?? this.themeKind,
      lineHeight: lineHeight ?? this.lineHeight,
      readingMode: readingMode ?? this.readingMode,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is ReaderSettings &&
            other.fontSize == fontSize &&
            other.fontFamily == fontFamily &&
            other.themeKind == themeKind &&
            other.lineHeight == lineHeight &&
            other.readingMode == readingMode;
  }

  @override
  int get hashCode =>
      Object.hash(fontSize, fontFamily, themeKind, lineHeight, readingMode);
}
