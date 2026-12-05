import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:charset/charset.dart' as charset;
import 'package:mood/data/import/book_title_humanizer.dart';
import 'package:mood/data/import/txt_to_epub.dart';
import 'package:mood/data/xml/xml_bytes_decoder.dart';
import 'package:mood/domain/entities/book.dart';
import 'package:mood/domain/entities/book_import.dart';
import 'package:path/path.dart' as p;
import 'package:xml/xml.dart';

class BookInspectionRequest {
  const BookInspectionRequest({
    required this.path,
    required this.format,
    required this.fallbackTitle,
  });

  final String path;
  final BookFormat format;
  final String fallbackTitle;
}

Future<ImportedBookMetadata> inspectBookFile(
  BookInspectionRequest request,
) async {
  // The fallback is filename-derived in every import path. Normalize it in the
  // worker too (rather than only in the UI/service layer) so direct inspection
  // and all formats get the same human-readable titles.
  final normalizedRequest = BookInspectionRequest(
    path: request.path,
    format: request.format,
    fallbackTitle: humanizeBookFileTitle(request.fallbackTitle),
  );
  return switch (normalizedRequest.format) {
    BookFormat.epub => _inspectEpub(normalizedRequest),
    BookFormat.fb2 => _inspectFb2(normalizedRequest),
    BookFormat.pdf => _inspectPdf(normalizedRequest),
    BookFormat.txt => _inspectTxt(request),
  };
}

Future<ImportedBookMetadata> _inspectEpub(BookInspectionRequest request) async {
  final input = InputFileStream(request.path);
  try {
    final archive = ZipDecoder().decodeStream(input, verify: true);
    final container = _archiveFile(archive, 'META-INF/container.xml');
    if (container == null) {
      throw const BookImportException(BookImportErrorCode.corruptedFile);
    }

    final encryption = _archiveFile(archive, 'META-INF/encryption.xml');
    if (encryption != null) {
      final encryptionXml = utf8.decode(
        encryption.readBytes() ?? const <int>[],
        allowMalformed: true,
      );
      if (_containsNonFontEncryption(encryptionXml)) {
        throw const BookImportException(BookImportErrorCode.drmProtected);
      }
    }

    final containerDocument = XmlDocument.parse(
      utf8.decode(container.readBytes() ?? const <int>[], allowMalformed: true),
    );
    final rootFile = containerDocument.descendants
        .whereType<XmlElement>()
        .where((element) => element.name.local == 'rootfile')
        .map((element) => element.getAttribute('full-path'))
        .whereType<String>()
        .firstOrNull;
    if (rootFile == null || rootFile.trim().isEmpty) {
      throw const BookImportException(BookImportErrorCode.corruptedFile);
    }

    final opfPath = Uri.decodeComponent(rootFile.trim());
    final opf = _archiveFile(archive, opfPath);
    if (opf == null) {
      throw const BookImportException(BookImportErrorCode.corruptedFile);
    }
    final document = XmlDocument.parse(
      utf8.decode(opf.readBytes() ?? const <int>[], allowMalformed: true),
    );
    final package = document.descendants
        .whereType<XmlElement>()
        .where((element) => element.name.local == 'package')
        .firstOrNull;
    if (package == null) {
      throw const BookImportException(BookImportErrorCode.corruptedFile);
    }

    final title = _metadataText(package, 'title') ?? request.fallbackTitle;
    final author = _metadataText(package, 'creator') ?? '';
    final cover = _epubCover(archive, package, opfPath);

    return ImportedBookMetadata(
      title: title.trim().isEmpty ? request.fallbackTitle : title.trim(),
      author: author.trim(),
      format: BookFormat.epub,
      coverBytes: cover?.bytes,
      coverExtension: cover?.extension,
      // EPUB spine items are sections, not rendered pages. Page count depends
      // on viewport and typography and stays unknown until the reader opens
      // the book, so do not seed the persisted page count with spine count.
    );
  } on BookImportException {
    rethrow;
  } catch (_) {
    throw const BookImportException(BookImportErrorCode.corruptedFile);
  } finally {
    input.closeSync();
  }
}

const _fontObfuscationAlgorithms = {
  'http://www.idpf.org/2008/embedding',
  'http://ns.adobe.com/pdf/enc#RC',
};

