import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:charset/charset.dart';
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
  return switch (request.format) {
    BookFormat.epub => _inspectEpub(request),
    BookFormat.fb2 => _inspectFb2(request),
    BookFormat.pdf => _inspectPdf(request),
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
    if (encryption != null &&
        utf8
            .decode(
              encryption.readBytes() ?? const <int>[],
              allowMalformed: true,
            )
            .contains('EncryptedData')) {
      throw const BookImportException(BookImportErrorCode.drmProtected);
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
    final spineCount = package.descendants
        .whereType<XmlElement>()
        .where((element) => element.name.local == 'itemref')
        .length;
    final cover = _epubCover(archive, package, opfPath);

    return ImportedBookMetadata(
      title: title.trim().isEmpty ? request.fallbackTitle : title.trim(),
      author: author.trim(),
      format: BookFormat.epub,
      coverBytes: cover?.bytes,
      coverExtension: cover?.extension,
      totalLocations: spineCount,
    );
  } on BookImportException {
    rethrow;
  } catch (_) {
    throw const BookImportException(BookImportErrorCode.corruptedFile);
  } finally {
    input.closeSync();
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
    final text = _decodeXmlBytes(bytes);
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
    final sections = document.descendants
        .whereType<XmlElement>()
        .where((element) => element.name.local == 'section')
        .length;

    return ImportedBookMetadata(
      title: title.trim().isEmpty ? request.fallbackTitle : title.trim(),
      author: author.trim(),
      format: BookFormat.fb2,
      coverBytes: cover?.bytes,
      coverExtension: cover?.extension,
      totalLocations: sections,
    );
  } on BookImportException {
    rethrow;
  } catch (_) {
    throw const BookImportException(BookImportErrorCode.corruptedFile);
  }
}

String _decodeXmlBytes(List<int> bytes) {
  final prefix = latin1.decode(bytes.take(256).toList(), allowInvalid: true);
  final match = RegExp(
    '''encoding=["']([^"']+)["']''',
    caseSensitive: false,
  ).firstMatch(prefix);
  final encodingName = match?.group(1) ?? 'utf-8';
  final encoding = Charset.getByName(encodingName, utf8) ?? utf8;
  return encoding.decode(bytes);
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

    final title = _pdfInfoValue(text, 'Title') ?? request.fallbackTitle;
    final author = _pdfInfoValue(text, 'Author') ?? '';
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
  final match = RegExp('/$key\\s*\\(((?:\\\\.|[^\\\\)])*)\\)').firstMatch(text);
  if (match == null) {
    return null;
  }
  return match
      .group(1)!
      .replaceAll(r'\(', '(')
      .replaceAll(r'\)', ')')
      .replaceAll(r'\\', r'\')
      .trim();
}

class _CoverData {
  const _CoverData(this.bytes, this.extension);

  final Uint8List bytes;
  final String extension;
}
