# Reader continuous-scroll regression script

Manual QA pass for the continuous scroll mode ("Прокрутка"). Run it after any
change to `assets/reader/foliate/paginator.js`, `assets/reader/reader_bridge.js`
or the reader engine. Automated coverage is intentionally deferred: the failure
modes are dynamic interactions (async section loading, resize observers, trim
races) that pure unit tests cannot reproduce, and emulator-in-CI infrastructure
is not yet in place. See `docs/agent-improvement/feedback-log.md`.

Fixture: `30130-bratstvo-kolca.epub` or any EPUB over ~2 MB with mixed short
and long chapters (cover/copyright pages plus large chapter bodies).

## Thrashing/stall regression (fixed 2026-12)

1. Import the fixture, open it, switch reading mode to "Прокрутка".
2. The first pages (cover, title, copyright) must scroll immediately. The
   strip must grow while scrolling; scrolling must not stop at the end of the
   first screen.
3. Fling forward ~100 times. Scrolling must cross chapter boundaries —
   including very short chapters — without stalling. A stall that requires
   flinging backwards or changing chapter to escape is a failure.
4. Fling backwards across the same boundaries; symmetric behavior is expected.
5. With WebView debugging enabled (debug build), the log must not show the
   same section being created/revoked repeatedly (the original bug recreated
   one section 226 times, roughly 10 times per second).

## Position stability on style changes (fixed 2026-12)

1. Mid-chapter, open reader settings and change the font size up and down.
   The same line must stay at the top of the viewport, give or take a line.
2. Switch the reading theme (light/sepia/dark). Position must not move at
   all: theme changes do not relayout.
3. Change the font family. Same expectation as font size.
4. Repeat near a chapter boundary (last/first screen of a chapter); the
   anchor may live in the adjacent section there, which was the original
   cross-section anchoring bug.

## Selection and bookmarks in scroll mode (verified 2026-12)

1. Long-press-drag a word: the native-looking highlight uses the theme
   selection color and the "В закладки" pill appears just above the selection.
2. Tap the pill: the bookmark editor opens with the quoted text.
3. Save with the default color: the quote keeps a persistent highlight.
4. Scroll several screens away and back: the highlight persists.
5. Open the bookmarks sheet, tap the bookmark: the reader jumps back to the
   quote and the highlight is visible.
