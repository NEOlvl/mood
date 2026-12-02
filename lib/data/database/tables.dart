import 'package:drift/drift.dart';

class Books extends Table {
  TextColumn get id => text()();
  TextColumn get contentHash => text().named('hash')();
  TextColumn get title => text()();
  TextColumn get author => text()();
  TextColumn get format => text()();
  TextColumn get filePath => text()();
  TextColumn get coverPath => text().nullable()();
  DateTimeColumn get addedAt => dateTime()();
  DateTimeColumn get lastOpenedAt => dateTime().nullable()();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  BoolColumn get isFavorite => boolean().withDefault(const Constant(false))();
  IntColumn get rating => integer().withDefault(const Constant(0))();
  IntColumn get totalLocations => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class ReadingProgressEntries extends Table {
  TextColumn get bookId =>
      text().references(Books, #id, onDelete: KeyAction.cascade)();
  TextColumn get location => text()();
  RealColumn get percent => real().withDefault(const Constant(0.0))();
  IntColumn get chapterIndex => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {bookId};
}

class Bookmarks extends Table {
  TextColumn get id => text()();
  TextColumn get bookId =>
      text().references(Books, #id, onDelete: KeyAction.cascade)();
  IntColumn get chapterIndex => integer()();
  TextColumn get location => text()();
  TextColumn get quoteText => text().nullable()();
  TextColumn get note => text().nullable()();
  TextColumn get title => text().nullable()();

  /// Null means the classic unified bookmark color (#A24F5E).
  TextColumn get color => text().nullable()();
  IntColumn get page => integer().nullable()();
  TextColumn get chapterTitle => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class BestQuotes extends Table {
  TextColumn get id => text()();
  TextColumn get bookId =>
      text().references(Books, #id, onDelete: KeyAction.cascade)();
  TextColumn get bookmarkId =>
      text().unique().references(Bookmarks, #id, onDelete: KeyAction.cascade)();
  IntColumn get position => integer()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

class AppSettingsEntries extends Table {
  TextColumn get settingsKey => text().named('key')();
  TextColumn get settingsValue => text().named('value')();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {settingsKey};
}
