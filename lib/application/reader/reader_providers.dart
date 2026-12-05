import 'dart:io';
import 'dart:isolate';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mood/application/library/library_providers.dart';
import 'package:mood/application/reader/reader_engine.dart';
import 'package:mood/data/reader/fb2_to_epub.dart';
import 'package:mood/data/reader/inapp_webview_reader_engine.dart';
import 'package:mood/data/settings/shared_preferences_reader_settings_repository.dart';
import 'package:mood/domain/entities/book.dart';
import 'package:mood/domain/entities/reader_settings.dart';
import 'package:mood/domain/repositories/reader_settings_repository.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

final readerSettingsRepositoryProvider = Provider<ReaderSettingsRepository>((
  ref,
) {
  return SharedPreferencesReaderSettingsRepository();
});

final readerSettingsControllerProvider =
    NotifierProvider<ReaderSettingsController, ReaderSettings>(
      ReaderSettingsController.new,
    );

class ReaderSettingsController extends Notifier<ReaderSettings> {
  @override
  ReaderSettings build() {
    Future.microtask(_restore);
    return ReaderSettings.initial;
  }

  Future<void> _restore() async {
    var stored = await ref.read(readerSettingsRepositoryProvider).load();
    // Scroll mode is withdrawn; anyone who had it selected lands back on
    // pages instead of staying in a mode the UI no longer offers.
    if (stored.readingMode != ReaderReadingMode.pages) {
      stored = stored.copyWith(readingMode: ReaderReadingMode.pages);
    }
    if (stored != state) {
      state = stored;
    }
  }

  Future<void> update(ReaderSettings settings) async {
    state = settings;
    await ref.read(readerSettingsRepositoryProvider).save(settings);
  }

  Future<void> setFontSize(double fontSize) {
    return update(state.copyWith(fontSize: fontSize));
  }

  Future<void> setFontFamily(ReaderFontFamily family) {
    return update(state.copyWith(fontFamily: family));
  }

  Future<void> setThemeKind(ReaderThemeKind kind) {
    return update(state.copyWith(themeKind: kind));
  }

  Future<void> setLineHeight(ReaderLineHeight lineHeight) {
    return update(state.copyWith(lineHeight: lineHeight));
  }

  Future<void> setReadingMode(ReaderReadingMode readingMode) {
    return update(state.copyWith(readingMode: readingMode));
  }
}

final readerEngineFactoryProvider = Provider<ReaderEngineController Function()>(
  (ref) {
    return InAppWebViewReaderEngine.new;
  },
);

class ReaderBookSourceFailure implements Exception {
  const ReaderBookSourceFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

final readerBookSourceProvider =
    FutureProvider.family<ReaderBookSource, String>((ref, bookId) async {
      final book = await ref
          .watch(libraryRepositoryProvider)
          .watchBook(bookId)
          .first;
      if (book == null) {
        throw const ReaderBookSourceFailure('missing');
      }
      final file = File(book.filePath);
      if (!await file.exists()) {
        throw ReaderBookSourceFailure('missing-file: ${book.filePath}');
      }
      switch (book.format) {
        case BookFormat.epub:
        // TXT files are converted to EPUB during import; the stored file is
        // already a ZIP/EPUB even though BookFormat.txt remains the library
        // metadata used for display and format badges.
        case BookFormat.txt:
          return ReaderBookSource(filePath: book.filePath);
        case BookFormat.fb2:
          final supportDirectory = await getApplicationSupportDirectory();
          final outputPath = p.join(
            supportDirectory.path,
            'converted',
            '${book.id}.epub',
          );
          final outputFile = File(outputPath);
          final inputModified = await file.lastModified();
          if (await outputFile.exists() &&
              (await outputFile.lastModified()).isAfter(inputModified)) {
            return ReaderBookSource(filePath: outputPath);
          }
          final result = await Isolate.run(
            () => convertFb2ToEpub(
              Fb2ConversionRequest(
                inputPath: book.filePath,
                outputPath: outputPath,
              ),
            ),
          );
          return ReaderBookSource(filePath: result.outputPath);
        case BookFormat.pdf:
          throw const ReaderBookSourceFailure('unsupported-format');
      }
    });
