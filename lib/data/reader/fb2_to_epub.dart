import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:mood/data/xml/xml_bytes_decoder.dart';
import 'package:path/path.dart' as p;
import 'package:xml/xml.dart';

class Fb2ConversionException implements Exception {
  const Fb2ConversionException(this.message);

  final String message;

  @override
  String toString() => 'Fb2ConversionException: $message';
}

class Fb2ConversionRequest {
  const Fb2ConversionRequest({
    required this.inputPath,
    required this.outputPath,
  });

  final String inputPath;
  final String outputPath;
}

class Fb2ConversionResult {
  const Fb2ConversionResult({
    required this.outputPath,
    required this.chapterCount,
  });

  final String outputPath;
  final int chapterCount;
}

Future<Fb2ConversionResult> convertFb2ToEpub(Fb2ConversionRequest request) {
  return Future(() => _convert(request));
}

Fb2ConversionResult _convert(Fb2ConversionRequest request) {
  try {
    final bytes = File(request.inputPath).readAsBytesSync();
    final text = decodeXmlBytes(bytes);
    final document = XmlDocument.parse(text);
    if (document.rootElement.name.local != 'FictionBook') {
      throw const Fb2ConversionException('Not a FictionBook document');
    }

    final binaries = _extractBinaries(document);
    final body = document.descendants
        .whereType<XmlElement>()
        .where((element) => element.name.local == 'body')
        .firstOrNull;
    if (body == null) {
      throw const Fb2ConversionException('FictionBook body is missing');
    }

    final sections = body.children
        .whereType<XmlElement>()
        .where((element) => element.name.local == 'section')
        .toList();
    final chapters = <_Chapter>[];
    if (sections.isEmpty) {
      final referencedImages = <String>{};
      final content = _renderChildren(body, binaries, referencedImages);
      if (content.trim().isNotEmpty) {
        chapters.add(
          _Chapter(title: '', content: content)
            ..referencedImages.addAll(referencedImages),
        );
      }
    } else {
      for (final section in sections) {
        chapters.addAll(_renderSection(section, binaries, 1));
      }
    }
    if (chapters.isEmpty) {
      throw const Fb2ConversionException('No readable content found');
    }

    final imageFiles = <String, List<int>>{};
    final usedImageNames = <String, String>{};
    for (final chapter in chapters) {
      for (final id in chapter.referencedImages) {
        final binary = binaries[id];
        if (binary == null || usedImageNames.containsKey(id)) {
          continue;
        }
        final extension = _imageExtension(binary.contentType);
        final name = 'images/img${usedImageNames.length}.$extension';
        usedImageNames[id] = name;
        imageFiles[name] = binary.bytes;
      }
    }
    for (final chapter in chapters) {
      chapter.content = chapter.content.replaceAllMapped(
        RegExp('%%IMG:([^%]+)%%'),
        (match) {
          final name = usedImageNames[match.group(1)];
          return name ?? '';
        },
      );
    }

    final zipBytes = _buildEpub(chapters, imageFiles, document);
    final output = File(request.outputPath);
    output.parent.createSync(recursive: true);
    output.writeAsBytesSync(zipBytes, flush: true);
    return Fb2ConversionResult(
      outputPath: request.outputPath,
      chapterCount: chapters.length,
    );
  } on Fb2ConversionException {
    rethrow;
  } catch (error) {
    throw Fb2ConversionException('Conversion failed: $error');
  }
}

class _BinaryImage {
  const _BinaryImage({required this.bytes, required this.contentType});

  final List<int> bytes;
  final String contentType;
}

class _Chapter {
  _Chapter({required this.title, required this.content});

  final String title;
  String content;
  final referencedImages = <String>{};
}

Map<String, _BinaryImage> _extractBinaries(XmlDocument document) {
  final result = <String, _BinaryImage>{};
  for (final element in document.descendants.whereType<XmlElement>()) {
    if (element.name.local != 'binary') {
      continue;
    }
    final id = element.getAttribute('id');
    final contentType = element.getAttribute('content-type') ?? '';
    if (id == null || !contentType.startsWith('image/')) {
      continue;
    }
    try {
      final bytes = base64Decode(
        element.innerText.replaceAll(RegExp(r'\s+'), ''),
      );
      if (bytes.isNotEmpty) {
        result[id] = _BinaryImage(bytes: bytes, contentType: contentType);
      }
    } catch (_) {
      // skip undecodable binaries
    }
  }
  return result;
}

