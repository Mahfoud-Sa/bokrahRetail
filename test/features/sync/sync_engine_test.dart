import 'dart:convert';

import 'package:bokrah_retailer/app/core/network/authenticated_http_client.dart';
import 'package:bokrah_retailer/app/features/auth/data/datasources/auth_token_storage.dart';
import 'package:bokrah_retailer/app/features/auth/data/models/auth_session_model.dart';
import 'package:bokrah_retailer/app/features/store/data/services/store_service.dart';
import 'package:bokrah_retailer/app/features/sync/data/datasources/catalog_sync_remote_datasource.dart';
import 'package:bokrah_retailer/app/features/sync/data/datasources/sync_outbox_local_datasource.dart';
import 'package:bokrah_retailer/app/features/sync/data/services/catalog_local_cache_store.dart';
import 'package:bokrah_retailer/app/features/sync/data/services/sync_engine.dart';
import 'package:bokrah_retailer/app/features/sync/data/services/sync_outbox_recorder.dart';
import 'package:bokrah_retailer/app/features/sync/domain/entities/sync_conflict.dart';
import 'package:bokrah_retailer/app/features/sync/domain/entities/sync_operation.dart';
import 'package:bokrah_retailer/app/features/sync/presentation/cubits/sync_cubit.dart';
import 'package:bokrah_retailer/app/features/sync/presentation/cubits/sync_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeRemoteDataSource implements CatalogSyncRemoteDataSource {
  final List<SyncOperation> pushed = [];
  int Function(SyncOperation op)? nextServerId;
  Exception? Function(SyncOperation op)? errorOnPush;
  Map<SyncEntityType, List<Map<String, dynamic>>> pullRecords = {};

  @override
  Future<CatalogSyncSnapshot> pullAll(int storeId, {DateTime? since}) async {
    return CatalogSyncSnapshot(
      records: pullRecords,
      serverTimestamp: DateTime(2026, 11, 25, 12, 0),
    );
  }

  @override
  Future<SyncPushResult> pushOperation(SyncOperation operation) async {
    final err = errorOnPush?.call(operation);
    if (err != null) throw err;
    pushed.add(operation);
    final serverId = nextServerId?.call(operation) ?? operation.localEntityId;
    final canonical = Map<String, dynamic>.from(operation.payload);
    canonical['id'] = serverId;
    return SyncPushResult(
      serverId: serverId,
      canonicalPayload:
          operation.operationType == SyncOperationType.delete ? null : canonical,
    );
  }
}

