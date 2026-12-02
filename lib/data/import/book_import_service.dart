import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:mood/data/import/book_import_worker.dart';
import 'package:mood/data/import/txt_to_epub.dart';
import 'package:mood/domain/entities/book.dart';
import 'package:mood/domain/entities/book_import.dart';
import 'package:mood/domain/repositories/library_repository.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

class BookImportService {
  const BookImportService({
    required this.repository,
    required this.storageDirectory,
  });

  final LibraryRepository repository;
  final Directory storageDirectory;

  Stream<BookImportUpdate> importFile(BookFileSource source) async* {
    var copiedBook = false;
    var copiedCover = false;
    late File destination;
    late File coverDestination;
    File? temporaryConvertedBook;

    try {
      final file = File(source.path);
      if (!await file.exists()) {
        throw const BookImportException(
          BookImportErrorCode.ioError,
          'Файл недоступен',
        );
      }
      final format = _formatForPath(
        source.displayName.isNotEmpty ? source.displayName : source.path,
      );
      if (format == null) {
        throw const BookImportException(BookImportErrorCode.unsupportedFormat);
      }

      final size = source.sizeBytes ?? await file.length();
      yield const BookImportUpdate(
        stage: BookImportStage.hashing,
        progress: 0.02,
      );
      // SHA-256 over a large book is real CPU work; per TZ §3 it runs in a
      // worker isolate so the UI thread never blocks on big imports.
      final hash = await compute(hashFileDigest, file.path);
      if (hash.isEmpty) {
        throw const BookImportException(BookImportErrorCode.ioError);
      }
      yield const BookImportUpdate(
        stage: BookImportStage.hashing,
        progress: 0.3,
      );

      final existing = await repository.getBookByContentHash(hash);
      if (existing != null) {
        yield BookImportUpdate(
          stage: BookImportStage.duplicate,
          progress: 1,
          book: existing,
        );
        return;
      }

      yield const BookImportUpdate(
        stage: BookImportStage.parsing,
        progress: 0.45,
      );
      final metadata = await compute(
        inspectBookFile,
        BookInspectionRequest(
          path: file.path,
          format: format,
          fallbackTitle: _fallbackTitle(source.displayName, file.path),
        ),
      );

      final booksDirectory = Directory(p.join(storageDirectory.path, 'books'));
      final coversDirectory = Directory(
        p.join(storageDirectory.path, 'covers'),
      );
      await booksDirectory.create(recursive: true);
      await coversDirectory.create(recursive: true);

      final storedExtension = format == BookFormat.txt ? 'epub' : format.name;
      destination = File(p.join(booksDirectory.path, '$hash.$storedExtension'));
      if (format == BookFormat.txt) {
        // TXT has no portable document structure of its own. Convert it to a
        // minimal EPUB at import time so pagination, CFIs, search, bookmarks
        // and themes all use exactly the same mature pipeline as real EPUBs.
        yield const BookImportUpdate(
          stage: BookImportStage.copying,
          progress: 0.55,
        );
        final temporary = File('${destination.path}.tmp');
        temporaryConvertedBook = temporary;
        if (await temporary.exists()) {
          await temporary.delete();
        }
        await compute(
          convertTxtToEpub,
          TxtConversionRequest(
            inputPath: file.path,
            outputPath: temporary.path,
            title: metadata.title,
          ),
        );
        await temporary.rename(destination.path);
        temporaryConvertedBook = null;
        copiedBook = true;
        yield const BookImportUpdate(
          stage: BookImportStage.copying,
          progress: 0.9,
        );
      } else {
        await for (final progress in _copyFile(file, destination, size)) {
          yield BookImportUpdate(
            stage: BookImportStage.copying,
            progress: 0.55 + progress * 0.35,
          );
        }
        copiedBook = true;
      }

      if (metadata.coverBytes != null) {
        final extension = _safeCoverExtension(metadata.coverExtension);
        coverDestination = File(
          p.join(coversDirectory.path, '$hash.$extension'),
        );
        await coverDestination.writeAsBytes(metadata.coverBytes!, flush: true);
        copiedCover = true;
      }

      yield const BookImportUpdate(
        stage: BookImportStage.saving,
        progress: 0.95,
      );
      final now = DateTime.now().toUtc();
      final book = Book(
        id: const Uuid().v7(),
        contentHash: hash,
        title: metadata.title,
        author: metadata.author,
        format: format,
        filePath: destination.path,
        coverPath: metadata.coverBytes == null ? null : coverDestination.path,
        addedAt: now,
        isFavorite: false,
        rating: 0,
        totalLocations: metadata.totalLocations,
        updatedAt: now,
      );
      await repository.upsertBook(book);

      yield BookImportUpdate(
        stage: BookImportStage.done,
        progress: 1,
        book: book,
      );
    } on BookImportException catch (error) {
      final temporary = temporaryConvertedBook;
      if (temporary != null) {
        await temporary.delete().catchError((_) => temporary);
      }
      if (copiedBook) {
        await destination.delete().catchError((_) => destination);
      }
      if (copiedCover) {
        await coverDestination.delete().catchError((_) => coverDestination);
      }
      yield BookImportUpdate(
        stage: BookImportStage.failed,
        progress: 1,
        errorCode: error.code,
        errorMessage: error.message,
      );
    } on TxtConversionException catch (error) {
      final temporary = temporaryConvertedBook;
      if (temporary != null) {
        await temporary.delete().catchError((_) => temporary);
      }
      if (copiedBook) {
        await destination.delete().catchError((_) => destination);
      }
      if (copiedCover) {
        await coverDestination.delete().catchError((_) => coverDestination);
      }
      yield BookImportUpdate(
        stage: BookImportStage.failed,
        progress: 1,
        errorCode: BookImportErrorCode.corruptedFile,
        errorMessage: error.message,
      );
    } catch (error) {
      final temporary = temporaryConvertedBook;
      if (temporary != null) {
        await temporary.delete().catchError((_) => temporary);
      }
      if (copiedBook) {
        await destination.delete().catchError((_) => destination);
      }
      if (copiedCover) {
        await coverDestination.delete().catchError((_) => coverDestination);
      }
      yield BookImportUpdate(
        stage: BookImportStage.failed,
        progress: 1,
        errorCode: BookImportErrorCode.ioError,
        errorMessage: error.toString(),
      );
    }
  }

