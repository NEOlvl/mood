import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:mood/domain/entities/book_import.dart';
import 'package:path/path.dart' as p;

abstract interface class BookFilePicker {
  Future<BookFileSource?> pickBookFile();
}

class SystemBookFilePicker implements BookFilePicker {
  const SystemBookFilePicker();

  @override
  Future<BookFileSource?> pickBookFile() async {
    final file = await FilePicker.pickFile(type: FileType.any);
    final path = file?.path;
    if (file == null || path == null || path.isEmpty) {
      return null;
    }
    final localFile = File(path);
    if (!await localFile.exists()) {
      throw const BookImportException(
        BookImportErrorCode.ioError,
        'Picked file is missing',
      );
    }
    final actualSize = await localFile.length();
    final reportedSize = file.lengthSync();
    if (actualSize <= 0 ||
        (reportedSize != null &&
            reportedSize > 0 &&
            reportedSize != actualSize)) {
      throw BookImportException(
        BookImportErrorCode.ioError,
        'Picked file is incomplete: $actualSize of ${reportedSize ?? 0} bytes',
      );
    }
    return BookFileSource(
      path: path,
      displayName: file.name.isNotEmpty ? file.name : p.basename(path),
      sizeBytes: actualSize,
    );
  }
}
