import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:charset/charset.dart';

/// Target payload size for one generated XHTML chapter. Keeping sections in
/// the 50-100 KB range makes foliate pagination and search responsive even for
/// multi-megabyte plain-text books.
const txtChapterTargetBytes = 80 * 1024;

class TxtConversionException implements Exception {
  const TxtConversionException(this.message);

  final String message;

  @override
  String toString() => 'TxtConversionException: $message';
}

class TxtConversionRequest {
  const TxtConversionRequest({
    required this.inputPath,
    required this.outputPath,
    required this.title,
  });

  final String inputPath;
  final String outputPath;
  final String title;
}

class TxtConversionResult {
  const TxtConversionResult({
    required this.outputPath,
    required this.chapterCount,
    required this.paragraphCount,
    required this.encoding,
  });

  final String outputPath;
  final int chapterCount;
  final int paragraphCount;
  final String encoding;
}

class TxtDocumentAnalysis {
  const TxtDocumentAnalysis({
    required this.text,
    required this.encoding,
    required this.paragraphs,
    required this.chapterCount,
  });

  final String text;
  final String encoding;
  final List<String> paragraphs;
  final int chapterCount;
}

Future<TxtConversionResult> convertTxtToEpub(TxtConversionRequest request) {
  return Future(() => _convert(request));
}

TxtConversionResult _convert(TxtConversionRequest request) {
  try {
    final bytes = File(request.inputPath).readAsBytesSync();
    final analysis = analyzeTxtBytes(bytes);
    final zipBytes = buildTxtEpub(
      paragraphs: analysis.paragraphs,
      title: request.title.trim().isEmpty ? 'Книга' : request.title.trim(),
    );
    final output = File(request.outputPath);
    output.parent.createSync(recursive: true);
    output.writeAsBytesSync(zipBytes, flush: true);
    return TxtConversionResult(
      outputPath: request.outputPath,
      chapterCount: analysis.chapterCount,
      paragraphCount: analysis.paragraphs.length,
      encoding: analysis.encoding,
    );
  } on TxtConversionException {
    rethrow;
  } catch (error) {
    throw TxtConversionException('Conversion failed: $error');
  }
}

TxtDocumentAnalysis analyzeTxtBytes(List<int> bytes) {
  final decoded = decodeTxtBytes(bytes);
  final paragraphs = splitTxtParagraphs(decoded.text);
  if (paragraphs.isEmpty) {
    throw const TxtConversionException('No readable text found');
  }
  return TxtDocumentAnalysis(
    text: decoded.text,
    encoding: decoded.encoding,
    paragraphs: paragraphs,
    chapterCount: splitTxtChapters(paragraphs).length,
  );
}

class TxtDecodedText {
  const TxtDecodedText(this.text, this.encoding);

  final String text;
  final String encoding;
}

/// Decodes plain text with the encodings seen in Russian-language TXT files.
///
/// UTF-8 is tried first because it is the modern default. Legacy Cyrillic
/// files are then decoded as windows-1251; BOM-marked UTF-16 is recognized
/// before both. The validation is intentionally cheap: control-character and
/// replacement-character density catches binary data and wrong single-byte
/// decoding without running a language model in the import isolate.
TxtDecodedText decodeTxtBytes(List<int> bytes) {
  if (bytes.isEmpty) {
    throw const TxtConversionException('Text file is empty');
  }

  String? text;
  var encoding = 'utf-8';
  if (bytes.length >= 3 &&
      bytes[0] == 0xEF &&
      bytes[1] == 0xBB &&
      bytes[2] == 0xBF) {
    try {
      text = utf8.decode(bytes.sublist(3));
    } on FormatException {
      text = null;
    }
    encoding = 'utf-8-bom';
  } else if (bytes.length >= 2 &&
      ((bytes[0] == 0xFF && bytes[1] == 0xFE) ||
          (bytes[0] == 0xFE && bytes[1] == 0xFF))) {
    text = utf16.decode(bytes);
    encoding = 'utf-16';
  } else {
    try {
      text = utf8.decode(bytes);
    } on FormatException {
      text = null;
    }
  }

  if (text == null || !_looksLikeReadableText(text)) {
    // Russian-language TXT files in the wild still appear in both legacy
    // Cyrillic encodings. Do not merely try windows-1251: CP866 bytes often
    // remain technically "readable" under it while turning the prose into
    // pseudoglyphs. Decode both candidates and choose the one that looks most
    // like ordinary Russian text.
    final candidates = <(String, String, double)>[];
    for (final (codec, name) in [
      (windows1251, 'windows-1251'),
      (cp866, 'cp866'),
    ]) {
      try {
        final decoded = codec.decode(bytes);
        if (_looksLikeReadableText(decoded)) {
          candidates.add((decoded, name, _legacyCyrillicTextScore(decoded)));
        }
      } catch (_) {
        // Try the next legacy candidate.
      }
    }
    if (candidates.isNotEmpty) {
      candidates.sort((a, b) => b.$3.compareTo(a.$3));
      final best = candidates.first;
      text = best.$1;
      encoding = best.$2;
    }
  }

  if (text == null || !_looksLikeReadableText(text)) {
    throw const TxtConversionException('Unable to detect text encoding');
  }
  return TxtDecodedText(text, encoding);
}