bool _containsNonFontEncryption(String encryptionXml) {
  try {
    final document = XmlDocument.parse(encryptionXml);
    final encryptedData = document.descendants.whereType<XmlElement>().where(
      (element) => element.name.local == 'EncryptedData',
    );
    for (final element in encryptedData) {
      final methods = element.descendants
          .whereType<XmlElement>()
          .where((child) => child.name.local == 'EncryptionMethod')
          .toList();
      if (methods.isEmpty) {
        return true;
      }
      for (final method in methods) {
        final algorithm = method.getAttribute('Algorithm');
        if (!_fontObfuscationAlgorithms.contains(algorithm)) {
          return true;
        }
      }
    }
    return false;
  } catch (_) {
    return encryptionXml.contains('EncryptedData');
  }
}

ArchiveFile? _archiveFile(Archive archive, String path) {
  final normalized = path.replaceAll('\\', '/');
  for (final file in archive.files) {
    if (file.name.replaceAll('\\', '/') == normalized) {
      return file;
    }
  }
  final lower = normalized.toLowerCase();
  for (final file in archive.files) {
    if (file.name.replaceAll('\\', '/').toLowerCase() == lower) {
      return file;
    }
  }
  return null;
}

String? _metadataText(XmlElement package, String localName) {
  for (final element in package.descendants.whereType<XmlElement>()) {
    if (element.name.local == localName) {
      final value = element.innerText.trim();
      if (value.isNotEmpty) {
        return value;
      }
    }
  }
  return null;
}

_CoverData? _epubCover(Archive archive, XmlElement package, String opfPath) {
  final manifestItems = package.descendants
      .whereType<XmlElement>()
      .where((element) => element.name.local == 'item')
      .toList();
  final coverId = package.descendants
      .whereType<XmlElement>()
      .where(
        (element) =>
            element.name.local == 'meta' &&
            element.getAttribute('name') == 'cover',
      )
      .map((element) => element.getAttribute('content'))
      .whereType<String>()
      .firstOrNull;

  XmlElement? coverItem;
  if (coverId != null) {
    coverItem = manifestItems
        .where((item) => item.getAttribute('id') == coverId)
        .firstOrNull;
  }
  coverItem ??= manifestItems
      .where(
        (item) =>
            item
                .getAttribute('properties')
                ?.split(RegExp(r'\s+'))
                .contains('cover-image') ==
            true,
      )
      .firstOrNull;
  coverItem ??= manifestItems.where((item) {
    final href = item.getAttribute('href')?.toLowerCase() ?? '';
    final mediaType = item.getAttribute('media-type') ?? '';
    return mediaType.startsWith('image/') && href.contains('cover');
  }).firstOrNull;

  final href = coverItem?.getAttribute('href');
  if (coverItem == null || href == null || href.isEmpty) {
    return null;
  }
  final mediaType = coverItem.getAttribute('media-type') ?? '';
  final coverPath = p.posix.normalize(
    p.posix.join(p.posix.dirname(opfPath), Uri.decodeComponent(href)),
  );
  final file = _archiveFile(archive, coverPath);
  final bytes = file?.readBytes();
  if (bytes == null || bytes.isEmpty) {
    return null;
  }
  return _CoverData(bytes, _imageExtension(mediaType, href));
}

String _imageExtension(String mediaType, String fallbackPath) {
  return switch (mediaType) {
    'image/jpeg' => 'jpg',
    'image/png' => 'png',
    'image/webp' => 'webp',
    'image/gif' => 'gif',
    _ => p.extension(fallbackPath).replaceFirst('.', '').toLowerCase(),
  };
}

