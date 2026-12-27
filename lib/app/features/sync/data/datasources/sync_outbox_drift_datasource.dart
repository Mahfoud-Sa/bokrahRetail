import 'dart:convert';

import 'package:bokrah_retailer/app/core/database/app_database.dart';
import 'package:bokrah_retailer/app/features/sync/data/datasources/sync_outbox_local_datasource.dart';
import 'package:bokrah_retailer/app/features/sync/domain/entities/sync_conflict.dart';
import 'package:bokrah_retailer/app/features/sync/domain/entities/sync_operation.dart';
import 'package:drift/drift.dart';

/// Drift/SQLite-backed implementation of [SyncOutboxLocalDataSource].
///
/// Stores outbox operations, conflicts, ID mappings, and sync checkpoints
/// atomically in SQLite transactions. Performs a safe one-time migration from
/// legacy `SharedPreferences` keys per store so no pending changes are lost.
class SyncOutboxDriftDataSource extends SyncOutboxLocalDataSource {
  final AppDatabase _db;
  final Set<int> _migratedStores = {};

  SyncOutboxDriftDataSource({
    required AppDatabase database,
    super.prefs,
  }) : _db = database;

  String _outboxKey(int storeId) => 'sync_outbox_store_$storeId';
  String _conflictsKey(int storeId) => 'sync_conflicts_store_$storeId';
  String _idMapKey(int storeId) => 'sync_id_map_store_$storeId';
  String _lastSyncKey(int storeId) => 'sync_last_at_store_$storeId';

  Future<void> _ensureMigrated(int storeId) async {
    if (_migratedStores.contains(storeId)) return;

    final prefs = await prefsInstance;
    final hasOutbox = prefs.containsKey(_outboxKey(storeId));
    final hasConflicts = prefs.containsKey(_conflictsKey(storeId));
    final hasIdMap = prefs.containsKey(_idMapKey(storeId));
    final hasLastSync = prefs.containsKey(_lastSyncKey(storeId));

    if (!hasOutbox && !hasConflicts && !hasIdMap && !hasLastSync) {
      _migratedStores.add(storeId);
      return;
    }

    await _db.transaction(() async {
      if (hasOutbox) {
        final rawOps = prefs.getStringList(_outboxKey(storeId)) ?? const [];
        for (final raw in rawOps) {
          final op = SyncOperation.fromMap(
            json.decode(raw) as Map<String, dynamic>,
          );
          await _db
              .into(_db.syncOutboxEntries)
              .insert(_operationToCompanion(op), mode: InsertMode.insertOrIgnore);
        }
      }

      if (hasConflicts) {
        final rawConflicts =
            prefs.getStringList(_conflictsKey(storeId)) ?? const [];
        for (final raw in rawConflicts) {
          final conflict = SyncConflict.fromMap(
            json.decode(raw) as Map<String, dynamic>,
          );
          await _db.into(_db.syncConflictEntries).insert(
                _conflictToCompanion(conflict),
                mode: InsertMode.insertOrIgnore,
              );
        }
      }

      if (hasIdMap) {
        final rawMap = prefs.getString(_idMapKey(storeId));
        if (rawMap != null && rawMap.isNotEmpty) {
          final decoded = json.decode(rawMap) as Map<String, dynamic>;
          for (final entry in decoded.entries) {
            final separator = entry.key.indexOf(':');
            if (separator <= 0) continue;
            final entityType = entry.key.substring(0, separator);
            final localId = int.tryParse(entry.key.substring(separator + 1));
            final serverId = (entry.value as num?)?.toInt();
            if (localId == null || serverId == null) continue;
            await _db.into(_db.syncIdMappings).insert(
                  SyncIdMappingsCompanion.insert(
                    storeId: storeId,
                    entityType: entityType,
                    localId: localId,
                    serverId: serverId,
                  ),
                  mode: InsertMode.insertOrIgnore,
                );
          }
        }
      }

      if (hasLastSync) {
        final rawTs = prefs.getString(_lastSyncKey(storeId));
        final parsed = rawTs != null ? DateTime.tryParse(rawTs) : null;
        if (parsed != null) {
          await _db.into(_db.syncCheckpoints).insert(
                SyncCheckpointsCompanion.insert(
                  storeId: Value(storeId),
                  lastSyncedAt: parsed,
                ),
                mode: InsertMode.insertOrIgnore,
              );
        }
      }
    });

    // Clear legacy SharedPreferences keys only after the Drift transaction commits.
    if (hasOutbox) await prefs.remove(_outboxKey(storeId));
    if (hasConflicts) await prefs.remove(_conflictsKey(storeId));
    if (hasIdMap) await prefs.remove(_idMapKey(storeId));
    if (hasLastSync) await prefs.remove(_lastSyncKey(storeId));
    _migratedStores.add(storeId);
  }

