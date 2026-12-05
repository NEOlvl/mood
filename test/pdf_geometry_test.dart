import 'package:flutter_test/flutter_test.dart';
import 'package:mood/data/reader/pdf_geometry.dart';
import 'package:pdfrx/pdfrx.dart';

void main() {
  test('PDF rect normalization uses top-left overlay coordinates', () {
    final rect = pdfRectToNormalizedRect(
      const PdfRect(60, 700, 300, 688),
      pageWidth: 600,
      pageHeight: 800,
    );

    expect(rect, isNotNull);
    expect(rect!.x, closeTo(0.1, 0.0001));
    expect(rect.y, closeTo(0.125, 0.0001));
    expect(rect.width, closeTo(0.4, 0.0001));
    expect(rect.height, closeTo(0.015, 0.0001));
  });

  test('range rects merge glyphs into lines instead of splitting them', () {
    const topLineTop = 700.0;
    const topLineBottom = 688.0;
    const secondLineTop = 670.0;
    const secondLineBottom = 658.0;
    final charRects = <PdfRect>[
      for (var index = 0; index < 5; index++)
        PdfRect(60 + index * 10, topLineTop, 70 + index * 10, topLineBottom),
      const PdfRect(110, topLineTop, 110, topLineBottom),
      for (var index = 0; index < 6; index++)
        PdfRect(
          60 + index * 10,
          secondLineTop,
          70 + index * 10,
          secondLineBottom,
        ),
    ];
    final fragments = <PdfPageTextFragment>[];
    final pageText = PdfPageText(
      pageNumber: 1,
      fullText: 'first\nsecond',
      charRects: charRects,
      fragments: fragments,
    );
    fragments.addAll([
      PdfPageTextFragment(
        pageText: pageText,
        index: 0,
        length: 6,
        bounds: charRects.sublist(0, 6).boundingRect(),
        charRects: charRects.sublist(0, 6),
        direction: PdfTextDirection.ltr,
      ),
      PdfPageTextFragment(
        pageText: pageText,
        index: 6,
        length: 6,
        bounds: charRects.sublist(6).boundingRect(),
        charRects: charRects.sublist(6),
        direction: PdfTextDirection.ltr,
      ),
    ]);

    final rects = pdfRangeToNormalizedRects(
      PdfPageTextRange(pageText: pageText, start: 0, end: 12),
      pageWidth: 600,
      pageHeight: 800,
    );

    expect(rects, hasLength(2));
    expect(rects[0].y, closeTo(0.125, 0.0001));
    expect(rects[0].width, closeTo(50 / 600, 0.0001));
    expect(rects[0].height, closeTo(0.015, 0.0001));
    expect(rects[1].y, closeTo(0.1625, 0.0001));
    expect(rects[1].width, closeTo(60 / 600, 0.0001));
  });

  test('search normalization removes CR and LF control characters', () {
    expect(
      normalizePdfSearchText('one\r\ntwo\rthree\nfour'),
      'one two three four',
    );
  });

  test('search normalization maps indexes back across CRLF', () {
    final normalized = normalizePdfSearchTextDetailed('one\r\ntwo');

    expect(normalized.text, 'one two');
    expect(normalized.sourceStart(4), 5);
    expect(normalized.sourceEnd(7), 8);
  });
}
