import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mood/data/database/app_database.dart';

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase();
  ref.onDispose(database.close);
  return database;
});