  Stream<double> _copyFile(File source, File destination, int size) async* {
    final sink = destination.openWrite();
    var copied = 0;
    try {
      await for (final chunk in source.openRead()) {
        sink.add(chunk);
        copied += chunk.length;
        yield size <= 0 ? 0 : (copied / size).clamp(0.0, 1.0).toDouble();
      }
      await sink.flush();
    } finally {
      await sink.close();
    }
  }

  BookFormat? _formatForPath(String path) {
    final extension = p.extension(path).replaceFirst('.', '').toLowerCase();
    return switch (extension) {
      'epub' => BookFormat.epub,
      'fb2' => BookFormat.fb2,
      'pdf' => BookFormat.pdf,
      'txt' => BookFormat.txt,
      _ => null,
    };
  }

  String _fallbackTitle(String displayName, String path) {
    final name = displayName.isNotEmpty ? displayName : p.basename(path);
    return name.trim().isEmpty ? 'Книга' : name;
  }

  String _safeCoverExtension(String? extension) {
    final normalized = (extension ?? '').toLowerCase();
    return switch (normalized) {
      'jpg' || 'jpeg' => 'jpg',
      'png' => 'png',
      'webp' => 'webp',
      'gif' => 'gif',
      _ => 'img',
    };
  }
}

/// Computes the SHA-256 digest of the file at [path] in chunked reads.
/// Intended to run inside a worker isolate via `compute`/`Isolate.run` so
/// that hashing large books never blocks the UI thread.
Future<String> hashFileDigest(String path) async {
  final collector = _DigestCollector();
  final sink = sha256.startChunkedConversion(collector);
  await for (final chunk in File(path).openRead()) {
    sink.add(chunk);
  }
  sink.close();
  return collector.digest?.toString() ?? '';
}

class _DigestCollector implements Sink<Digest> {
  Digest? digest;

  @override
  void add(Digest data) {
    digest = data;
  }

  @override
  void close() {}
}
