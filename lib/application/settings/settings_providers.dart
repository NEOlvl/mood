import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mood/application/library/library_providers.dart';
import 'package:mood/data/backup/backup_service.dart';
import 'package:mood/data/settings/storage_service.dart';
import 'package:path_provider/path_provider.dart';

final backupServiceProvider = Provider<BackupService>((ref) {
  return BackupService(
    libraryRepository: ref.watch(libraryRepositoryProvider),
    bookmarkRepository: ref.watch(bookmarkRepositoryProvider),
    bestQuoteRepository: ref.watch(bestQuoteRepositoryProvider),
  );
});

final storageServiceProvider = FutureProvider<StorageService>((ref) async {
  return StorageService(
    supportDirectory: await getApplicationSupportDirectory(),
    cacheDirectory: await getTemporaryDirectory(),
  );
});

final storageUsageProvider = FutureProvider<StorageUsage>((ref) async {
  final service = await ref.watch(storageServiceProvider.future);
  return service.computeUsage();
});

/// Platform file picking/saving for backup export/import, abstracted so
/// widget tests can substitute a fake.
abstract interface class BackupFileGateway {
  /// Returns true when the user picked a destination.
  Future<bool> saveBackup(String fileName, String jsonContent);

  /// Returns the picked file's text content, null when cancelled.
  Future<String?> pickBackup();
}

class SystemBackupFileGateway implements BackupFileGateway {
  const SystemBackupFileGateway();

  @override
  Future<bool> saveBackup(String fileName, String jsonContent) async {
    final saved = await FilePicker.saveFile(
      fileName: fileName,
      bytes: utf8.encode(jsonContent),
    );
    return saved != null;
  }

  @override
  Future<String?> pickBackup() async {
    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    final path = picked.firstOrNull?.path;
    if (path == null) {
      return null;
    }
    return File(path).readAsString();
  }
}

final backupFileGatewayProvider = Provider<BackupFileGateway>((ref) {
  return const SystemBackupFileGateway();
});