/// Heuristic used only to choose between legacy Cyrillic byte encodings.
/// Correctly decoded prose consists mostly of Russian letters; incorrectly
/// decoded text is dominated by rare Cyrillic compatibility letters, box
/// drawing, mathematical symbols and Latin-1 punctuation.
double _legacyCyrillicTextScore(String text) {
  var score = 0.0;
  for (final rune in text.runes) {
    if ((rune >= 0x0410 && rune <= 0x044F) ||
        rune == 0x0401 ||
        rune == 0x0451) {
      // Russian alphabet, including Ё/ё.
      score += 3;
    } else if (rune >= 0x0400 && rune <= 0x052F) {
      // Ukrainian/Belarusian letters can be valid, but a text consisting
      // mostly of them is characteristic of a wrong legacy decoding.
      score += 0.5;
    } else if (rune == 0xFFFD) {
      score -= 10;
    } else if (rune >= 0x2500 && rune <= 0x259F) {
      // CP866 frame/box glyphs are a strong wrong-decoding signal in prose.
      score -= 4;
    } else if (rune >= 0x2200 && rune <= 0x22FF) {
      score -= 3;
    } else if (rune == 0x00A0) {
      score -= 0.5;
    } else if (rune >= 0x00A1 && rune <= 0x00BF) {
      const allowed = {'«', '»', '°', '±'};
      if (!allowed.contains(String.fromCharCode(rune))) {
        score -= 2;
      }
    }
  }
  return score;
}

bool _looksLikeReadableText(String text) {
  if (text.trim().isEmpty) {
    return false;
  }
  var controls = 0;
  var replacements = 0;
  for (final rune in text.runes) {
    if (rune == 0xFFFD) {
      replacements++;
    }
    if (rune < 0x20 && rune != 0x09 && rune != 0x0A && rune != 0x0D) {
      controls++;
    }
  }
  final length = text.length;
  return controls <= length * 0.005 && replacements <= length * 0.005;
}

/// Splits plain text into paragraphs.
///
/// Blank lines are unconditional paragraph boundaries. Inside such a block,
/// short or independently punctuated lines stay separate (useful for notes and
/// poetry), while consistently hard-wrapped prose lines are joined with spaces
/// so the generated EPUB does not render every 70-character wrap as a new
/// paragraph.
List<String> splitTxtParagraphs(String input) {
  final normalized = input
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .replaceAll('\u2028', '\n')
      .replaceAll('\u2029', '\n');
  final paragraphs = <String>[];
  for (final block in normalized.split(RegExp(r'\n[ \t]*\n+'))) {
    final lines = block
        .split('\n')
        .map((line) => line.replaceAll(RegExp(r'[ \t]+'), ' ').trim())
        .where((line) => line.isNotEmpty)
        .toList();
    if (lines.isEmpty) {
      continue;
    }
    if (lines.length == 1) {
      paragraphs.add(lines.single);
      continue;
    }
    if (_looksHardWrapped(lines)) {
      paragraphs.add(lines.join(' '));
    } else {
      paragraphs.addAll(lines);
    }
  }
  return paragraphs;
}

bool _looksHardWrapped(List<String> lines) {
  if (lines.length < 3) {
    return false;
  }
  var continuationPairs = 0;
  for (var index = 0; index < lines.length - 1; index++) {
    if (!_endsWithTerminalPunctuation(lines[index]) &&
        _startsWithLowercaseLetter(lines[index + 1])) {
      continuationPairs++;
    }
  }
  final averageLength =
      lines.fold<int>(0, (sum, line) => sum + line.length) / lines.length;
  return averageLength >= 35 && continuationPairs >= (lines.length - 1) * 0.45;
}

bool _endsWithTerminalPunctuation(String line) {
  return RegExp(r'[.!?…:;\]}»”]+\s*$').hasMatch(line);
}

bool _startsWithLowercaseLetter(String line) {
  final trimmed = line.trimLeft();
  if (trimmed.isEmpty) {
    return false;
  }
  final first = String.fromCharCode(trimmed.runes.first);
  return first.toLowerCase() == first && first.toUpperCase() != first;
}