  @override
  Future<List<SyncOperation>> getOperations(int storeId) async {
    await _ensureMigrated(storeId);
    final rows = await (_db.select(_db.syncOutboxEntries)
          ..where((t) => t.storeId.equals(storeId)))
        .get();
    final ops = rows.map(_operationFromRow).toList();
    ops.sort((a, b) {
      final orderCmp =
          a.entityType.dependencyOrder.compareTo(b.entityType.dependencyOrder);
      if (orderCmp != 0) return orderCmp;
      return a.createdAt.compareTo(b.createdAt);
    });
    return ops;
  }

  @override
  Future<void> enqueue(SyncOperation operation) async {
    await _ensureMigrated(operation.storeId);
    await _db.transaction(() async {
      final existingRows = await (_db.select(_db.syncOutboxEntries)
            ..where(
              (t) =>
                  t.storeId.equals(operation.storeId) &
                  t.entityType.equals(operation.entityType.wireName) &
                  t.localEntityId.equals(operation.localEntityId) &
                  t.status.isNotValue(SyncOperationStatus.conflict.name),
            ))
          .get();

      if (existingRows.isEmpty) {
        await _db.into(_db.syncOutboxEntries).insert(
              _operationToCompanion(operation),
              mode: InsertMode.insertOrReplace,
            );
        return;
      }

      final existing = _operationFromRow(existingRows.first);

      if (existing.operationType == SyncOperationType.create) {
        if (operation.operationType == SyncOperationType.delete) {
          // Never pushed to server -> drop the pending create altogether.
          await (_db.delete(_db.syncOutboxEntries)
                ..where((t) => t.id.equals(existing.id)))
              .go();
        } else {
          final merged = existing.copyWith(
            payload: operation.payload,
            updatedAt: operation.updatedAt,
            status: SyncOperationStatus.pending,
            clearNextRetryAt: true,
            clearLastError: true,
          );
          await _db.into(_db.syncOutboxEntries).insert(
                _operationToCompanion(merged),
                mode: InsertMode.insertOrReplace,
              );
        }
      } else if (existing.operationType == SyncOperationType.update) {
        final merged = existing.copyWith(
          operationType: operation.operationType == SyncOperationType.delete
              ? SyncOperationType.delete
              : SyncOperationType.update,
          payload: operation.payload,
          updatedAt: operation.updatedAt,
          status: SyncOperationStatus.pending,
          clearNextRetryAt: true,
          clearLastError: true,
        );
        await _db.into(_db.syncOutboxEntries).insert(
              _operationToCompanion(merged),
              mode: InsertMode.insertOrReplace,
            );
      } else {
        await (_db.delete(_db.syncOutboxEntries)
              ..where((t) => t.id.equals(existing.id)))
            .go();
        await _db.into(_db.syncOutboxEntries).insert(
              _operationToCompanion(operation),
              mode: InsertMode.insertOrReplace,
            );
      }
    });
  }

  @override
  Future<void> updateOperation(SyncOperation operation) async {
    await _ensureMigrated(operation.storeId);
    await (_db.update(_db.syncOutboxEntries)
          ..where((t) => t.id.equals(operation.id)))
        .write(_operationToCompanion(operation));
  }

  @override
  Future<void> removeOperation(int storeId, String operationId) async {
    await _ensureMigrated(storeId);
    await (_db.delete(_db.syncOutboxEntries)
          ..where((t) => t.storeId.equals(storeId) & t.id.equals(operationId)))
        .go();
  }

  @override
  Future<List<SyncConflict>> getConflicts(int storeId) async {
    await _ensureMigrated(storeId);
    final rows = await (_db.select(_db.syncConflictEntries)
          ..where((t) => t.storeId.equals(storeId)))
        .get();
    return rows.map(_conflictFromRow).toList();
  }

  @override
  Future<void> saveConflict(SyncConflict conflict) async {
    await _ensureMigrated(conflict.storeId);
    await _db.into(_db.syncConflictEntries).insert(
          _conflictToCompanion(conflict),
          mode: InsertMode.insertOrReplace,
        );
  }

  @override
  Future<void> removeConflict(int storeId, String operationId) async {
    await _ensureMigrated(storeId);
    await (_db.delete(_db.syncConflictEntries)
          ..where(
            (t) =>
                t.storeId.equals(storeId) & t.operationId.equals(operationId),
          ))
        .go();
  }

  @override
  Future<Map<String, int>> getIdMap(int storeId) async {
    await _ensureMigrated(storeId);
    final rows = await (_db.select(_db.syncIdMappings)
          ..where((t) => t.storeId.equals(storeId)))
        .get();
    return {
      for (final row in rows) '${row.entityType}:${row.localId}': row.serverId,
    };
  }

