import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String normalizedSource(String path) => File(path)
    .readAsStringSync()
    .replaceAll(String.fromCharCode(13) + String.fromCharCode(10), String.fromCharCode(10));

void main() {
  test('reader chrome stays an overlay and scroll mode has no side paging', () {
    final bridge = normalizedSource('assets/reader/reader_bridge.js');
    final readerScreen = normalizedSource(
      'lib/presentation/screens/reader/reader_screen.dart',
    );
    final pdfReaderScreen = normalizedSource(
      'lib/presentation/screens/reader/pdf_reader_screen.dart',
    );
    final sheets = normalizedSource(
      'lib/presentation/screens/reader/reader_sheets.dart',
    );

    expect(bridge, contains("renderer.setAttribute('margin', '28px')"));
    expect(bridge, contains("styleConfig.readingMode === 'scroll'"));
    expect(bridge, contains('Continuous scrolling has no page edge to turn'));
    expect(readerScreen, contains('resizeToAvoidBottomInset: false'));
    expect(pdfReaderScreen, contains('resizeToAvoidBottomInset: false'));
    expect(sheets, contains('MediaQuery.viewInsetsOf(context).bottom'));
  });

  test('continuous scrolling uses a real multi-section strip', () {
    final paginator = normalizedSource('assets/reader/foliate/paginator.js');
    final bridge = normalizedSource('assets/reader/reader_bridge.js');
    final sheets = normalizedSource(
      'lib/presentation/screens/reader/reader_sheets.dart',
    );
    final providers = normalizedSource(
      'lib/application/reader/reader_providers.dart',
    );

    expect(paginator, contains('#views = new Map()'));
    expect(paginator, contains('#loadingViews = new Map()'));
    expect(paginator, contains('#primaryIndex = -1'));
    expect(paginator, contains('this.size * 2'));
    expect(paginator, contains('#createContinuousView(index)'));
    expect(paginator, contains('insertBefore(view.element'));
    expect(paginator, contains('#onContinuousExpand(index)'));
    expect(
      paginator,
      contains('this.#setContinuousPosition(position + size - previous)'),
    );
    expect(paginator, contains('#releaseContinuousView(index)'));
    expect(paginator, contains('#scheduleContinuousScrollSync()'));
    expect(paginator, contains('#getContinuousVisibleRange()'));
    expect(
      paginator,
      contains('this.#fractionInContinuousSection(index)'),
    );
    expect(paginator, contains('moodRendered'));

    expect(paginator, isNot(contains('#userScrollSinceNav')));
    expect(paginator, isNot(contains('moodAttemptBoundaryChain')));
    expect(bridge, isNot(contains('moodSectionFadeIn')));
    expect(sheets, contains("Key('reader-reading-mode-scroll')"));
    expect(
      providers,
      isNot(contains('stored.copyWith(readingMode: ReaderReadingMode.pages)')),
    );
  });

  test('pdf pages are original bitmaps and reader chrome uses reading theme', () {
    final pdfEngine = normalizedSource('lib/data/reader/pdfrx_pdf_engine.dart');
    final readerScreen = normalizedSource(
      'lib/presentation/screens/reader/reader_screen.dart',
    );
    final pdfReaderScreen = normalizedSource(
      'lib/presentation/screens/reader/pdf_reader_screen.dart',
    );

    expect(pdfEngine, contains('pageImageColorFilter: null'));
    expect(pdfEngine, isNot(contains('PdfLayeredPageOverlay')));
    expect(pdfEngine, isNot(contains('BlendMode.clear')));
    expect(pdfEngine, isNot(contains('pdfium_dart')));
    // Reader themes are recolored in the spirit of the active application
    // theme, so both reader screens resolve tokens with the app theme id.
    expect(readerScreen, contains('appThemeId: appThemeId'));
    expect(pdfReaderScreen, contains('appThemeId: appThemeId'));
    expect(readerScreen, contains('appThemeControllerProvider'));
    expect(pdfReaderScreen, contains('appThemeControllerProvider'));
  });

  test('theme screen contains future launcher icon selection infrastructure', () {
    final settings = normalizedSource(
      'lib/presentation/screens/settings/settings_screens.dart',
    );
    final catalog = normalizedSource('lib/presentation/theme/app_icon_catalog.dart');
    final splash = normalizedSource('lib/presentation/bootstrap/mood_launch_splash.dart');

    expect(settings, contains('settingsThemesIconSection'));
    expect(settings, contains('MoodAppIconCatalog.definitions'));
    expect(settings, contains('setIconId(definition.id)'));
    expect(catalog, contains('assetPath'));
    expect(splash, contains('_SplashPalette.fromMoodTokens'));
  });
}
