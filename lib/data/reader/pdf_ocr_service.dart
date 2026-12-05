import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:tesseract_ocr/ocr_engine_config.dart';
import 'package:tesseract_ocr/tesseract_ocr.dart';

/// OCR fallback for PDF pages that do not contain a real text layer.
///
/// The scan itself is never repainted. OCR is used only as an analysis/search
/// layer; page text is cached on disk because recognition is expensive.
class PdfOcrService {
  final _memoryCache = <String, String>{};

  static bool get isSupported =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  Future<String?> extractText({
    required PdfPage page,
    required String documentPath,
  }) async {
    if (!isSupported) {
      return null;
    }
    final key = await _cacheKey(documentPath, page.pageNumber);
    final memoryHit = _memoryCache[key];
    if (memoryHit != null) {
      return memoryHit;
    }

    final cacheDir = Directory(
      '${(await getTemporaryDirectory()).path}/pdf_ocr',
    );
    await cacheDir.create(recursive: true);
    final textFile = File('${cacheDir.path}/$key.txt');
    if (await textFile.exists()) {
      final cached = await textFile.readAsString();
      _memoryCache[key] = cached;
      return cached;
    }

    final aspect = page.width > 0 && page.height > 0
        ? page.width / page.height
        : 0.707;
    const longSide = 1400;
    final width = aspect >= 1 ? longSide : (longSide * aspect).round();
    final height = aspect >= 1 ? (longSide / aspect).round() : longSide;
    final image = await page.render(
      width: width,
      height: height,
      fullWidth: width.toDouble(),
      fullHeight: height.toDouble(),
      backgroundColor: 0xffffffff,
      flags: PdfPageRenderFlags.grayscale,
      priority: PdfPageRenderPriority.low,
    );
    if (image == null) {
      return null;
    }

    final imageFile = File('${cacheDir.path}/$key.bmp');
    try {
      await imageFile.writeAsBytes(
        encodeBmp24(image.pixels, width: image.width, height: image.height),
        flush: true,
      );
      final text = await TesseractOcr.extractText(
        imageFile.path,
        config: const OCRConfig(
          language: 'rus+eng',
          engine: OCREngine.tesseract,
          options: {
            TesseractConfig.pageSegMode: PageSegmentationMode.auto,
            TesseractConfig.preserveInterwordSpaces: '1',
          },
        ),
      );
      final normalized = text.replaceAll('\r\n', '\n').trim();
      _memoryCache[key] = normalized;
      await textFile.writeAsString(normalized, flush: true);
      return normalized;
    } finally {
      image.dispose();
      if (await imageFile.exists()) {
        await imageFile.delete();
      }
    }
  }

  Future<String> _cacheKey(String documentPath, int pageNumber) async {
    final file = File(documentPath);
    final stat = await file.stat();
    final digest = sha256.convert(
      utf8.encode(
        '$documentPath:${stat.size}:${stat.modified.toUtc().toIso8601String()}:$pageNumber',
      ),
    );
    return digest.toString().substring(0, 32);
  }
}

/// Encode top-left-row-order BGRA pixels as a conventional bottom-up 24-bit BMP.
/// Tesseract only needs luminance, so dropping alpha keeps the format small and
/// maximally compatible with the Android image decoders used by OCR plugins.
Uint8List encodeBmp24(
  Uint8List bgraPixels, {
  required int width,
  required int height,
}) {
  final rowStride = (width * 3 + 3) & ~3;
  final pixelBytes = rowStride * height;
  final fileSize = 54 + pixelBytes;
  final output = Uint8List(fileSize);
  final data = ByteData.view(output.buffer);

  output[0] = 0x42; // B
  output[1] = 0x4d; // M
  data.setUint32(2, fileSize, Endian.little);
  data.setUint32(10, 54, Endian.little);
  data.setUint32(14, 40, Endian.little);
  data.setInt32(18, width, Endian.little);
  data.setInt32(22, height, Endian.little);
  data.setUint16(26, 1, Endian.little);
  data.setUint16(28, 24, Endian.little);
  data.setUint32(34, pixelBytes, Endian.little);

  for (var y = 0; y < height; y++) {
    final sourceY = height - y - 1;
    var target = 54 + y * rowStride;
    var source = sourceY * width * 4;
    for (var x = 0; x < width; x++) {
      output[target++] = bgraPixels[source++];
      output[target++] = bgraPixels[source++];
      output[target++] = bgraPixels[source++];
      source++; // alpha
    }
  }
  return output;
}
