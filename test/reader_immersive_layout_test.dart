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

  test('continuous scrolling continues past bottom images into next section', () {
    final paginator = normalizedSource('assets/reader/foliate/paginator.js');

    // Fractional scaled images can leave the theoretical end a few pixels
    // beyond the last reachable scroll offset. Boundary checks must use the
    // container's own clamped scroll geometry (scrollHeight/clientHeight):
    // comparing against fractional rect math deadlocks those chapters, because
    // the chain fires next() while scrollNext keeps trying to scroll to an
    // unreachable position instead of navigating.
    expect(paginator, contains('get maxReachableStart()'));
    expect(paginator, contains('reachedScrolledEnd('));
    expect(paginator, contains('reachedScrolledStart('));
    // The scroll-settle chain and the deliberate upward drag at the boundary
    // both load the next linear section.
    expect(paginator, contains('drag > 32'));
    expect(paginator, contains('state.boundaryNavigated = true'));
    expect(paginator, contains('this.next()'));
    // Chaining must be armed by genuine user scroll gestures rather than the
    // old one-shot justAnchored swallow, which ate the first scroll settle
    // after every chained navigation and stranded the reader at section
    // boundaries in short-chaptered books.
    expect(paginator, contains('#userScrollSinceNav'));
    expect(paginator, isNot(contains('justAnchored')));
    // scrollNext/scrollPrev must treat the reachable boundary as the end so
    // turnPage navigates instead of scrolling toward an unreachable offset.
    expect(paginator, isNot(contains('this.viewSize - this.end > 2')));
    expect(paginator, isNot(contains('this.viewSize - this.end <= 12')));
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