  @override
  Future<void> saveIdMapping(
    int storeId,
    SyncEntityType entityType,
    int localId,
    int serverId,
  ) async {
    await _ensureMigrated(storeId);
    await _db.into(_db.syncIdMappings).insert(
          SyncIdMappingsCompanion.insert(
            storeId: storeId,
            entityType: entityType.wireName,
            localId: localId,
            serverId: serverId,
          ),
          mode: InsertMode.insertOrReplace,
        );
  }

  @override
  Future<int?> getServerId(
    int storeId,
    SyncEntityType entityType,
    int localId,
  ) async {
    await _ensureMigrated(storeId);
    final row = await (_db.select(_db.syncIdMappings)
          ..where(
            (t) =>
                t.storeId.equals(storeId) &
                t.entityType.equals(entityType.wireName) &
                t.localId.equals(localId),
          ))
        .getSingleOrNull();
    return row?.serverId;
  }

  @override
  Future<DateTime?> getLastSyncedAt(int storeId) async {
    await _ensureMigrated(storeId);
    final row = await (_db.select(_db.syncCheckpoints)
          ..where((t) => t.storeId.equals(storeId)))
        .getSingleOrNull();
    return row?.lastSyncedAt;
  }

  @override
  Future<void> setLastSyncedAt(int storeId, DateTime timestamp) async {
    await _ensureMigrated(storeId);
    await _db.into(_db.syncCheckpoints).insert(
          SyncCheckpointsCompanion.insert(
            storeId: Value(storeId),
            lastSyncedAt: timestamp,
          ),
          mode: InsertMode.insertOrReplace,
        );
  }

  @override
  Future<void> clearStore(int storeId) async {
    await _ensureMigrated(storeId);
    await _db.transaction(() async {
      await (_db.delete(_db.syncOutboxEntries)
            ..where((t) => t.storeId.equals(storeId)))
          .go();
      await (_db.delete(_db.syncConflictEntries)
            ..where((t) => t.storeId.equals(storeId)))
          .go();
      await (_db.delete(_db.syncIdMappings)
            ..where((t) => t.storeId.equals(storeId)))
          .go();
      await (_db.delete(_db.syncCheckpoints)
            ..where((t) => t.storeId.equals(storeId)))
          .go();
    });
  }

  SyncOperation _operationFromRow(SyncOutboxRow row) {
    return SyncOperation(
      id: row.id,
      idempotencyKey: row.idempotencyKey,
      storeId: row.storeId,
      entityType: SyncEntityType.fromWireName(row.entityType),
      operationType: SyncOperationType.fromName(row.operationType),
      localEntityId: row.localEntityId,
      payload: Map<String, dynamic>.from(
        json.decode(row.payloadJson) as Map? ?? const {},
      ),
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      retryCount: row.retryCount,
      nextRetryAt: row.nextRetryAt,
      lastError: row.lastError,
      status: SyncOperationStatus.fromName(row.status),
      baseVersion: row.baseVersion,
    );
  }

  SyncOutboxEntriesCompanion _operationToCompanion(SyncOperation op) {
    return SyncOutboxEntriesCompanion(
      id: Value(op.id),
      idempotencyKey: Value(op.idempotencyKey),
      storeId: Value(op.storeId),
      entityType: Value(op.entityType.wireName),
      operationType: Value(op.operationType.name),
      localEntityId: Value(op.localEntityId),
      payloadJson: Value(json.encode(op.payload)),
      createdAt: Value(op.createdAt),
      updatedAt: Value(op.updatedAt),
      retryCount: Value(op.retryCount),
      nextRetryAt: Value(op.nextRetryAt),
      lastError: Value(op.lastError),
      status: Value(op.status.name),
      baseVersion: Value(op.baseVersion),
    );
  }

  SyncConflict _conflictFromRow(SyncConflictRow row) {
    return SyncConflict(
      operationId: row.operationId,
      storeId: row.storeId,
      entityType: SyncEntityType.fromWireName(row.entityType),
      localEntityId: row.localEntityId,
      localPayload: Map<String, dynamic>.from(
        json.decode(row.localPayloadJson) as Map? ?? const {},
      ),
      serverPayload: Map<String, dynamic>.from(
        json.decode(row.serverPayloadJson) as Map? ?? const {},
      ),
      detectedAt: row.detectedAt,
      reason: row.reason,
    );
  }

  SyncConflictEntriesCompanion _conflictToCompanion(SyncConflict c) {
    return SyncConflictEntriesCompanion(
      operationId: Value(c.operationId),
      storeId: Value(c.storeId),
      entityType: Value(c.entityType.wireName),
      localEntityId: Value(c.localEntityId),
      localPayloadJson: Value(json.encode(c.localPayload)),
      serverPayloadJson: Value(json.encode(c.serverPayload)),
      detectedAt: Value(c.detectedAt),
      reason: Value(c.reason),
    );
  }
}
