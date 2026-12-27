import 'dart:convert';

import 'package:bokrah_retailer/app/core/database/app_database.dart';
import 'package:bokrah_retailer/app/features/sync/data/datasources/catalog_sync_remote_datasource.dart';
import 'package:bokrah_retailer/app/features/sync/data/datasources/sync_outbox_drift_datasource.dart';
import 'package:bokrah_retailer/app/features/sync/data/services/catalog_local_cache_store.dart';
import 'package:bokrah_retailer/app/features/sync/data/services/sync_engine.dart';
import 'package:bokrah_retailer/app/features/sync/domain/entities/sync_conflict.dart';
import 'package:bokrah_retailer/app/features/sync/domain/entities/sync_operation.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late AppDatabase db;
  late SharedPreferences prefs;
  late SyncOutboxDriftDataSource outbox;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    db = AppDatabase(NativeDatabase.memory());
    outbox = SyncOutboxDriftDataSource(database: db, prefs: prefs);
  });

  tearDown(() async {
    await db.close();
  });

  test('coalesces create + update into create and create + delete into no-op', () async {
    final now = DateTime(2026, 12, 27, 12, 0);
    await outbox.enqueue(
      SyncOperation(
        id: 'op1',
        idempotencyKey: 'k1',
        storeId: 1,
        entityType: SyncEntityType.item,
        operationType: SyncOperationType.create,
        localEntityId: 100,
        payload: const {'id': 100, 'name': 'Old'},
        createdAt: now,
        updatedAt: now,
      ),
    );
    await outbox.enqueue(
      SyncOperation(
        id: 'op2',
        idempotencyKey: 'k2',
        storeId: 1,
        entityType: SyncEntityType.item,
        operationType: SyncOperationType.update,
        localEntityId: 100,
        payload: const {'id': 100, 'name': 'New'},
        createdAt: now.add(const Duration(seconds: 1)),
        updatedAt: now.add(const Duration(seconds: 1)),
      ),
    );

    var ops = await outbox.getOperations(1);
    expect(ops.length, 1);
    expect(ops.first.operationType, SyncOperationType.create);
    expect(ops.first.payload['name'], 'New');

    await outbox.enqueue(
      SyncOperation(
        id: 'op3',
        idempotencyKey: 'k3',
        storeId: 1,
        entityType: SyncEntityType.item,
        operationType: SyncOperationType.delete,
        localEntityId: 100,
        payload: const {},
        createdAt: now.add(const Duration(seconds: 2)),
        updatedAt: now.add(const Duration(seconds: 2)),
      ),
    );

    ops = await outbox.getOperations(1);
    expect(ops, isEmpty);
  });

  test('isolates queues, conflicts, ID mappings, and checkpoints per store', () async {
    final now = DateTime(2026, 12, 27, 12, 0);
    await outbox.enqueue(
      SyncOperation(
        id: 's1',
        idempotencyKey: 's1',
        storeId: 1,
        entityType: SyncEntityType.item,
        operationType: SyncOperationType.create,
        localEntityId: 10,
        payload: const {'id': 10},
        createdAt: now,
        updatedAt: now,
      ),
    );
    await outbox.saveConflict(
      SyncConflict(
        operationId: 'c1',
        storeId: 1,
        entityType: SyncEntityType.item,
        localEntityId: 10,
        localPayload: const {'name': 'L'},
        serverPayload: const {'name': 'S'},
        detectedAt: now,
        reason: 'Version mismatch',
      ),
    );
    await outbox.saveIdMapping(1, SyncEntityType.item, 10, 999);
    await outbox.setLastSyncedAt(1, now);

    expect((await outbox.getOperations(1)).length, 1);
    expect(await outbox.getOperations(2), isEmpty);

    expect((await outbox.getConflicts(1)).length, 1);
    expect(await outbox.getConflicts(2), isEmpty);

    expect(await outbox.getServerId(1, SyncEntityType.item, 10), 999);
    expect(await outbox.getServerId(2, SyncEntityType.item, 10), isNull);

    expect(await outbox.getLastSyncedAt(1), now);
    expect(await outbox.getLastSyncedAt(2), isNull);

    await outbox.clearStore(1);
    expect(await outbox.getOperations(1), isEmpty);
    expect(await outbox.getConflicts(1), isEmpty);
    expect(await outbox.getIdMap(1), isEmpty);
    expect(await outbox.getLastSyncedAt(1), isNull);
  });

  test('migrates legacy SharedPreferences sync state into Drift once', () async {
    final now = DateTime(2026, 12, 27, 10, 30);
    final legacyOp = SyncOperation(
      id: 'legacy_op',
      idempotencyKey: 'legacy_key',
      storeId: 5,
      entityType: SyncEntityType.unit,
      operationType: SyncOperationType.create,
      localEntityId: 42,
      payload: const {'id': 42, 'name': 'Box'},
      createdAt: now,
      updatedAt: now,
    );
    final legacyConflict = SyncConflict(
      operationId: 'legacy_conflict',
      storeId: 5,
      entityType: SyncEntityType.item,
      localEntityId: 7,
      localPayload: const {'name': 'Local'},
      serverPayload: const {'name': 'Server'},
      detectedAt: now,
      reason: 'Legacy conflict',
    );

    await prefs.setStringList('sync_outbox_store_5', [
      json.encode(legacyOp.toMap()),
    ]);
    await prefs.setStringList('sync_conflicts_store_5', [
      json.encode(legacyConflict.toMap()),
    ]);
    await prefs.setString(
      'sync_id_map_store_5',
      json.encode({'units:42': 500}),
    );
    await prefs.setString('sync_last_at_store_5', now.toIso8601String());

    final ops = await outbox.getOperations(5);
    expect(ops.length, 1);
    expect(ops.first.id, 'legacy_op');
    expect((await outbox.getConflicts(5)).single.operationId, 'legacy_conflict');
    expect(await outbox.getServerId(5, SyncEntityType.unit, 42), 500);
    expect(await outbox.getLastSyncedAt(5), now);

    // Legacy SharedPreferences keys are cleaned up after commit
    expect(prefs.containsKey('sync_outbox_store_5'), isFalse);
    expect(prefs.containsKey('sync_conflicts_store_5'), isFalse);
    expect(prefs.containsKey('sync_id_map_store_5'), isFalse);
    expect(prefs.containsKey('sync_last_at_store_5'), isFalse);
  });

  test('works end-to-end with SyncEngine and MockCatalogSyncRemoteDataSource', () async {
    final cacheStore = CatalogLocalCacheStore(prefs: prefs);
    final engine = SyncEngine(
      outbox: outbox,
      remote: MockCatalogSyncRemoteDataSource(prefs: prefs),
      cacheStore: cacheStore,
    );

    final now = DateTime(2026, 12, 27, 12, 0);
    await engine.enqueueOperation(
      SyncOperation(
        id: 'e2e_1',
        idempotencyKey: 'e2e_1',
        storeId: 3,
        entityType: SyncEntityType.category,
        operationType: SyncOperationType.create,
        localEntityId: 11,
        payload: const {'id': 11, 'name': 'Drinks'},
        createdAt: now,
        updatedAt: now,
      ),
    );

    final summary = await engine.syncStore(3);
    expect(summary.pushedCount, 1);
    expect(summary.pendingCount, 0);
    expect(await outbox.getServerId(3, SyncEntityType.category, 11), 11);
    expect(await outbox.getLastSyncedAt(3), isNotNull);
  });
}
