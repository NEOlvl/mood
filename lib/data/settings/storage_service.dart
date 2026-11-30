import 'dart:io';

import 'package:path/path.dart' as p;

/// Computes storage usage of the library and clears cache directories.
/// Pure dart:io — unit-testable against temp directory fixtures.
class StorageService {
  const StorageService({
    required this.supportDirectory,
    required this.cacheDirectory,
  });

  /// Application support dir (`getApplicationSupportDirectory()`).
  final Directory supportDirectory;

  /// Cache/temp dir (`getTemporaryDirectory()`) — incoming file materialisations.
  final Directory cacheDirectory;

  static const _cacheDirNames = ['converted', 'incoming'];

  Future<StorageUsage> computeUsage() async {
    final libraryDir = Directory(p.join(supportDirectory.path, 'library'));
    final books = await _dirSize(Directory(p.join(libraryDir.path, 'books')));
    final covers = await _dirSize(Directory(p.join(libraryDir.path, 'covers')));
    var cache = 0;
    for (final name in _cacheDirNames) {
      cache += await _dirSize(Directory(p.join(supportDirectory.path, name)));
      cache += await _dirSize(Directory(p.join(cacheDirectory.path, name)));
    }
    return StorageUsage(
      booksBytes: books,
      coversBytes: covers,
      cacheBytes: cache,
    );
  }

  /// Deletes ONLY cache directories (converted FB2→EPUB, incoming temp files).
  /// Never touches books/covers/database. Returns freed bytes.
  Future<int> clearCache() async {
    var freed = 0;
    for (final name in _cacheDirNames) {
      for (final parent in [supportDirectory, cacheDirectory]) {
        final dir = Directory(p.join(parent.path, name));
        if (await dir.exists()) {
          freed += await _dirSize(dir);
          await dir.delete(recursive: true);
        }
      }
    }
    return freed;
  }

  Future<int> _dirSize(Directory dir) async {
    if (!await dir.exists()) {
      return 0;
    }
    var total = 0;
    await for (final entity in dir.list(recursive: true, followLinks: false)) {
      if (entity is File) {
        try {
          total += await entity.length();
        } catch (_) {
          // file vanished mid-scan — ignore
        }
      }
    }
    return total;
  }
}

class StorageUsage {
  const StorageUsage({
    required this.booksBytes,
    required this.coversBytes,
    required this.cacheBytes,
  });

  final int booksBytes;
  final int coversBytes;
  final int cacheBytes;

  int get totalBytes => booksBytes + coversBytes + cacheBytes;
}

/// Formats bytes as «123 КБ» / «4,5 МБ» / «1,2 ГБ» (ru units).
String formatBytes(int bytes) {
  if (bytes < 1024) {
    return '$bytes Б';
  }
  final kb = bytes / 1024;
  if (kb < 1024) {
    return '${_trim(kb)} КБ';
  }
  final mb = kb / 1024;
  if (mb < 1024) {
    return '${_trim(mb)} МБ';
  }
  return '${_trim(mb / 1024)} ГБ';
}

String _trim(double value) {
  if (value >= 100 || value == value.roundToDouble()) {
    return value.round().toString();
  }
  return value.toStringAsFixed(1).replaceAll('.', ',');
}
