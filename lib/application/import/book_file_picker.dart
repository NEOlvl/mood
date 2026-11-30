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
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['epub', 'fb2', 'pdf'],
    );
    final path = file?.path;
    if (file == null || path == null || path.isEmpty) {
      return null;
    }
    return BookFileSource(
      path: path,
      displayName: file.name.isNotEmpty ? file.name : p.basename(path),
      sizeBytes: await File(path).length(),
    );
  }
}