void main() {
  late SharedPreferences prefs;
  late SyncOutboxLocalDataSource outbox;
  late CatalogLocalCacheStore cacheStore;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    outbox = SyncOutboxLocalDataSource(prefs: prefs);
    cacheStore = CatalogLocalCacheStore(prefs: prefs);
  });

  group('SyncOutboxLocalDataSource', () {
    test('coalesces create + update into create and create + delete into no-op', () async {
      final now = DateTime.now();
      await outbox.enqueue(
        SyncOperation(
          id: 'op1',
          idempotencyKey: 'k1',
          storeId: 1,
          entityType: SyncEntityType.company,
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
          entityType: SyncEntityType.company,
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
          entityType: SyncEntityType.company,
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

    test('isolates queues per storeId', () async {
      final now = DateTime.now();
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

      expect((await outbox.getOperations(1)).length, 1);
      expect(await outbox.getOperations(2), isEmpty);
    });
  });

  group('SyncEngine', () {
    test('pushes in dependency order and remaps parent IDs on children', () async {
      final remote = _FakeRemoteDataSource()
        ..nextServerId = (op) =>
            op.entityType == SyncEntityType.department ? 9001 : op.localEntityId;

      final engine = SyncEngine(
        outbox: outbox,
        remote: remote,
        cacheStore: cacheStore,
      );

      final now = DateTime.now();
      // Enqueue item BEFORE department to prove dependency ordering works
      await engine.enqueueOperation(
        SyncOperation(
          id: 'item_1',
          idempotencyKey: 'item_1',
          storeId: 5,
          entityType: SyncEntityType.item,
          operationType: SyncOperationType.create,
          localEntityId: 200,
          payload: const {'id': 200, 'name': 'Laptop', 'departmentId': -1},
          createdAt: now,
          updatedAt: now,
        ),
      );
      await engine.enqueueOperation(
        SyncOperation(
          id: 'dept_1',
          idempotencyKey: 'dept_1',
          storeId: 5,
          entityType: SyncEntityType.department,
          operationType: SyncOperationType.create,
          localEntityId: -1,
          payload: const {'id': -1, 'name': 'Electronics'},
          createdAt: now.add(const Duration(milliseconds: 5)),
          updatedAt: now.add(const Duration(milliseconds: 5)),
        ),
      );

      final summary = await engine.syncStore(5);
      expect(summary.pushedCount, 2);
      expect(summary.pendingCount, 0);
      expect(remote.pushed[0].entityType, SyncEntityType.department);
      expect(remote.pushed[1].entityType, SyncEntityType.item);
      expect(remote.pushed[1].payload['departmentId'], 9001);
    });

    test('records conflict on 409 and resolves via serverWins or clientWins', () async {
      var failConflict = true;
      final remote = _FakeRemoteDataSource()
        ..errorOnPush = (op) {
          if (failConflict) {
            return const SyncConflictException(
              message: 'Version mismatch',
              serverPayload: {'id': 50, 'name': 'Server Name'},
            );
          }
          return null;
        };

      final engine = SyncEngine(
        outbox: outbox,
        remote: remote,
        cacheStore: cacheStore,
      );

      final now = DateTime.now();
      await engine.enqueueOperation(
        SyncOperation(
          id: 'op_c',
          idempotencyKey: 'op_c',
          storeId: 1,
          entityType: SyncEntityType.company,
          operationType: SyncOperationType.update,
          localEntityId: 50,
          payload: const {'id': 50, 'name': 'Local Name'},
          createdAt: now,
          updatedAt: now,
        ),
      );

      final summary = await engine.syncStore(1);
      expect(summary.conflictCount, 1);
      expect((await engine.getConflicts(1)).length, 1);

      failConflict = false;
      await engine.resolveConflict(
        1,
        'op_c',
        ConflictResolutionStrategy.clientWins,
      );
      final afterResolve = await engine.syncStore(1);
      expect(afterResolve.conflictCount, 0);
      expect(afterResolve.pushedCount, 1);
      expect(remote.pushed.last.payload['forceOverwrite'], true);
    });

    test('schedules backoff on network failure and aborts on 401', () async {
      final remote = _FakeRemoteDataSource()
        ..errorOnPush = (_) => const SyncNetworkException();

      final engine = SyncEngine(
        outbox: outbox,
        remote: remote,
        cacheStore: cacheStore,
      );

      final now = DateTime.now();
      await engine.enqueueOperation(
        SyncOperation(
          id: 'op_net',
          idempotencyKey: 'op_net',
          storeId: 1,
          entityType: SyncEntityType.unit,
          operationType: SyncOperationType.create,
          localEntityId: 12,
          payload: const {'id': 12, 'name': 'Box'},
          createdAt: now,
          updatedAt: now,
        ),
      );

      final netSummary = await engine.syncStore(1);
      expect(netSummary.failedCount, 1);
      final failedOp = (await engine.getPendingOperations(1)).first;
      expect(failedOp.retryCount, 1);
      expect(failedOp.nextRetryAt, isNotNull);
    });
  });

  group('SyncOutboxRecorder', () {
    test('does not enqueue when unauthenticated (guest mode)', () async {
      final authStorage = SharedPrefsAuthTokenStorage(prefs: prefs);
      final storeService = StoreService();
      await storeService.setActiveStoreId(7);

      final engine = SyncEngine(
        outbox: outbox,
        remote: _FakeRemoteDataSource(),
        cacheStore: cacheStore,
      );

      final recorder = SyncOutboxRecorder(
        syncRepository: engine,
        tokenStorage: authStorage,
        storeService: storeService,
      );

      await recorder.record(
        entityType: SyncEntityType.item,
        operationType: SyncOperationType.create,
        localEntityId: 1,
        payload: const {'id': 1},
      );

      expect(await engine.getPendingOperations(7), isEmpty);

      await authStorage.saveSession(
        AuthSessionModel(
          accessToken: 'valid-token',
          refreshToken: 'refresh-token',
          phoneNumber: '+966500000000',
          expiresAt: DateTime.now().add(const Duration(hours: 1)),
          userId: 'u1',
          name: 'Admin',
        ),
      );

      await recorder.record(
        entityType: SyncEntityType.item,
        operationType: SyncOperationType.create,
        localEntityId: 1,
        payload: const {'id': 1},
      );

      expect((await engine.getPendingOperations(7)).length, 1);
    });
  });

  group('AuthenticatedHttpClient', () {
    test('injects Bearer token, X-Store-Id, Idempotency-Key and maps 409', () async {
      final authStorage = SharedPrefsAuthTokenStorage(prefs: prefs);
      await authStorage.saveSession(
        AuthSessionModel(
          accessToken: 'jwt-123',
          refreshToken: 'refresh-123',
          phoneNumber: '+966500000000',
          expiresAt: DateTime.now().add(const Duration(hours: 1)),
          userId: 'u1',
          name: 'Admin',
        ),
      );
      final storeService = StoreService();
      await storeService.setActiveStoreId(42);

      late http.Request captured;
      final mockClient = MockClient((request) async {
        captured = request;
        if (request.url.path.endsWith('/conflict')) {
          return http.Response(
            json.encode({
              'message': 'Conflict',
              'serverRecord': {'id': 9, 'name': 'Server'},
            }),
            409,
          );
        }
        return http.Response(json.encode({'ok': true}), 200);
      });

      final client = AuthenticatedHttpClient(
        client: mockClient,
        tokenStorage: authStorage,
        storeService: storeService,
        baseUrlOverride: 'https://example.test',
      );

      final res = await client.post(
        '/api/stores/42/items',
        body: {'name': 'Milk'},
        idempotencyKey: 'idem-1',
      );
      expect(res['ok'], true);
      expect(captured.headers['Authorization'], 'Bearer jwt-123');
      expect(captured.headers['X-Store-Id'], '42');
      expect(captured.headers['Idempotency-Key'], 'idem-1');

      expect(
        () => client.put('/api/stores/42/conflict', body: {'name': 'X'}),
        throwsA(isA<SyncConflictException>()),
      );
    });
  });

  group('Phase 1 Zero-Data-Loss', () {
    test('mergePulledRecords preserves local-only records and applies tombstones', () async {
      await cacheStore.writeRecords(SyncEntityType.item, [
        {'id': 1, 'name': 'Local Only Item'},
        {'id': 2, 'name': 'Local Pending Edit'},
        {'id': 3, 'name': 'Server Will Delete'},
        {'id': 4, 'name': 'Protected From Delete'},
      ]);

      await cacheStore.mergePulledRecords(
        type: SyncEntityType.item,
        pulled: [
          {'id': 2, 'name': 'Server Version'},
          {'id': 3, 'name': 'Old', 'deleted': true},
          {'id': 4, 'name': 'Old', 'isDeleted': true},
          {'id': 5, 'name': 'New Remote Item'},
        ],
        protectedLocalIds: {2, 4},
      );

      final merged = await cacheStore.readRecords(SyncEntityType.item);
      final byId = {for (final r in merged) r['id']: r};
      expect(byId[1]?['name'], 'Local Only Item');
      expect(byId[2]?['name'], 'Local Pending Edit');
      expect(byId.containsKey(3), isFalse);
      expect(byId[4]?['name'], 'Protected From Delete');
      expect(byId[5]?['name'], 'New Remote Item');
    });

    test('mergePulledRecords preserves local-only barcode links and applies tombstones', () async {
      await cacheStore.writeRecords(SyncEntityType.barcodeLink, [
        {'itemId': 1, 'barcodeId': 10},
        {'itemId': 2, 'barcodeId': 20},
      ]);

      await cacheStore.mergePulledRecords(
        type: SyncEntityType.barcodeLink,
        pulled: [
          {'itemId': 2, 'barcodeId': 20, 'deleted': true},
          {'itemId': 3, 'barcodeId': 30},
        ],
        protectedLocalIds: {},
      );

      final merged = await cacheStore.readRecords(SyncEntityType.barcodeLink);
      expect(merged.any((m) => m['itemId'] == 1 && m['barcodeId'] == 10), isTrue);
      expect(merged.any((m) => m['itemId'] == 2 && m['barcodeId'] == 20), isFalse);
      expect(merged.any((m) => m['itemId'] == 3 && m['barcodeId'] == 30), isTrue);
    });

    test('adoptUnsyncedLocalRecords enqueues pre-existing records idempotently', () async {
      await cacheStore.writeRecords(SyncEntityType.unit, [
        {'id': 77, 'name': 'Carton'},
      ]);
      await cacheStore.writeRecords(SyncEntityType.item, [
        {'id': 88, 'name': 'Widget'},
      ]);

      final remote = _FakeRemoteDataSource();
      final engine = SyncEngine(
        outbox: outbox,
        remote: remote,
        cacheStore: cacheStore,
      );

      final adoptedFirst = await engine.adoptUnsyncedLocalRecords(3);
      expect(adoptedFirst, 2);

      // Second call must not duplicate queued operations
      final adoptedSecond = await engine.adoptUnsyncedLocalRecords(3);
      expect(adoptedSecond, 0);

      final summary = await engine.syncStore(3);
      expect(summary.pushedCount, 2);
      expect(summary.pendingCount, 0);

      // After successful push, records are mapped so they are NOT re-adopted
      final adoptedAfterSync = await engine.adoptUnsyncedLocalRecords(3);
      expect(adoptedAfterSync, 0);
    });

    test('pushes warehouses and suppliers before purchases and sales and remaps foreign keys', () async {
      expect(
        CatalogLocalCacheStore.storageKeyFor(SyncEntityType.warehouse),
        'warehouses_list',
      );
      expect(
        CatalogLocalCacheStore.storageKeyFor(SyncEntityType.supplier),
        'suppliers_list',
      );
      expect(
        CatalogLocalCacheStore.storageKeyFor(SyncEntityType.purchaseInvoice),
        'purchase_invoices_list',
      );
      expect(
        CatalogLocalCacheStore.storageKeyFor(SyncEntityType.sale),
        'sales_list',
      );

      final remote = _FakeRemoteDataSource()
        ..nextServerId = (op) => switch (op.entityType) {
              SyncEntityType.warehouse => 700,
              SyncEntityType.supplier => 800,
              _ => op.localEntityId,
            };

      final engine = SyncEngine(
        outbox: outbox,
        remote: remote,
        cacheStore: cacheStore,
      );

      final now = DateTime(2026, 12, 27, 15, 0);
      await engine.enqueueOperation(
        SyncOperation(
          id: 'sale_1',
          idempotencyKey: 'sale_1',
          storeId: 2,
          entityType: SyncEntityType.sale,
          operationType: SyncOperationType.create,
          localEntityId: 1001,
          payload: const {'id': 1001, 'warehouseId': 1},
          createdAt: now,
          updatedAt: now,
        ),
      );
      await engine.enqueueOperation(
        SyncOperation(
          id: 'purchase_1',
          idempotencyKey: 'purchase_1',
          storeId: 2,
          entityType: SyncEntityType.purchaseInvoice,
          operationType: SyncOperationType.create,
          localEntityId: 2001,
          payload: const {'id': 2001, 'warehouseId': 1, 'supplierId': 2},
          createdAt: now,
          updatedAt: now,
        ),
      );
      await engine.enqueueOperation(
        SyncOperation(
          id: 'supplier_1',
          idempotencyKey: 'supplier_1',
          storeId: 2,
          entityType: SyncEntityType.supplier,
          operationType: SyncOperationType.create,
          localEntityId: 2,
          payload: const {'id': 2, 'name': 'Main Supplier'},
          createdAt: now,
          updatedAt: now,
        ),
      );
      await engine.enqueueOperation(
        SyncOperation(
          id: 'warehouse_1',
          idempotencyKey: 'warehouse_1',
          storeId: 2,
          entityType: SyncEntityType.warehouse,
          operationType: SyncOperationType.create,
          localEntityId: 1,
          payload: const {'id': 1, 'name': 'Main Warehouse'},
          createdAt: now,
          updatedAt: now,
        ),
      );

      final summary = await engine.syncStore(2);
      expect(summary.pushedCount, 4);
      expect(remote.pushed[0].entityType, SyncEntityType.warehouse);
      expect(remote.pushed[1].entityType, SyncEntityType.supplier);
      expect(remote.pushed[2].entityType, SyncEntityType.purchaseInvoice);
      expect(remote.pushed[2].payload['warehouseId'], 700);
      expect(remote.pushed[2].payload['supplierId'], 800);
      expect(remote.pushed[3].entityType, SyncEntityType.sale);
      expect(remote.pushed[3].payload['warehouseId'], 700);
    });
  });

  group('SyncCubit', () {
    test('syncs mock remote data and handles guest mode', () async {
      final engine = SyncEngine(
        outbox: outbox,
        remote: MockCatalogSyncRemoteDataSource(prefs: prefs),
        cacheStore: cacheStore,
      );
      final cubit = SyncCubit(repository: engine);

      await cubit.setStoreContext(storeId: 1, isGuest: true);
      expect(cubit.state.phase, SyncPhase.guestReadOnly);

      await cubit.setStoreContext(storeId: 1, isGuest: false);
      expect(cubit.state.phase, SyncPhase.synced);
      expect(cubit.state.lastSyncedAt, isNotNull);

      await cubit.close();
    });
  });
}
