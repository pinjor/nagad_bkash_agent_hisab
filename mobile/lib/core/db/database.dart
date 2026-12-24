import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'database.g.dart';

// Local outbox + session + settings. Table and column names are the web's Dexie
// field names in snake_case (docs/architecture/data-model.md). The session token
// is NOT stored here; it lives in secure storage (TokenStore).

@DataClassName('TxnRow')
class Transactions extends Table {
  TextColumn get id => text()();
  TextColumn get txnType => text()();
  IntColumn get amountPaisa => integer()();
  TextColumn get date => text()();
  TextColumn get status => text().withDefault(const Constant('active'))();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  TextColumn get deviceId => text()();
  BoolColumn get synced => boolean().withDefault(const Constant(false))();
  IntColumn get version => integer().withDefault(const Constant(1))();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();
  TextColumn get voidReason => text().nullable()();
  TextColumn get phone => text().withDefault(const Constant(''))();
  TextColumn get party => text().withDefault(const Constant(''))();
  TextColumn get writer => text().withDefault(const Constant(''))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('LegRow')
class TxnLegs extends Table {
  TextColumn get id => text()();
  TextColumn get txnId => text()();
  TextColumn get pocketId => text()();
  IntColumn get amountPaisa => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('PersonRow')
class People extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get phone => text().withDefault(const Constant(''))();
  TextColumn get writer => text().withDefault(const Constant(''))();
  IntColumn get createdAt => integer()();
  BoolColumn get synced => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('LoanRow')
class Loans extends Table {
  TextColumn get id => text()();
  TextColumn get personId => text()();
  TextColumn get direction => text()();
  IntColumn get principalPaisa => integer()();
  TextColumn get pocketId => text()();
  IntColumn get openedAt => integer()();
  IntColumn get dueAt => integer().nullable()();
  TextColumn get status => text().withDefault(const Constant('open'))();
  BoolColumn get synced => boolean().withDefault(const Constant(false))();
  TextColumn get writer => text().withDefault(const Constant(''))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('LoanEventRow')
class LoanEvents extends Table {
  TextColumn get id => text()();
  TextColumn get loanId => text()();
  TextColumn get type => text()();
  IntColumn get amountPaisa => integer()();
  IntColumn get at => integer()();
  TextColumn get note => text().nullable()();
  BoolColumn get synced => boolean().withDefault(const Constant(false))();
  TextColumn get writer => text().withDefault(const Constant(''))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('SessionRow')
class Session extends Table {
  TextColumn get id => text().withDefault(const Constant('main'))();
  TextColumn get role => text()();
  TextColumn get userId => text()();
  TextColumn get shopId => text()();
  TextColumn get name => text()();
  TextColumn get phone => text().withDefault(const Constant(''))();
  TextColumn get shopName => text()();
  TextColumn get deviceId => text()();

  @override
  String get tableName => 'session';

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('SettingsRow')
class Settings extends Table {
  TextColumn get id => text().withDefault(const Constant('main'))();
  TextColumn get shopName => text().withDefault(const Constant('আমার দোকান'))();
  TextColumn get shopId => text().nullable()();
  TextColumn get ownerName => text().withDefault(const Constant(''))();
  TextColumn get digits => text().withDefault(const Constant('bn'))();
  BoolColumn get configured => boolean().withDefault(const Constant(false))();

  /// The server copy (`LedgerCache`) as JSON, like the web's `settings.main.cache`.
  TextColumn get cacheJson => text().nullable()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(tables: [Transactions, TxnLegs, People, Loans, LoanEvents, Session, Settings])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// The on-device database file.
  factory AppDatabase.open() => AppDatabase(driftDatabase(name: 'hisab360'));

  /// An in-memory database for tests.
  factory AppDatabase.memory() => AppDatabase(NativeDatabase.memory());

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        beforeOpen: (details) async {
          // Same as the web's initialize(): make sure settings.main exists.
          await into(settings).insert(
            SettingsCompanion.insert(updatedAt: DateTime.now().millisecondsSinceEpoch),
            mode: InsertMode.insertOrIgnore,
          );
        },
      );
}
