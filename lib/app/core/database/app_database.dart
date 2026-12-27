import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

/// Local SQLite table for Companies & Brands.
@DataClassName('CompanyRow')
class Companies extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get arabicName => text()();
  TextColumn get englishName => text()();
  TextColumn get brandsJson => text().withDefault(const Constant('[]'))();
  TextColumn get image => text().nullable()();
  BlobColumn get imageBytes => blob().nullable()();
  TextColumn get code => text().nullable()();
  TextColumn get description => text().nullable()();
  TextColumn get website => text().nullable()();
  TextColumn get email => text().nullable()();
  TextColumn get phone => text().nullable()();
  TextColumn get address => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();
}

/// Local SQLite table for Departments.
@DataClassName('DepartmentRow')
class Departments extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get code => text().nullable()();
  TextColumn get description => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();
}

/// Local SQLite table for store-scoped offline sync outbox operations.
@DataClassName('SyncOutboxRow')
class SyncOutboxEntries extends Table {
  TextColumn get id => text()();
  TextColumn get idempotencyKey => text()();
  IntColumn get storeId => integer()();
  TextColumn get entityType => text()();
  TextColumn get operationType => text()();
  IntColumn get localEntityId => integer()();
  TextColumn get payloadJson => text().withDefault(const Constant('{}'))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  IntColumn get retryCount => integer().withDefault(const Constant(0))();
  DateTimeColumn get nextRetryAt => dateTime().nullable()();
  TextColumn get lastError => text().nullable()();
  TextColumn get status => text()();
  IntColumn get baseVersion => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Local SQLite table for unresolved store synchronization conflicts.
@DataClassName('SyncConflictRow')
class SyncConflictEntries extends Table {
  TextColumn get operationId => text()();
  IntColumn get storeId => integer()();
  TextColumn get entityType => text()();
  IntColumn get localEntityId => integer()();
  TextColumn get localPayloadJson => text().withDefault(const Constant('{}'))();
  TextColumn get serverPayloadJson => text().withDefault(const Constant('{}'))();
  DateTimeColumn get detectedAt => dateTime()();
  TextColumn get reason => text()();

  @override
  Set<Column> get primaryKey => {operationId};
}

/// Local SQLite table mapping local entity IDs to server-assigned IDs per store.
@DataClassName('SyncIdMappingRow')
class SyncIdMappings extends Table {
  IntColumn get storeId => integer()();
  TextColumn get entityType => text()();
  IntColumn get localId => integer()();
  IntColumn get serverId => integer()();

  @override
  Set<Column> get primaryKey => {storeId, entityType, localId};
}

/// Local SQLite table tracking the last successful sync checkpoint per store.
@DataClassName('SyncCheckpointRow')
class SyncCheckpoints extends Table {
  IntColumn get storeId => integer()();
  DateTimeColumn get lastSyncedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {storeId};
}

@DriftDatabase(
  tables: [
    Companies,
    Departments,
    SyncOutboxEntries,
    SyncConflictEntries,
    SyncIdMappings,
    SyncCheckpoints,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  factory AppDatabase.open() {
    return AppDatabase(_openConnection());
  }

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) => m.createAll(),
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.addColumn(companies, companies.imageBytes);
          }
          if (from < 3) {
            await m.createTable(departments);
          }
          if (from < 4) {
            await m.createTable(syncOutboxEntries);
            await m.createTable(syncConflictEntries);
            await m.createTable(syncIdMappings);
            await m.createTable(syncCheckpoints);
          }
        },
      );
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'bokrah_retailer.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
