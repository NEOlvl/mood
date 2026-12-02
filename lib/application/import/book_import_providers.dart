import 'dart:async';
import 'dart:io';

import 'package:app_links/app_links.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mood/application/import/book_file_picker.dart';
import 'package:mood/application/import/incoming_file_gateway.dart';
import 'package:mood/application/library/library_providers.dart';
import 'package:mood/data/import/book_import_service.dart';
import 'package:mood/domain/entities/book.dart';
import 'package:mood/domain/entities/book_import.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

final bookStorageDirectoryProvider = FutureProvider<Directory>((ref) async {
  final appDirectory = await getApplicationSupportDirectory();
  return Directory(p.join(appDirectory.path, 'library'));
});

final bookImportServiceProvider = FutureProvider<BookImportService>((
  ref,
) async {
  return BookImportService(
    repository: ref.watch(libraryRepositoryProvider),
    storageDirectory: await ref.watch(bookStorageDirectoryProvider.future),
  );
});

final bookFilePickerProvider = Provider<BookFilePicker>((ref) {
  return const SystemBookFilePicker();
});

final incomingFileGatewayProvider = Provider<IncomingBookFileGateway>((ref) {
  final gateway = IncomingBookFileGateway();
  ref.onDispose(gateway.dispose);
  return gateway;
});

final incomingBookUriProvider = StreamProvider<Uri>((ref) {
  if (!Platform.isAndroid && !Platform.isIOS) {
    return const Stream<Uri>.empty();
  }
  final gateway = ref.watch(incomingFileGatewayProvider);
  final appLinks = AppLinks();
  return Stream.multi((controller) {
    Future(() async {
      final initial = await gateway.consumeInitialUri();
      if (initial != null && _isBookUri(initial)) {
        controller.add(initial);
      }
      // Android ACTION_VIEW/ACTION_SEND intents are captured by MainActivity.
      // app_links is still the iOS deep-link path; its stream does not include
      // the cold-start link, so that link has to be consumed explicitly.
      if (Platform.isIOS) {
        final initialLink = await appLinks.getInitialLink();
        if (initialLink != null && _isBookUri(initialLink)) {
          controller.add(initialLink);
        }
      }
    }).catchError(controller.addError);
    final appLinksSubscription = Platform.isIOS
        ? appLinks.uriLinkStream
              .where(_isBookUri)
              .listen(controller.add, onError: controller.addError)
        : null;
    final nativeSubscription = gateway.uriStream.listen(
      controller.add,
      onError: controller.addError,
    );
    controller.onCancel = () async {
      await appLinksSubscription?.cancel();
      await nativeSubscription.cancel();
    };
  });
});

bool _isBookUri(Uri uri) {
  if (uri.scheme == 'content') {
    return true;
  }
  if (uri.scheme != 'file' && uri.scheme.isNotEmpty) {
    return false;
  }
  final extension = p.extension(uri.path).replaceFirst('.', '').toLowerCase();
  return extension == 'epub' ||
      extension == 'fb2' ||
      extension == 'pdf' ||
      extension == 'txt';
}

enum BookImportUiStatus { idle, picking, importing, success, duplicate, error }

class BookImportState {
  const BookImportState({
    this.status = BookImportUiStatus.idle,
    this.fileName,
    this.progress = 0,
    this.book,
    this.errorCode,
    this.errorMessage,
  });

  final BookImportUiStatus status;
  final String? fileName;
  final double progress;
  final Book? book;
  final BookImportErrorCode? errorCode;
  final String? errorMessage;
}

class BookImportController extends Notifier<BookImportState> {
  @override
  BookImportState build() => const BookImportState();

  Future<void> pickAndImport() async {
    state = const BookImportState(status: BookImportUiStatus.picking);
    try {
      final source = await ref.read(bookFilePickerProvider).pickBookFile();
      if (source == null) {
        state = const BookImportState();
        return;
      }
      await importSource(source);
    } catch (error) {
      state = BookImportState(
        status: BookImportUiStatus.error,
        errorCode: BookImportErrorCode.ioError,
        errorMessage: error.toString(),
      );
    }
  }

