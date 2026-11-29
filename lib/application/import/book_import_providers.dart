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
      if (initial != null) {
        controller.add(initial);
      }
    }).catchError(controller.addError);
    final appLinksSubscription = appLinks.uriLinkStream
        .where(_isBookUri)
        .listen(controller.add, onError: controller.addError);
    final nativeSubscription = gateway.uriStream.listen(
      controller.add,
      onError: controller.addError,
    );
    controller.onCancel = () async {
      await appLinksSubscription.cancel();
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
  return extension == 'epub' || extension == 'fb2' || extension == 'pdf';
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
      state = _stateForUpdate(source, update);
    }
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
