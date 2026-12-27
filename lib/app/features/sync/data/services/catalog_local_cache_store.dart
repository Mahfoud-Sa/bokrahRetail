import 'dart:convert';

import 'package:bokrah_retailer/app/features/companies/data/datasources/companies_drift_datasource.dart';
import 'package:bokrah_retailer/app/features/companies/data/models/company_model.dart';
import 'package:bokrah_retailer/app/features/departments/data/datasources/departments_drift_datasource.dart';
import 'package:bokrah_retailer/app/features/departments/data/models/department_model.dart';
import 'package:bokrah_retailer/app/features/sync/domain/entities/sync_operation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Reads and updates the local caches for all 6 catalog resource types during
/// synchronization (routing Companies and Departments through their Drift
/// data sources when configured, and other resources through [SharedPreferences]).
class CatalogLocalCacheStore {
  final SharedPreferences? _prefs;
  final CompaniesDriftDataSource? _companiesDriftDataSource;
  final DepartmentsDriftDataSource? _departmentsDriftDataSource;

  CatalogLocalCacheStore({
    SharedPreferences? prefs,
    CompaniesDriftDataSource? companiesDriftDataSource,
    DepartmentsDriftDataSource? departmentsDriftDataSource,
  }) : _prefs = prefs,
       _companiesDriftDataSource = companiesDriftDataSource,
       _departmentsDriftDataSource = departmentsDriftDataSource;

  Future<SharedPreferences> get _instance async =>
      _prefs ?? await SharedPreferences.getInstance();

  static String storageKeyFor(SyncEntityType type) {
    switch (type) {
      case SyncEntityType.company:
        return 'companies_list';
      case SyncEntityType.department:
        return 'departments_list';
      case SyncEntityType.category:
        return 'categories_list';
      case SyncEntityType.unit:
        return 'units_list';
      case SyncEntityType.item:
        return 'items_list';
      case SyncEntityType.barcode:
        return 'barcodes_list';
      case SyncEntityType.barcodeLink:
        return 'barcode_item_links';
      case SyncEntityType.warehouse:
        return 'warehouses_list';
      case SyncEntityType.supplier:
        return 'suppliers_list';
      case SyncEntityType.purchaseInvoice:
        return 'purchase_invoices_list';
      case SyncEntityType.sale:
        return 'sales_list';
    }
  }

  Future<List<Map<String, dynamic>>> readRecords(SyncEntityType type) async {
    final prefs = await _instance;
    final raw = prefs.getStringList(storageKeyFor(type)) ?? const [];
    return raw
        .map((s) => Map<String, dynamic>.from(json.decode(s) as Map))
        .toList();
  }

  /// Reads all local records for [type], routing Companies and Departments
  /// through Drift when configured so backups capture the full dataset.
  Future<List<Map<String, dynamic>>> readAllRecords(SyncEntityType type) async {
    if (type == SyncEntityType.company && _companiesDriftDataSource != null) {
      final companies = await _companiesDriftDataSource.getAllCompanies();
      return companies.map((c) => c.toMap()).toList();
    }

    if (type == SyncEntityType.department &&
        _departmentsDriftDataSource != null) {
      final departments = await _departmentsDriftDataSource.getAllDepartments();
      return departments.map((d) => d.toMap()).toList();
    }

    return readRecords(type);
  }

  Future<void> writeRecords(
    SyncEntityType type,
    List<Map<String, dynamic>> records,
  ) async {
    final prefs = await _instance;
    await prefs.setStringList(
      storageKeyFor(type),
      records.map((m) => json.encode(m)).toList(),
    );
  }

  /// Upserts a canonical server record into the local cache, replacing any
  /// temporary [localId] entry if the server assigned a new [serverId].
  Future<void> upsertCanonicalRecord({
    required SyncEntityType type,
    required int localId,
    required Map<String, dynamic> canonical,
  }) async {
    if (type == SyncEntityType.company && _companiesDriftDataSource != null) {
      await _companiesDriftDataSource.upsertSyncedCompany(
        localId: localId,
        canonical: CompanyModel.fromMap(canonical),
      );
      return;
    }

    if (type == SyncEntityType.department &&
        _departmentsDriftDataSource != null) {
      await _departmentsDriftDataSource.upsertSyncedDepartment(
        localId: localId,
        canonical: DepartmentModel.fromMap(canonical),
      );
      return;
    }

    final records = await readRecords(type);
    final serverId = (canonical['id'] as num?)?.toInt() ?? localId;

    if (type == SyncEntityType.barcodeLink) {
      records.removeWhere(
        (m) =>
            m['itemId'] == canonical['itemId'] &&
            m['barcodeId'] == canonical['barcodeId'],
      );
      records.add(canonical);
      await writeRecords(type, records);
      return;
    }

    records.removeWhere((m) {
      final id = (m['id'] as num?)?.toInt();
      return id == localId || id == serverId;
    });
    records.add(canonical);
    await writeRecords(type, records);
  }