List<List<String>> splitTxtChapters(List<String> paragraphs) {
  final chapters = <List<String>>[];
  var current = <String>[];
  var currentBytes = 0;
  for (final paragraph in paragraphs) {
    final paragraphBytes = utf8.encode(_paragraphHtml(paragraph)).length;
    if (current.isNotEmpty &&
        currentBytes + paragraphBytes > txtChapterTargetBytes) {
      chapters.add(current);
      current = <String>[];
      currentBytes = 0;
    }
    current.add(paragraph);
    currentBytes += paragraphBytes;
  }
  if (current.isNotEmpty) {
    chapters.add(current);
  }
  return chapters;
}

List<int> buildTxtEpub({
  required List<String> paragraphs,
  required String title,
}) {
  final chapters = splitTxtChapters(paragraphs);
  if (chapters.isEmpty) {
    throw const TxtConversionException('No readable text found');
  }

  final archive = Archive();
  void addFile(String name, List<int> bytes, {bool compress = true}) {
    final file = ArchiveFile(name, bytes.length, bytes);
    if (!compress) {
      file.compression = CompressionType.none;
    }
    archive.addFile(file);
  }

  addFile('mimetype', ascii.encode('application/epub+zip'), compress: false);
  addFile(
    'META-INF/container.xml',
    utf8.encode(
      '<?xml version="1.0" encoding="UTF-8"?>'
      '<container version="1.0" xmlns="urn:oasis:names:tc:opendocument:xmlns:container">'
      '<rootfiles><rootfile full-path="OEBPS/content.opf" '
      'media-type="application/oebps-package+xml"/></rootfiles></container>',
    ),
  );

  final manifestItems = StringBuffer();
  final spineItems = StringBuffer();
  final navPoints = StringBuffer();
  for (final (index, chapter) in chapters.indexed) {
    final fileName = 'chapter$index.xhtml';
    manifestItems.write(
      '<item id="ch$index" href="$fileName" media-type="application/xhtml+xml"/>',
    );
    spineItems.write('<itemref idref="ch$index"/>');
    navPoints.write('<li><a href="$fileName">Глава ${index + 1}</a></li>');
    addFile(
      'OEBPS/$fileName',
      utf8.encode(
        _xhtmlDocument(title: title, body: chapter.map(_paragraphHtml).join()),
      ),
    );
  }

  final language = _predominantLanguage(paragraphs.join(' '));
  final escapedTitle = escapeTxtXml(title);
  final opf =
      '<?xml version="1.0" encoding="UTF-8"?>'
      '<package xmlns="http://www.idpf.org/2007/opf" version="3.0" '
      'unique-identifier="bookid">'
      '<metadata xmlns:dc="http://purl.org/dc/elements/1.1/">'
      '<dc:identifier id="bookid">mood-txt-converted</dc:identifier>'
      '<dc:title>$escapedTitle</dc:title>'
      '<dc:language>$language</dc:language>'
      '<meta property="dcterms:modified">2024-01-01T00:00:00Z</meta>'
      '</metadata>'
      '<manifest>'
      '<item id="nav" href="nav.xhtml" media-type="application/xhtml+xml" properties="nav"/>'
      '$manifestItems'
      '</manifest>'
      '<spine>$spineItems</spine>'
      '</package>';
  addFile('OEBPS/content.opf', utf8.encode(opf));

  final nav = _xhtmlDocument(
    title: 'Оглавление',
    body:
        '<nav epub:type="toc" xmlns:epub="http://www.idpf.org/2007/ops">'
        '<ol>$navPoints</ol></nav>',
  );
  addFile('OEBPS/nav.xhtml', utf8.encode(nav));

  return ZipEncoder().encode(archive);
}

String _paragraphHtml(String paragraph) {
  return '<p>${escapeTxtXml(paragraph)}</p>';
}

String escapeTxtXml(String input) {
  return input
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');
}

String _predominantLanguage(String text) {
  var letters = 0;
  var cyrillic = 0;
  for (final rune in text.runes) {
    final char = String.fromCharCode(rune);
    if (char.toLowerCase() != char.toUpperCase()) {
      letters++;
      if ((rune >= 0x0400 && rune <= 0x04FF) ||
          (rune >= 0x0500 && rune <= 0x052F)) {
        cyrillic++;
      }
    }
  }
  return letters > 0 && cyrillic / letters >= 0.2 ? 'ru' : 'en';
}

String _xhtmlDocument({required String title, required String body}) {
  return '<?xml version="1.0" encoding="UTF-8"?>'
      '<!DOCTYPE html>'
      '<html xmlns="http://www.w3.org/1999/xhtml" xml:lang="ru" lang="ru">'
      '<head><meta charset="utf-8"/><title>${escapeTxtXml(title)}</title></head>'
      '<body>$body</body></html>';
}
