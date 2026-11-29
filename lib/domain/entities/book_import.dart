import 'dart:typed_data';

import 'package:mood/domain/entities/book.dart';

enum BookImportStage {
  hashing,
  parsing,
  copying,
  saving,
  duplicate,
  done,
  failed,
}

enum BookImportErrorCode {
  unsupportedFormat,
  corruptedFile,
  drmProtected,
  ioError,
  cancelled,
}

class BookFileSource {
  const BookFileSource({
    required this.path,
    required this.displayName,
    this.sizeBytes,
  });

  final String path;
  final String displayName;
  final int? sizeBytes;
}

class ImportedBookMetadata {
  const ImportedBookMetadata({
    required this.title,
    required this.author,
    required this.format,
    this.coverBytes,
    this.coverExtension,
    this.totalLocations = 0,
  });

  final String title;
  final String author;
  final BookFormat format;
  final Uint8List? coverBytes;
  final String? coverExtension;
  final int totalLocations;
}

class BookImportUpdate {
  const BookImportUpdate({
    required this.stage,
    required this.progress,
    this.book,
    this.errorCode,
    this.errorMessage,
  });

  final BookImportStage stage;
  final double progress;
  final Book? book;
  final BookImportErrorCode? errorCode;
  final String? errorMessage;

  bool get isTerminal =>
      stage == BookImportStage.done ||
      stage == BookImportStage.duplicate ||
      stage == BookImportStage.failed;
}

class BookImportException implements Exception {
  const BookImportException(this.code, [this.message]);

  final BookImportErrorCode code;
  final String? message;

  @override
  String toString() => message ?? code.name;
}