Future<ImportedBookMetadata> _inspectFb2(BookInspectionRequest request) async {
  try {
    final bytes = await File(request.path).readAsBytes();
    final text = decodeXmlBytes(bytes);
    final document = XmlDocument.parse(text);
    if (document.rootElement.name.local != 'FictionBook') {
      throw const BookImportException(BookImportErrorCode.corruptedFile);
    }

    final titleInfo = document.descendants
        .whereType<XmlElement>()
        .where((element) => element.name.local == 'title-info')
        .firstOrNull;
    final title = _childText(titleInfo, 'book-title') ?? request.fallbackTitle;
    final author = _fb2Author(titleInfo) ?? '';
    final cover = _fb2Cover(document, titleInfo);

    return ImportedBookMetadata(
      title: title.trim().isEmpty ? request.fallbackTitle : title.trim(),
      author: author.trim(),
      format: BookFormat.fb2,
      coverBytes: cover?.bytes,
      coverExtension: cover?.extension,
      // FB2 sections are structural units, not rendered pages.
    );
  } on BookImportException {
    rethrow;
  } catch (_) {
    throw const BookImportException(BookImportErrorCode.corruptedFile);
  }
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

String? _fb2Author(XmlElement? titleInfo) {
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

_CoverData? _fb2Cover(XmlDocument document, XmlElement? titleInfo) {
  String? binaryId;
  final coverpage = titleInfo?.children
      .whereType<XmlElement>()
      .where((element) => element.name.local == 'coverpage')
      .firstOrNull;
  final image = coverpage?.descendants
      .whereType<XmlElement>()
      .where((element) => element.name.local == 'image')
      .firstOrNull;
  final href = image?.attributes
      .where((attribute) => attribute.name.local == 'href')
      .map((attribute) => attribute.value)
      .firstOrNull;
  if (href != null && href.startsWith('#')) {
    binaryId = href.substring(1);
  }

  final binaries = document.descendants
      .whereType<XmlElement>()
      .where((element) => element.name.local == 'binary')
      .toList();
  XmlElement? binary;
  if (binaryId != null) {
    binary = binaries
        .where((element) => element.getAttribute('id') == binaryId)
        .firstOrNull;
  }
  binary ??= binaries
      .where(
        (element) =>
            (element.getAttribute('content-type') ?? '').startsWith('image/'),
      )
      .firstOrNull;
  if (binary == null) {
    return null;
  }
  try {
    final bytes = base64Decode(binary.innerText.replaceAll(RegExp(r'\s+'), ''));
    if (bytes.isEmpty) {
      return null;
    }
    return _CoverData(
      bytes,
      _imageExtension(binary.getAttribute('content-type') ?? '', 'cover.jpg'),
    );
  } catch (_) {
    return null;
  }
}

Future<ImportedBookMetadata> _inspectTxt(BookInspectionRequest request) async {
  try {
    final bytes = await File(request.path).readAsBytes();
    analyzeTxtBytes(bytes);
    final fileName = humanizeBookFileName(request.fallbackTitle);
    return ImportedBookMetadata(
      title: fileName.title,
      author: fileName.author,
      format: BookFormat.txt,
      // TXT is converted to a reflowable EPUB. Detected chapter count is not
      // a page count and must not be shown as one.
    );
  } on TxtConversionException {
    throw const BookImportException(BookImportErrorCode.corruptedFile);
  } catch (_) {
    throw const BookImportException(BookImportErrorCode.corruptedFile);
  }
}

Future<ImportedBookMetadata> _inspectPdf(BookInspectionRequest request) async {
  try {
    final bytes = await File(request.path).readAsBytes();
    if (bytes.length < 8 ||
        latin1.decode(bytes.take(5).toList(), allowInvalid: true) != '%PDF-') {
      throw const BookImportException(BookImportErrorCode.corruptedFile);
    }
    final text = latin1.decode(bytes, allowInvalid: true);
    if (RegExp(r'/Encrypt\b').hasMatch(text)) {
      throw const BookImportException(BookImportErrorCode.drmProtected);
    }

    final embeddedTitle = cleanEmbeddedTitle(
      _pdfInfoValue(text, 'Title') ?? '',
    );
    final author = cleanEmbeddedTitle(_pdfInfoValue(text, 'Author') ?? '');
    final useEmbeddedTitle =
        isMeaningfulEmbeddedTitle(embeddedTitle) &&
        !_sameMetadataText(embeddedTitle, author);
    final title = useEmbeddedTitle ? embeddedTitle : request.fallbackTitle;
    final pageObjects = RegExp(r'/Type\s*/Page(?!s)').allMatches(text).length;
    final countFallback = RegExp(r'/Count\s+(\d+)')
        .allMatches(text)
        .map((match) => int.tryParse(match.group(1)!) ?? 0)
        .fold<int>(0, (max, value) => value > max ? value : max);

    return ImportedBookMetadata(
      title: title.trim().isEmpty ? request.fallbackTitle : title.trim(),
      author: author.trim(),
      format: BookFormat.pdf,
      totalLocations: pageObjects > 0 ? pageObjects : countFallback,
    );
  } on BookImportException {
    rethrow;
  } catch (_) {
    throw const BookImportException(BookImportErrorCode.corruptedFile);
  }
}

String? _pdfInfoValue(String text, String key) {
  final literalMatch = RegExp('/$key\\s*\\(((?:\\\\.|[^\\\\)])*)\\)')
      .firstMatch(text);
  if (literalMatch != null) {
    return _decodePdfTextBytes(_unescapePdfLiteral(literalMatch.group(1)!));
  }

  // Acrobat, LibreOffice and many print pipelines write non-ASCII metadata as
  // hexadecimal UTF-16BE strings instead of literal strings.
  final hexMatch = RegExp('/$key\\s*<([0-9A-Fa-f\\s]+)>').firstMatch(text);
  if (hexMatch == null) {
    return null;
  }
  final hex = hexMatch.group(1)!.replaceAll(RegExp(r'\s+'), '');
  if (hex.isEmpty) {
    return null;
  }
  final padded = hex.length.isOdd ? '${hex}0' : hex;
  final bytes = <int>[
    for (var index = 0; index < padded.length; index += 2)
      int.parse(padded.substring(index, index + 2), radix: 16),
  ];
  return _decodePdfTextBytes(bytes);
}

List<int> _unescapePdfLiteral(String value) {
  final bytes = <int>[];
  var index = 0;
  while (index < value.length) {
    final unit = value.codeUnitAt(index);
    if (unit != 0x5c) {
      // The complete PDF byte stream was decoded as Latin-1, so every
      // unescaped code unit here still corresponds one-to-one to its byte.
      bytes.add(unit & 0xff);
      index++;
      continue;
    }
    index++;
    if (index >= value.length) {
      break;
    }
    final escaped = value.codeUnitAt(index);
    index++;
    switch (escaped) {
      case 0x6e: // n
        bytes.add(0x0a);
      case 0x72: // r
        bytes.add(0x0d);
      case 0x74: // t
        bytes.add(0x09);
      case 0x62: // b
        bytes.add(0x08);
      case 0x66: // f
        bytes.add(0x0c);
      case 0x28: // (
      case 0x29: // )
      case 0x5c: // backslash
        bytes.add(escaped);
      case 0x0a:
      // Escaped newline is a continuation line and contributes no byte.
      case 0x0d:
        if (index < value.length && value.codeUnitAt(index) == 0x0a) {
          index++;
        }
      default:
        if (escaped >= 0x30 && escaped <= 0x39) {
          var octal = String.fromCharCode(escaped);
          for (var count = 1; count < 3 && index < value.length; count++) {
            final digit = value.codeUnitAt(index);
            if (digit < 0x30 || digit > 0x39) {
              break;
            }
            octal += String.fromCharCode(digit);
            index++;
          }
          bytes.add(int.parse(octal, radix: 8) & 0xff);
        } else {
          bytes.add(escaped & 0xff);
        }
    }
  }
  return bytes;
}

String _decodePdfTextBytes(List<int> bytes) {
  if (bytes.isEmpty) {
    return '';
  }
  if (bytes.length >= 2 &&
      ((bytes[0] == 0xfe && bytes[1] == 0xff) ||
          (bytes[0] == 0xff && bytes[1] == 0xfe))) {
    return repairMojibake(charset.utf16.decoder.convert(bytes)).trim();
  }

  // Some producers omit the BOM in hexadecimal UTF-16BE strings. A dense
  // pattern of zero high-bytes is a reliable enough signal for metadata.
  if (bytes.length.isEven && bytes.length >= 4) {
    final zeroHighBytes = <int>[
      for (var index = 0; index < bytes.length; index += 2)
        if (bytes[index] == 0) 1,
    ].length;
    if (zeroHighBytes >= bytes.length ~/ 4) {
      return repairMojibake(const charset.Utf16Decoder().decodeUtf16Be(bytes))
          .trim();
    }
  }

  try {
    return repairMojibake(utf8.decode(bytes)).trim();
  } catch (_) {
    // PDFDocEncoding and legacy producer output are close enough to cp1252
    // for the punctuation/letters normally seen in document titles. Cyrillic
    // producer output is more often cp1251, so choose between the two by
    // which decoding actually yields Cyrillic letters.
    final cp1251 = charset.windows1251.decode(bytes, allowInvalid: true);
    final cp1252 = charset.windows1252.decode(bytes, allowInvalid: true);
    final decoded = _cyrillicLetterCount(cp1251) > _cyrillicLetterCount(cp1252)
        ? cp1251
        : cp1252;
    return repairMojibake(decoded).trim();
  }
}

int _cyrillicLetterCount(String value) {
  return RegExp(r'[Ѐ-ӿ]').allMatches(value).length;
}

bool _sameMetadataText(String left, String right) {
  String normalize(String value) => value.toLowerCase().replaceAll(
    RegExp(r'[^\p{L}\p{N}]', unicode: true),
    '',
  );
  final normalizedLeft = normalize(left);
  final normalizedRight = normalize(right);
  return normalizedLeft.length >= 3 &&
      normalizedLeft.length == normalizedRight.length &&
      normalizedLeft == normalizedRight;
}

class _CoverData {
  const _CoverData(this.bytes, this.extension);

  final Uint8List bytes;
  final String extension;
}
