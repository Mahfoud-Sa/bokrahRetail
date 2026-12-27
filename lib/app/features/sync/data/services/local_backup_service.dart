import 'dart:convert';

import 'package:bokrah_retailer/app/features/sync/data/services/catalog_local_cache_store.dart';
import 'package:bokrah_retailer/app/features/sync/domain/entities/sync_operation.dart';

/// Thrown when an imported backup file cannot be parsed or fails validation.
class BackupFormatException implements Exception {
  final String message;

  const BackupFormatException(this.message);

  @override
  String toString() => message;
}

/// Summary returned after restoring records from a local JSON backup.
class BackupRestoreResult {
  final int schemaVersion;
  final DateTime? exportedAt;
  final int? storeId;
  final Map<SyncEntityType, int> restoredByEntity;

  const BackupRestoreResult({
    required this.schemaVersion,
    this.exportedAt,
    this.storeId,
    required this.restoredByEntity,
  });

  int get totalRestored =>
      restoredByEntity.values.fold(0, (sum, count) => sum + count);
}

/// Exports and safely restores all local catalog records (Drift +
/// SharedPreferences) as a versioned JSON snapshot.
class LocalBackupService {
  static const int currentSchemaVersion = 1;

  final CatalogLocalCacheStore _cacheStore;

  LocalBackupService({required CatalogLocalCacheStore cacheStore})
    : _cacheStore = cacheStore;

  /// Exports every supported catalog entity into a formatted JSON snapshot.
  Future<String> exportJson({int? storeId, DateTime? now}) async {
    final records = <String, List<Map<String, dynamic>>>{};
    for (final type in SyncEntityType.values) {
      records[type.wireName] = await _cacheStore.readAllRecords(type);
    }

    final snapshot = <String, dynamic>{
      'schemaVersion': currentSchemaVersion,
      'exportedAt': (now ?? DateTime.now()).toIso8601String(),
      'storeId': storeId,
      'records': records,
    };

    return const JsonEncoder.withIndent('  ').convert(snapshot);
  }

  /// Validates [rawJson] and safely merges its records into local storage
  /// without deleting unrelated local records.
  Future<BackupRestoreResult> importJson(String rawJson) async {
    final dynamic decoded;
    try {
      decoded = json.decode(rawJson);
    } on FormatException catch (e) {
      throw BackupFormatException('Invalid JSON backup file: ${e.message}');
    }

    if (decoded is! Map<String, dynamic>) {
      throw const BackupFormatException(
        'Backup file must contain a JSON object.',
      );
    }

    final schemaVersion = (decoded['schemaVersion'] as num?)?.toInt();
    if (schemaVersion == null || schemaVersion != currentSchemaVersion) {
      throw BackupFormatException(
        'Unsupported backup schema version: $schemaVersion',
      );
    }

    final rawRecords = decoded['records'];
    if (rawRecords is! Map<String, dynamic>) {
      throw const BackupFormatException(
        'Backup file is missing a valid records object.',
      );
    }

    final restoredByEntity = <SyncEntityType, int>{};

    for (final type in SyncEntityType.values) {
      final rawList = rawRecords[type.wireName];
      if (rawList == null) continue;
      if (rawList is! List) {
        throw BackupFormatException(
          'Invalid records list for ${type.wireName}.',
        );
      }

      final parsedRecords = rawList
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();

      if (parsedRecords.isEmpty) {
        restoredByEntity[type] = 0;
        continue;
      }

      var count = 0;
      for (final record in parsedRecords) {
        final localId = type == SyncEntityType.barcodeLink
            ? (record['itemId'] as num?)?.toInt() ?? 0
            : (record['id'] as num?)?.toInt() ?? 0;
        await _cacheStore.upsertCanonicalRecord(
          type: type,
          localId: localId,
          canonical: record,
        );
        count++;
      }
      restoredByEntity[type] = count;
    }

    return BackupRestoreResult(
      schemaVersion: schemaVersion,
      exportedAt: decoded['exportedAt'] != null
          ? DateTime.tryParse(decoded['exportedAt'].toString())
          : null,
      storeId: (decoded['storeId'] as num?)?.toInt(),
      restoredByEntity: restoredByEntity,
    );
  }
}