  Future<void> importUri(Uri uri) async {
    try {
      state = BookImportState(
        status: BookImportUiStatus.importing,
        fileName: uri.pathSegments.isEmpty
            ? uri.toString()
            : p.basename(uri.path),
      );
      final source = await ref
          .read(incomingFileGatewayProvider)
          .materialize(uri);
      await importSource(source);
    } on BookImportException catch (error) {
      state = BookImportState(
        status: BookImportUiStatus.error,
        fileName: uri.pathSegments.isEmpty
            ? uri.toString()
            : p.basename(uri.path),
        errorCode: error.code,
        errorMessage: error.message,
      );
    } catch (error) {
      state = BookImportState(
        status: BookImportUiStatus.error,
        fileName: uri.pathSegments.isEmpty
            ? uri.toString()
            : p.basename(uri.path),
        errorCode: BookImportErrorCode.ioError,
        errorMessage: error.toString(),
      );
    }
  }

  Future<void> importSource(BookFileSource source) async {
    state = BookImportState(
      status: BookImportUiStatus.importing,
      fileName: source.displayName,
      progress: 0,
    );
    final service = await ref.read(bookImportServiceProvider.future);
    await for (final update in service.importFile(source)) {
      final nextState = _stateForUpdate(source, update);
      if (update.stage == BookImportStage.done && update.book != null) {
        final copyError = await _validateImportedCopy(source, update.book!);
        state = copyError == null
            ? nextState
            : BookImportState(
                status: BookImportUiStatus.error,
                fileName: source.displayName,
                progress: 1,
                errorCode: BookImportErrorCode.corruptedFile,
                errorMessage: copyError,
              );
      } else {
        state = nextState;
      }
    }
  }

  Future<String?> _validateImportedCopy(
    BookFileSource source,
    Book book,
  ) async {
    try {
      final copied = File(book.filePath);
      if (!await copied.exists()) {
        return 'Copied book file is missing: ${book.filePath}';
      }
      final copiedSize = await copied.length();
      if (copiedSize <= 0) {
        return 'Copied book file is empty: ${book.filePath}';
      }
      if (book.format == BookFormat.txt) {
        // TXT imports are stored as generated EPUBs, so their size deliberately
        // differs from the plain-text source. Validate the container signature
        // instead of comparing byte counts.
        final header = await copied
            .openRead(0, 2)
            .expand((chunk) => chunk)
            .toList();
        if (header.length != 2 || header[0] != 0x50 || header[1] != 0x4B) {
          return 'Converted TXT EPUB has an invalid ZIP signature';
        }
      } else {
        final expectedSize =
            source.sizeBytes ?? await File(source.path).length();
        if (copiedSize != expectedSize) {
          return 'Copied book file is incomplete: $copiedSize of $expectedSize bytes';
        }
      }
    } catch (error) {
      return 'Copied book file validation failed: $error';
    }
    return null;
  }

  void reset() {
    state = const BookImportState();
  }

  BookImportState _stateForUpdate(
    BookFileSource source,
    BookImportUpdate update,
  ) {
    return switch (update.stage) {
      BookImportStage.done => BookImportState(
        status: BookImportUiStatus.success,
        fileName: source.displayName,
        progress: 1,
        book: update.book,
      ),
      BookImportStage.duplicate => BookImportState(
        status: BookImportUiStatus.duplicate,
        fileName: source.displayName,
        progress: 1,
        book: update.book,
      ),
      BookImportStage.failed => BookImportState(
        status: BookImportUiStatus.error,
        fileName: source.displayName,
        progress: 1,
        errorCode: update.errorCode,
        errorMessage: update.errorMessage,
      ),
      _ => BookImportState(
        status: BookImportUiStatus.importing,
        fileName: source.displayName,
        progress: update.progress,
      ),
    };
  }
}

final bookImportControllerProvider =
    NotifierProvider<BookImportController, BookImportState>(
      BookImportController.new,
    );