List<_Chapter> _renderSection(
  XmlElement section,
  Map<String, _BinaryImage> binaries,
  int depth,
) {
  final chapters = <_Chapter>[];
  final buffer = StringBuffer();
  final referencedImages = <String>{};
  var title = '';

  void flush() {
    if (buffer.isNotEmpty || title.isNotEmpty) {
      chapters.add(
        _Chapter(title: title, content: buffer.toString())
          ..referencedImages.addAll(referencedImages),
      );
      buffer.clear();
      referencedImages.clear();
      title = '';
    }
  }

  for (final child in section.children.whereType<XmlElement>()) {
    final local = child.name.local;
    if (local == 'section') {
      flush();
      chapters.addAll(_renderSection(child, binaries, depth + 1));
      continue;
    }
    if (local == 'title') {
      final text = child.innerText.trim().replaceAll(RegExp(r'\s+'), ' ');
      if (text.isNotEmpty) {
        title = text;
        final level = depth == 1 ? 'h1' : 'h2';
        buffer.write('<$level>${escapeXml(text)}</$level>');
      }
      continue;
    }
    final rendered = _renderBlock(child, binaries, referencedImages);
    if (rendered.isNotEmpty) {
      buffer.write(rendered);
    }
  }
  flush();
  return chapters;
}

String _renderChildren(
  XmlElement parent,
  Map<String, _BinaryImage> binaries,
  Set<String> referencedImages,
) {
  final buffer = StringBuffer();
  for (final child in parent.children.whereType<XmlElement>()) {
    final rendered = _renderBlock(child, binaries, referencedImages);
    if (rendered.isNotEmpty) {
      buffer.write(rendered);
    }
  }
  return buffer.toString();
}

String _renderBlock(
  XmlElement element,
  Map<String, _BinaryImage> binaries,
  Set<String> referencedImages,
) {
  switch (element.name.local) {
    case 'p':
      final inline = _renderInline(element, binaries, referencedImages).trim();
      return inline.isEmpty ? '' : '<p>$inline</p>';
    case 'empty-line':
      return '<p>&#160;</p>';
    case 'epigraph':
    case 'cite':
    case 'poem':
      final inner = _renderChildren(element, binaries, referencedImages);
      return inner.isEmpty ? '' : '<blockquote>$inner</blockquote>';
    case 'stanza':
      return _renderChildren(element, binaries, referencedImages);
    case 'v':
      final line = _renderInline(element, binaries, referencedImages).trim();
      return line.isEmpty ? '' : '<p>$line</p>';
    case 'subtitle':
      final text = _renderInline(element, binaries, referencedImages).trim();
      return text.isEmpty ? '' : '<h3>$text</h3>';
    case 'image':
      final href = element.attributes
          .where((attribute) => attribute.name.local == 'href')
          .map((attribute) => attribute.value)
          .firstOrNull;
      if (href != null && href.startsWith('#')) {
        final id = href.substring(1);
        if (binaries.containsKey(id)) {
          referencedImages.add(id);
          return '<p><img src="%%IMG:$id%%" alt=""/></p>';
        }
      }
      return '';
    case 'text-author':
      final text = _renderInline(element, binaries, referencedImages).trim();
      return text.isEmpty ? '' : '<p><em>$text</em></p>';
    default:
      return '';
  }
}

String _renderInline(
  XmlNode node,
  Map<String, _BinaryImage> binaries,
  Set<String> referencedImages,
) {
  final sb = StringBuffer();
  void emitEscaped(String raw, bool bold, bool italic) {
    var text = escapeXml(raw);
    if (italic) {
      text = '<em>$text</em>';
    }
    if (bold) {
      text = '<strong>$text</strong>';
    }
    sb.write(text);
  }

  void walk(XmlNode current, {bool bold = false, bool italic = false}) {
    for (final child in current.children) {
      if (child is XmlText) {
        emitEscaped(child.value, bold, italic);
      } else if (child is XmlCDATA) {
        emitEscaped(child.value, bold, italic);
      } else if (child is XmlElement) {
        switch (child.name.local) {
          case 'emphasis':
            walk(child, bold: bold, italic: true);
          case 'strong':
            walk(child, bold: true, italic: italic);
          case 'image':
            final href = child.attributes
                .where((attribute) => attribute.name.local == 'href')
                .map((attribute) => attribute.value)
                .firstOrNull;
            if (href != null && href.startsWith('#')) {
              final id = href.substring(1);
              if (binaries.containsKey(id)) {
                referencedImages.add(id);
                sb.write('<img src="%%IMG:$id%%" alt=""/>');
              }
            }
          default:
            walk(child, bold: bold, italic: italic);
        }
      }
    }
  }

  walk(node);
  return sb.toString();
}

