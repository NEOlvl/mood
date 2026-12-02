import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:mood/data/database/tables.dart';
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Books,
    ReadingProgressEntries,
    Bookmarks,
    BestQuotes,
    AppSettingsEntries,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (migrator) async {
        await migrator.createAll();
      },
      onUpgrade: (migrator, from, to) async {
        if (from < 2) {
          await migrator.addColumn(bookmarks, bookmarks.page);
        }
        if (from < 3) {
          await migrator.addColumn(bookmarks, bookmarks.chapterTitle);
        }
        if (from < 4) {
          await migrator.addColumn(books, books.deletedAt);
          // SQLite cannot relax a NOT NULL constraint in place. Recreate the
          // bookmarks table so color becomes nullable while preserving all
          // existing rows and foreign keys.
          await migrator.alterTable(TableMigration(bookmarks));
        }
        if (from < 5) {
          // Older versions stored EPUB spine items, FB2 sections or detected
          // TXT chapters in total_locations. Those are structural counts, not
          // pages, and produced absurd values such as «1 страница». Reflowable
          // books start unknown again; the reader persists the real current
          // pagination estimate after opening them. PDF values are genuine
          // page counts and are preserved.
          await customStatement(
            "UPDATE books SET total_locations = 0 WHERE format IN ('epub', 'fb2', 'txt')",
          );
        }
      },
      beforeOpen: (details) async {
        await customStatement('PRAGMA foreign_keys = ON');
      },
    );
  }

  static QueryExecutor _openConnection() {
    return driftDatabase(
      name: 'mood',
      native: const DriftNativeOptions(
        databaseDirectory: getApplicationSupportDirectory,
      ),
    );
  }
}
