import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:mood/domain/entities/book_import.dart';
import 'package:path/path.dart' as p;

class IncomingBookFileGateway {
  IncomingBookFileGateway() {
    _channel.setMethodCallHandler(_handleNativeCall);
  }

  static const _channel = MethodChannel('mood/import');

  final _uriController = StreamController<Uri>.broadcast();

  Stream<Uri> get uriStream => _uriController.stream;

  Future<Uri?> consumeInitialUri() async {
    try {
      final value = await _channel.invokeMethod<String>('consumeInitialUri');
      return value == null || value.isEmpty ? null : Uri.parse(value);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  Future<BookFileSource> materialize(Uri uri) async {
    if (uri.scheme == 'file') {
      return _localSource(uri.toFilePath());
    }
    if (uri.scheme.isEmpty) {
      return _localSource(uri.path);
    }
    if (uri.scheme != 'content') {
      throw const BookImportException(BookImportErrorCode.unsupportedFormat);
    }

    final result = await _channel.invokeMapMethod<String, dynamic>(
      'materializeContentUri',
      uri.toString(),
    );
    final path = result?['path'] as String?;
    if (path == null || path.isEmpty) {
      throw const BookImportException(BookImportErrorCode.ioError);
    }
    final materialized = File(path);
    if (!await materialized.exists()) {
      throw const BookImportException(
        BookImportErrorCode.ioError,
        'Materialized incoming file is missing',
      );
    }
    final actualSize = await materialized.length();
    final expectedSize = result?['size'] as int?;
    if (actualSize <= 0 ||
        (expectedSize != null &&
            expectedSize > 0 &&
            actualSize != expectedSize)) {
      // Android document providers report the original content length. If the
      // cached copy is shorter, importing it would create a permanently
      // corrupt library row; remove the partial cache file and fail instead.
      await materialized.delete().catchError((_) => materialized);
      throw BookImportException(
        BookImportErrorCode.ioError,
        'Incoming file copy is incomplete: $actualSize of ${expectedSize ?? 0} bytes',
      );
    }
    return BookFileSource(
      path: path,
      displayName: result?['displayName'] as String? ?? p.basename(path),
      sizeBytes: actualSize,
    );
  }

  Future<void> _handleNativeCall(MethodCall call) async {
    if (call.method != 'incomingFile' || call.arguments is! String) {
      return;
    }
    final uri = Uri.tryParse(call.arguments as String);
    if (uri != null) {
      _uriController.add(uri);
    }
  }

  Future<void> dispose() {
    return _uriController.close();
  }

  BookFileSource _localSource(String path) {
    return BookFileSource(path: path, displayName: p.basename(path));
  }
}
