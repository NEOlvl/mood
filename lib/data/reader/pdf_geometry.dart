import 'dart:ui' show Rect;

import 'package:mood/application/reader/pdf_location.dart';
import 'package:pdfrx/pdfrx.dart';

class PdfNormalizedText {
  const PdfNormalizedText(this.text, this.sourceIndexes);

  final String text;
  final List<int> sourceIndexes;

  int sourceStart(int normalizedStart) => sourceIndexes[normalizedStart];

  int sourceEnd(int normalizedEnd) {
    if (normalizedEnd <= 0 || normalizedEnd > sourceIndexes.length) {
      return normalizedEnd.clamp(0, sourceIndexes.length);
    }
    return sourceIndexes[normalizedEnd - 1] + 1;
  }
}

PdfNormalizedText normalizePdfSearchTextDetailed(String text) {
  final normalized = StringBuffer();
  final sourceIndexes = <int>[];
  var index = 0;
  while (index < text.length) {
    final unit = text.codeUnitAt(index);
    if (unit == 13 || unit == 10) {
      normalized.write(' ');
      sourceIndexes.add(index);
      if (unit == 13 &&
          index + 1 < text.length &&
          text.codeUnitAt(index + 1) == 10) {
        index += 2;
      } else {
        index++;
      }
    } else {
      normalized.writeCharCode(unit);
      sourceIndexes.add(index);
      index++;
    }
  }
  return PdfNormalizedText(normalized.toString(), sourceIndexes);
}

String normalizePdfSearchText(String text) {
  return normalizePdfSearchTextDetailed(text).text;
}

PdfNormRect? pdfRectToNormalizedRect(
  PdfRect rect, {
  required double pageWidth,
  required double pageHeight,
  int rotation = 0,
}) {
  if (pageWidth <= 0 || pageHeight <= 0 || rect.isEmpty) {
    return null;
  }
  final flutterRect = pdfRectToFlutterRect(
    rect,
    pageWidth: pageWidth,
    pageHeight: pageHeight,
    rotation: rotation,
  );
  final left = flutterRect.left.clamp(0.0, pageWidth).toDouble();
  final top = flutterRect.top.clamp(0.0, pageHeight).toDouble();
  final right = flutterRect.right.clamp(0.0, pageWidth).toDouble();
  final bottom = flutterRect.bottom.clamp(0.0, pageHeight).toDouble();
  if (right <= left || bottom <= top) {
    return null;
  }
  return PdfNormRect(
    x: left / pageWidth,
    y: top / pageHeight,
    width: (right - left) / pageWidth,
    height: (bottom - top) / pageHeight,
  );
}

Rect pdfRectToFlutterRect(
  PdfRect rect, {
  required double pageWidth,
  required double pageHeight,
  int rotation = 0,
}) {
  final rotated = _rotatePdfRect(
    rect,
    rotation & 3,
    pageWidth: pageWidth,
    pageHeight: pageHeight,
  );
  return Rect.fromLTRB(
    rotated.left,
    pageHeight - rotated.top,
    rotated.right,
    pageHeight - rotated.bottom,
  );
}

PdfRect _rotatePdfRect(
  PdfRect rect,
  int rotation, {
  required double pageWidth,
  required double pageHeight,
}) {
  final swap = (rotation & 1) == 1;
  final width = swap ? pageHeight : pageWidth;
  final height = swap ? pageWidth : pageHeight;
  return switch (rotation & 3) {
    0 => rect,
    1 => PdfRect(rect.bottom, width - rect.left, rect.top, width - rect.right),
    2 => PdfRect(
      width - rect.right,
      height - rect.bottom,
      width - rect.left,
      height - rect.top,
    ),
    3 => PdfRect(
      height - rect.top,
      rect.right,
      height - rect.bottom,
      rect.left,
    ),
    _ => rect,
  };
}

List<PdfNormRect> pdfRangeToNormalizedRects(
  PdfPageTextRange range, {
  required double pageWidth,
  required double pageHeight,
  int rotation = 0,
}) {
  final charRects = range.pageText.charRects;
  final fullText = range.pageText.fullText;
  final start = range.start.clamp(0, charRects.length);
  final end = range.end.clamp(start, charRects.length);
  if (end <= start) {
    return const [];
  }

  final lines = <PdfRect>[];
  PdfRect? current;
  double? currentCenterY;

  void flush() {
    final line = current;
    if (line != null && line.isNotEmpty) {
      lines.add(line);
    }
    current = null;
    currentCenterY = null;
  }

  for (var index = start; index < end; index++) {
    final character = index < fullText.length ? fullText[index] : '';
    if (character == '\n' || character == '\r') {
      flush();
      continue;
    }
    final rect = charRects[index];
    if (rect.isEmpty) {
      continue;
    }
    final centerY = rect.center.y;
    final activeCenterY = currentCenterY;
    final lineBreak =
        current != null &&
        activeCenterY != null &&
        (centerY - activeCenterY).abs() > 2;
    if (lineBreak) {
      flush();
    }
    current = current?.merge(rect) ?? rect;
    currentCenterY ??= centerY;
  }
  flush();

  final normalizedLines = <PdfNormRect>[];
  for (final line in lines) {
    final normalized = pdfRectToNormalizedRect(
      line,
      pageWidth: pageWidth,
      pageHeight: pageHeight,
      rotation: rotation,
    );
    if (normalized != null) {
      normalizedLines.add(normalized);
    }
  }
  return normalizedLines;
}