String escapeXml(String input) {
  return input
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');
}

String _imageExtension(String contentType) {
  return switch (contentType) {
    'image/jpeg' => 'jpg',
    'image/png' => 'png',
    'image/webp' => 'webp',
    'image/gif' => 'gif',
    _ => 'jpg',
  };
}

List<int> _buildEpub(
  List<_Chapter> chapters,
  Map<String, List<int>> imageFiles,
  XmlDocument document,
) {
  final titleInfo = document.descendants
      .whereType<XmlElement>()
      .where((element) => element.name.local == 'title-info')
      .firstOrNull;
  final bookTitle = _childText(titleInfo, 'book-title') ?? 'Книга';
  final language = _childText(titleInfo, 'lang') ?? 'ru';
  final author = _fb2AuthorName(titleInfo);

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
    final label = chapter.title.isEmpty ? 'Глава ${index + 1}' : chapter.title;
    navPoints.write('<li><a href="$fileName">${escapeXml(label)}</a></li>');
  }
  for (final (index, entry) in imageFiles.entries.indexed) {
    final contentType = switch (p.extension(entry.key)) {
      '.png' => 'image/png',
      '.webp' => 'image/webp',
      '.gif' => 'image/gif',
      _ => 'image/jpeg',
    };
    manifestItems.write(
      '<item id="img$index" href="${entry.key}" media-type="$contentType"/>',
    );
    addFile('OEBPS/${entry.key}', entry.value);
  }

  final opf =
      '<?xml version="1.0" encoding="UTF-8"?>'
      '<package xmlns="http://www.idpf.org/2007/opf" version="3.0" '
      'unique-identifier="bookid">'
      '<metadata xmlns:dc="http://purl.org/dc/elements/1.1/">'
      '<dc:identifier id="bookid">fb2-converted</dc:identifier>'
      '<dc:title>${escapeXml(bookTitle)}</dc:title>'
      '${author == null ? '' : '<dc:creator>${escapeXml(author)}</dc:creator>'}'
      '<dc:language>${escapeXml(language)}</dc:language>'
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

  for (final (index, chapter) in chapters.indexed) {
    final bodyContent = chapter.content.isEmpty
        ? '<p>&#160;</p>'
        : chapter.content;
    addFile(
      'OEBPS/chapter$index.xhtml',
      utf8.encode(
        _xhtmlDocument(
          title: chapter.title.isEmpty ? bookTitle : chapter.title,
          body: bodyContent,
        ),
      ),
    );
  }

  return ZipEncoder().encode(archive);
}

String _xhtmlDocument({required String title, required String body}) {
  return '<?xml version="1.0" encoding="UTF-8"?>'
      '<!DOCTYPE html>'
      '<html xmlns="http://www.w3.org/1999/xhtml" xml:lang="ru" lang="ru">'
      '<head><meta charset="utf-8"/><title>${escapeXml(title)}</title></head>'
      '<body>$body</body></html>';
}

/// Extracts the first author from the FB2 title-info as a display string
/// ("First Middle Last"), mirroring the import inspection logic.
String? _fb2AuthorName(XmlElement? titleInfo) {
  if (titleInfo == null) {
    return null;
  }
  final author = titleInfo.children
      .whereType<XmlElement>()
      .where((element) => element.name.local == 'author')
      .firstOrNull;
  if (author == null) {
    return null;
  }
  final parts = [
    _childText(author, 'first-name'),
    _childText(author, 'middle-name'),
    _childText(author, 'last-name'),
  ].whereType<String>().where((part) => part.isNotEmpty).toList();
  return parts.isEmpty ? null : parts.join(' ');
}

String? _childText(XmlElement? parent, String localName) {
  if (parent == null) {
    return null;
  }
  for (final element in parent.children.whereType<XmlElement>()) {
    if (element.name.local == localName) {
      final value = element.innerText.trim();
      if (value.isNotEmpty) {
        return value;
      }
    }
  }
  return null;
}
