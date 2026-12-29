import '../l10n/stored.dart';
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
  // v3 (ADR-0017): the loan or repayment this money entry belongs to.
  TextColumn get loanId => text().nullable()();
  TextColumn get loanEventId => text().nullable()();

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
  TextColumn get shopName => text().withDefault(const Constant(storedShopDefault))();
  TextColumn get shopId => text().nullable()();
  TextColumn get ownerName => text().withDefault(const Constant(''))();
  TextColumn get digits => text().withDefault(const Constant('bn'))();

  /// থিম on this phone: `light` (default), `dark` or `system` (v4, ADR-0025).
  TextColumn get theme => text().withDefault(const Constant('light'))();

  /// ভাষা of the logged-in account: `bn`, `bn-en` or `en`; null follows [digits] (v5, ADR-0026).
  TextColumn get lang => text().nullable()();

  /// A ভাষা choice not yet sent to the account (v5).
  BoolColumn get langPending => boolean().withDefault(const Constant(false))();
  BoolColumn get configured => boolean().withDefault(const Constant(false))();

  /// The server copy (`LedgerCache`) as JSON, like the web's `settings.main.cache`.
  TextColumn get cacheJson => text().nullable()();

  /// The last fetched তথ্য list (`GET /api/info` records) as JSON, for offline (v2).
  TextColumn get infoJson => text().nullable()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// A তথ্য record, sent with its entry in /api/sync (BR-36, sync-protocol §6).
@DataClassName('TxnInfoRow')
class TxnInfo extends Table {
  TextColumn get txnId => text()();
  TextColumn get phone => text()();
  TextColumn get name => text()();
  TextColumn get address => text().withDefault(const Constant(''))();
  TextColumn get remarks => text().withDefault(const Constant(''))();
  IntColumn get createdAt => integer()();
  TextColumn get writer => text().withDefault(const Constant(''))();

  @override
  String get tableName => 'txn_info';

  @override
  Set<Column> get primaryKey => {txnId};
}

/// A customer photo waiting for `PUT /api/photos/{id}` (sync-protocol §6a).
@DataClassName('PhotoRow')
class Photos extends Table {
  TextColumn get id => text()();
  TextColumn get phone => text()();
  TextColumn get kind => text()();
  TextColumn get contentType => text()();
  BlobColumn get bytes => blob()();
  IntColumn get createdAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(tables: [Transactions, TxnLegs, People, Loans, LoanEvents, Session, Settings, TxnInfo, Photos])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// The on-device database file.
  factory AppDatabase.open() => AppDatabase(driftDatabase(name: 'hisab360'));

  /// An in-memory database for tests.
  factory AppDatabase.memory() => AppDatabase(NativeDatabase.memory());

  @override
  int get schemaVersion => 5;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            // v2: তথ্য (ADR-0013)
            await m.createTable(txnInfo);
            await m.createTable(photos);
            await m.addColumn(settings, settings.infoJson);
          }
          if (from < 3) {
            // v3: loan links on outbox money entries (ADR-0017)
            await m.addColumn(transactions, transactions.loanId);
            await m.addColumn(transactions, transactions.loanEventId);
          }
          if (from < 4) {
            // v4: থিম per phone (ADR-0025)
            await m.addColumn(settings, settings.theme);
          }
          if (from < 5) {
            // v5: ভাষা per person (ADR-0026)
            await m.addColumn(settings, settings.lang);
            await m.addColumn(settings, settings.langPending);
          }
        },
        beforeOpen: (details) async {
          // Same as the web's initialize(): make sure settings.main exists.
          await into(settings).insert(
            SettingsCompanion.insert(updatedAt: DateTime.now().millisecondsSinceEpoch),
            mode: InsertMode.insertOrIgnore,
          );
        },
      );
}
