---
name: mood-db-migrations
description: Design and verify Drift schema migrations while protecting Mood user data, bookmarks, progress, quotes, settings, and referential integrity
allowed-tools:
  - read
  - grep
  - glob
  - exec
  - edit
triggers:
  - user
  - model
---

# Mood database and migration playbook

Use this skill for Drift schema changes, migrations, repository data integrity, backup/restore data shape, or anything that can affect stored user data.

## Key files

- Schema: `lib/data/database/tables.dart`
- Database/migrations: `lib/data/database/app_database.dart`
- Generated code: `lib/data/database/app_database.g.dart`
- Migration tests: `test/app_database_test.dart`
- Repository tests: `test/library_repositories_test.dart`, `test/best_quote_repository_test.dart`

## Data protection principles

1. User data is more important than schema elegance. Bookmarks, notes, quotes, ratings, progress, and settings must survive migrations.
2. Prefer additive migrations. Recreate tables only when SQLite constraints require it, and preserve every row and foreign key explicitly.
3. Never use destructive migration shortcuts such as dropping user tables because a migration is inconvenient.
4. Keep soft-delete semantics intact: `Books.deletedAt` exists for a reason; do not bypass it with hard deletion unless the feature explicitly requires permanent deletion.
5. Enable foreign keys before opening (`PRAGMA foreign_keys = ON`) and preserve cascade behavior deliberately.
6. Location fields are format-specific semantic data, not display-only text. Do not rewrite them unless the migration preserves meaning.

## Migration workflow

1. Inspect the current `schemaVersion` and every existing migration branch in `app_database.dart`.
2. Make the schema change in `tables.dart`.
3. Increment `schemaVersion` exactly once per released schema change set.
4. Add an `if (from < N>)` upgrade branch. Never alter old branches after they have shipped unless correcting a migration bug in an unreleased version.
5. Run `dart run build_runner build` and inspect generated differences.
6. Add or update a migration test that starts from a realistic old raw SQLite schema, inserts representative user rows, opens `AppDatabase`, and proves the rows survive.
7. Test repository behavior after migration, not only table shape.
8. Consider backup/restore compatibility if the exported JSON shape or semantics change.

## Verification

```sh
dart run build_runner build
flutter test test/app_database_test.dart
flutter test test/library_repositories_test.dart
flutter test test/best_quote_repository_test.dart
flutter analyze
```

If a migration cannot be tested fully, say exactly what was not proven. Do not describe a migration as safe merely because the app starts.