  /// Removes a record from the local cache (e.g. when server wins on a deleted
  /// or conflict-resolved record).
  Future<void> removeRecord({
    required SyncEntityType type,
    required int entityId,
    Map<String, dynamic>? matchPayload,
  }) async {
    if (type == SyncEntityType.company && _companiesDriftDataSource != null) {
      await _companiesDriftDataSource.deleteCompany(entityId);
      return;
    }

    if (type == SyncEntityType.department &&
        _departmentsDriftDataSource != null) {
      await _departmentsDriftDataSource.deleteDepartment(entityId);
      return;
    }

    final records = await readRecords(type);
    if (type == SyncEntityType.barcodeLink && matchPayload != null) {
      records.removeWhere(
        (m) =>
            m['itemId'] == matchPayload['itemId'] &&
            m['barcodeId'] == matchPayload['barcodeId'],
      );
    } else {
      records.removeWhere((m) => (m['id'] as num?)?.toInt() == entityId);
    }
    await writeRecords(type, records);
  }

  /// Returns local records that may need to be adopted into the sync outbox.
  ///
  /// For Drift-backed entities (Companies, Departments), only rows marked
  /// `isSynced == false` are returned. For SharedPreferences-backed entities,
  /// all local records are returned so the engine can skip any already mapped
  /// or queued.
  Future<List<Map<String, dynamic>>> readUnsyncedRecords(
    SyncEntityType type,
  ) async {
    if (type == SyncEntityType.company && _companiesDriftDataSource != null) {
      final unsynced = await _companiesDriftDataSource.getUnsyncedCompanies();
      return unsynced.map((c) => c.toMap()).toList();
    }

    if (type == SyncEntityType.department &&
        _departmentsDriftDataSource != null) {
      final unsynced =
          await _departmentsDriftDataSource.getUnsyncedDepartments();
      return unsynced.map((d) => d.toMap()).toList();
    }

    return readRecords(type);
  }

  /// Merges pulled server records into the local cache without dropping
  /// local-only records or records with pending local outbox mutations.
  ///
  /// A local record is removed only when the server sends an explicit
  /// tombstone (`deleted: true` or `isDeleted: true`) and its ID is not in
  /// [protectedLocalIds].
  Future<int> mergePulledRecords({
    required SyncEntityType type,
    required List<Map<String, dynamic>> pulled,
    required Set<int> protectedLocalIds,
  }) async {
    if (pulled.isEmpty) return 0;

    if (type == SyncEntityType.company && _companiesDriftDataSource != null) {
      return _companiesDriftDataSource.mergePulledCompanies(
        pulled: pulled.map(CompanyModel.fromMap).toList(),
        protectedLocalIds: protectedLocalIds,
      );
    }

    if (type == SyncEntityType.department &&
        _departmentsDriftDataSource != null) {
      return _departmentsDriftDataSource.mergePulledDepartments(
        pulled: pulled.map(DepartmentModel.fromMap).toList(),
        protectedLocalIds: protectedLocalIds,
      );
    }

    final current = await readRecords(type);
    if (type == SyncEntityType.barcodeLink) {
      final merged = <Map<String, dynamic>>[...current];
      for (final serverRecord in pulled) {
        final itemId = (serverRecord['itemId'] as num?)?.toInt();
        final barcodeId = serverRecord['barcodeId'];
        final isProtected =
            itemId != null && protectedLocalIds.contains(itemId);
        final isDeleted =
            serverRecord['deleted'] == true ||
            serverRecord['isDeleted'] == true;

        if (isDeleted) {
          if (!isProtected) {
            merged.removeWhere(
              (m) => m['itemId'] == itemId && m['barcodeId'] == barcodeId,
            );
          }
          continue;
        }

        if (isProtected) continue;

        final existingIdx = merged.indexWhere(
          (m) => m['itemId'] == itemId && m['barcodeId'] == barcodeId,
        );
        if (existingIdx != -1) {
          merged[existingIdx] = serverRecord;
        } else {
          merged.add(serverRecord);
        }
      }
      await writeRecords(type, merged);
      return pulled.length;
    }

    final mergedById = <int, Map<String, dynamic>>{};
    for (final localRecord in current) {
      final id = (localRecord['id'] as num?)?.toInt();
      if (id != null) {
        mergedById[id] = localRecord;
      }
    }

    for (final serverRecord in pulled) {
      final id = (serverRecord['id'] as num?)?.toInt();
      if (id == null) continue;
      if (protectedLocalIds.contains(id)) continue;

      final isDeleted =
          serverRecord['deleted'] == true || serverRecord['isDeleted'] == true;
      if (isDeleted) {
        mergedById.remove(id);
      } else {
        mergedById[id] = serverRecord;
      }
    }

    await writeRecords(type, mergedById.values.toList());
    return pulled.length;
  }
}
