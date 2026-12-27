import 'dart:convert';

import 'package:bokrah_retailer/app/core/database/app_database.dart';
import 'package:bokrah_retailer/app/features/companies/data/datasources/companies_drift_datasource.dart';
import 'package:bokrah_retailer/app/features/companies/data/models/company_model.dart';
import 'package:bokrah_retailer/app/features/sync/data/services/catalog_local_cache_store.dart';
import 'package:bokrah_retailer/app/features/sync/data/services/local_backup_service.dart';
import 'package:bokrah_retailer/app/features/sync/domain/entities/sync_operation.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late AppDatabase db;
  late SharedPreferences prefs;
  late CompaniesDriftDataSource companiesDs;
  late CatalogLocalCacheStore cacheStore;
  late LocalBackupService backupService;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    db = AppDatabase(NativeDatabase.memory());
    companiesDs = CompaniesDriftDataSource(database: db, prefs: prefs);
    cacheStore = CatalogLocalCacheStore(
      prefs: prefs,
      companiesDriftDataSource: companiesDs,
    );
    backupService = LocalBackupService(cacheStore: cacheStore);
  });

  tearDown(() async {
    await db.close();
  });

  test('exports Drift + SharedPreferences records and restores safely without wiping existing data', () async {
    await companiesDs.saveCompany(
      CompanyModel(
        id: 1,
        name: 'Backed Up Co',
        arabicName: 'شركة منسوخة',
        englishName: 'Backed Up Co',
      ),
    );
    await cacheStore.writeRecords(SyncEntityType.item, [
      {'id': 10, 'name': 'Laptop'},
    ]);
    await cacheStore.writeRecords(SyncEntityType.barcodeLink, [
      {'itemId': 10, 'barcodeId': 99},
    ]);

    final exportedJson = await backupService.exportJson(
      storeId: 7,
      now: DateTime(2026, 12, 26, 11, 0),
    );

    final parsed = json.decode(exportedJson) as Map<String, dynamic>;
    expect(parsed['schemaVersion'], LocalBackupService.currentSchemaVersion);
    expect(parsed['storeId'], 7);

    // Wipe and add an unrelated local record to verify safe merge on restore
    await companiesDs.deleteCompany(1);
    await cacheStore.writeRecords(SyncEntityType.item, [
      {'id': 20, 'name': 'Unrelated Local Item'},
    ]);
    await cacheStore.writeRecords(SyncEntityType.barcodeLink, []);

    final result = await backupService.importJson(exportedJson);
    expect(result.schemaVersion, 1);
    expect(result.storeId, 7);
    expect(result.restoredByEntity[SyncEntityType.company], 1);
    expect(result.restoredByEntity[SyncEntityType.item], 1);
    expect(result.restoredByEntity[SyncEntityType.barcodeLink], 1);

    final companies = await companiesDs.getAllCompanies();
    expect(companies.any((c) => c.englishName == 'Backed Up Co'), isTrue);

    final items = await cacheStore.readRecords(SyncEntityType.item);
    expect(items.any((i) => i['id'] == 10 && i['name'] == 'Laptop'), isTrue);
    expect(
      items.any((i) => i['id'] == 20 && i['name'] == 'Unrelated Local Item'),
      isTrue,
    );

    final links = await cacheStore.readRecords(SyncEntityType.barcodeLink);
    expect(links.any((l) => l['itemId'] == 10 && l['barcodeId'] == 99), isTrue);
  });

  test('rejects invalid JSON, unsupported schemaVersion, and missing records', () async {
    expect(
      () => backupService.importJson('not valid json'),
      throwsA(isA<BackupFormatException>()),
    );
    expect(
      () => backupService.importJson(json.encode({'schemaVersion': 99, 'records': {}})),
      throwsA(isA<BackupFormatException>()),
    );
    expect(
      () => backupService.importJson(json.encode({'schemaVersion': 1})),
      throwsA(isA<BackupFormatException>()),
    );
  });
}
