import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mood/data/reader/pdf_ocr_service.dart';

void main() {
  test('BMP encoder writes a valid bottom-up 24-bit image', () {
    // Two top-down pixels: red then blue.
    final pixels = Uint8List.fromList([
      0, 0, 255, 255,
      255, 0, 0, 255,
    ]);
    final bmp = encodeBmp24(pixels, width: 2, height: 1);

    expect(bmp[0], 0x42);
    expect(bmp[1], 0x4d);
    expect(bmp.length, 54 + 8); // 2 pixels * 3 bytes padded to 4 bytes
    expect(bmp.sublist(54, 60), [0, 0, 255, 255, 0, 0]);
  });
}
