import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('EPUB reader keeps stale CFI navigation non-fatal', () {
    // The reader bridge runs in a WebView DOM, so its range-resolution
    // behavior cannot be constructed directly in VM widget tests. These
    // source-level invariants pin the fallback paths that prevent a stale
    // persisted epubcfi from turning the initial open or a bookmark/search
    // jump into the fatal reader error screen.
    final paginator = File('assets/reader/foliate/paginator.js')
        .readAsStringSync();
    final view = File('assets/reader/foliate/view.js').readAsStringSync();
    final bridge = File('assets/reader/reader_bridge.js').readAsStringSync();

    expect(paginator, contains('anchor(this.#view.document)'));
    expect(
      paginator,
      contains('Could not resolve navigation anchor; using section start'),
    );
    expect(paginator, contains('await this.scrollToAnchor(0, select)'));

    expect(view, contains('const restored = await this.goTo(lastLocation)'));
    expect(view, contains('opening text start'));
    expect(view, contains('const getValidRange = (anchor, doc)'));

    expect(bridge, contains('const goToCfiSafely = async cfi =>'));
    expect(bridge, contains('goToCfi(cfi) { return goToCfiSafely(cfi) }'));
    expect(bridge, contains('await goToCfiSafely(cfi)'));
  });
}
