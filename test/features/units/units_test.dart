import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bokrah_retailer/app/features/units/data/datasources/unit_local_datasource.dart';
import 'package:bokrah_retailer/app/features/units/data/repositories/unit_repository_impl.dart';
import 'package:bokrah_retailer/app/features/units/domain/entities/measurement_entity.dart';
import 'package:bokrah_retailer/app/features/units/domain/entities/unit_conversion_snapshot.dart';
import 'package:bokrah_retailer/app/features/units/domain/entities/unit_entity.dart';
import 'package:bokrah_retailer/app/features/units/domain/usecases/unit_usecases.dart';

void main() {
  group('Units & Measurements Data & Domain', () {
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
    });

    test('seeds editable default measurements and units on first launch', () async {
      final dataSource = UnitLocalDataSourceImpl(sharedPreferences: prefs);
      final repository = UnitRepositoryImpl(localDataSource: dataSource);

      final measurements = await repository.getAllMeasurements();
      final units = await repository.getSystemUnits();

      expect(measurements.length, 4);
      expect(units.length, greaterThanOrEqualTo(8));
      expect(units.every((u) => u.isSystemUnit), isTrue);

      // Deleting a measurement with dependent units is blocked until dependents are removed
      final firstMeasurement = measurements.first;
      expect(await repository.deleteMeasurement(firstMeasurement.id!), isFalse);

      // Once non-base units are deleted, measurements can be deleted and do not re-seed
      for (final u in units.where((u) => !u.isBaseUnit)) {
        expect(await repository.deleteUnit(u.id!), isTrue);
      }
      for (final m in measurements) {
        expect(await repository.deleteMeasurement(m.id!), isTrue);
      }
      expect(await repository.getAllMeasurements(), isEmpty);
    });

    test('starts empty when seeding is disabled', () async {
      final dataSource = UnitLocalDataSourceImpl(
        sharedPreferences: prefs,
        seedDefaults: false,
      );
      final repository = UnitRepositoryImpl(localDataSource: dataSource);

      expect(await repository.getAllMeasurements(), isEmpty);
      expect(await repository.getAllUnits(), isEmpty);
    });

    test(
      'saves, updates, and deletes measurements and unassigns linked units',
      () async {
        final dataSource = UnitLocalDataSourceImpl(
          sharedPreferences: prefs,
          seedDefaults: false,
        );
        final repository = UnitRepositoryImpl(localDataSource: dataSource);

        final savedMeasurement = await repository.saveMeasurement(
          const MeasurementEntity(name: 'Weight', description: 'Mass units'),
        );
        expect(savedMeasurement, isNotNull);
        expect(savedMeasurement!.id, isNotNull);

        final updatedOk = await repository.updateMeasurement(
          savedMeasurement.copyWith(name: 'Mass'),
        );
        expect(updatedOk, isTrue);

        final savedUnit = await repository.saveUnit(
          UnitEntity(
            name: 'Kilogram',
            symbol: 'kg',
            measurementId: savedMeasurement.id,
            factor: 1000.0,
            itemId: 0,
          ),
        );
        expect(savedUnit?.measurementId, savedMeasurement.id);

        final byMeasurement = await repository.getUnitsByMeasurementId(
          savedMeasurement.id!,
        );
        expect(byMeasurement.length, 1);
        expect(byMeasurement.first.symbol, 'kg');

        // Deleting a measurement with no dependent base-unit hierarchy clears measurementId
        final deletedOk = await repository.deleteMeasurement(
          savedMeasurement.id!,
        );
        expect(deletedOk, isTrue);
        expect(await repository.getAllMeasurements(), isEmpty);

        final remainingUnits = await repository.getAllUnits();
        expect(remainingUnits.length, 1);
        expect(remainingUnits.first.measurementId, isNull);
      },
    );

    test(
      'saves, updates, and deletes individual units with symbol and measurement',
      () async {
        final dataSource = UnitLocalDataSourceImpl(
          sharedPreferences: prefs,
          seedDefaults: false,
        );
        final repository = UnitRepositoryImpl(localDataSource: dataSource);

        final saved = await repository.saveUnit(
          const UnitEntity(
            name: 'حبة',
            symbol: 'pcs',
            measurementId: 1,
            factor: 1.0,
            itemId: 0,
            barcodes: ['1001'],
          ),
        );
        expect(saved, isNotNull);
        expect(saved!.id, isNotNull);
        expect(saved.name, 'حبة');
        expect(saved.symbol, 'pcs');
        expect(saved.measurementId, 1);

        final updatedOk = await repository.updateUnit(
          saved.copyWith(
            name: 'قطعة',
            symbol: 'pc',
            factor: 2.0,
            barcodes: ['1001', '1002'],
          ),
        );
        expect(updatedOk, isTrue);

        final allAfterUpdate = await repository.getAllUnits();
        expect(allAfterUpdate.length, 1);
        expect(allAfterUpdate.first.name, 'قطعة');
        expect(allAfterUpdate.first.symbol, 'pc');
        expect(allAfterUpdate.first.factor, 2.0);
        expect(allAfterUpdate.first.barcodes, ['1001', '1002']);

        final deletedOk = await repository.deleteUnit(saved.id!);
        expect(deletedOk, isTrue);
        expect(await repository.getAllUnits(), isEmpty);
      },
    );

    test(
      'SwitchMeasurementBaseUnitUseCase recalculates siblings so only one unit has factor 1',
      () async {
        final dataSource = UnitLocalDataSourceImpl(
          sharedPreferences: prefs,
          seedDefaults: false,
        );
        final repository = UnitRepositoryImpl(localDataSource: dataSource);

        final weight = await repository.saveMeasurement(
          const MeasurementEntity(name: 'Weight'),
        );
        final gram = await repository.saveUnit(
          UnitEntity(
            name: 'Gram',
            symbol: 'g',
            measurementId: weight!.id,
            factor: 1.0,
            itemId: 0,
          ),
        );
        final kg = await repository.saveUnit(
          UnitEntity(
            name: 'Kilogram',
            symbol: 'kg',
            measurementId: weight.id,
            factor: 1000.0,
            itemId: 0,
          ),
        );

        final switchBase = SwitchMeasurementBaseUnitUseCase(repository);
        final switched = await switchBase(
          newBaseUnit: kg!,
          ratioToPreviousBase: 1000.0,
        );
        expect(switched, isTrue);

        final updatedUnits = await repository.getUnitsByMeasurementId(
          weight.id!,
        );
        final updatedGram = updatedUnits.firstWhere((u) => u.id == gram!.id);
        final updatedKg = updatedUnits.firstWhere((u) => u.id == kg.id);

        expect(updatedKg.factor, 1.0);
        expect(updatedGram.factor, 0.001);
        expect(updatedUnits.where((u) => u.isBaseUnit).length, 1);
      },
    );

    test(
      'deletion guardrails block deleting units or measurements assigned to items or with dependents',
      () async {
        final dataSource = UnitLocalDataSourceImpl(
          sharedPreferences: prefs,
          seedDefaults: false,
        );
        final repository = UnitRepositoryImpl(localDataSource: dataSource);

        final weight = await repository.saveMeasurement(
          const MeasurementEntity(name: 'Weight'),
        );
        final gram = await repository.saveUnit(
          UnitEntity(
            name: 'Gram',
            symbol: 'g',
            measurementId: weight!.id,
            factor: 1.0,
            itemId: 0,
          ),
        );
        final kg = await repository.saveUnit(
          UnitEntity(
            name: 'Kilogram',
            symbol: 'kg',
            measurementId: weight.id,
            factor: 1000.0,
            itemId: 0,
          ),
        );

        final checkUnit = CheckCanDeleteUnitUseCase(repository);
        final checkMeasurement = CheckCanDeleteMeasurementUseCase(repository);

        // Base unit with dependent sibling is blocked
        final baseCheck = await checkUnit(gram!.id!);
        expect(baseCheck.canDelete, isFalse);
        expect(
          baseCheck.reason,
          UnitDeletionBlockReason.baseUnitWithDependents,
        );
        expect(await repository.deleteUnit(gram.id!), isFalse);

        // Measurement with base unit + dependent sibling is blocked
        final measurementDepCheck = await checkMeasurement(weight.id!);
        expect(measurementDepCheck.canDelete, isFalse);
        expect(
          measurementDepCheck.reason,
          UnitDeletionBlockReason.baseUnitWithDependents,
        );

        // Attach Kilogram to an item -> deleting Kilogram or Weight is blocked as assignedToItem
        await repository.saveUnits([
          UnitEntity(
            name: 'Kilogram',
            symbol: 'kg',
            measurementId: weight.id,
            factor: 1.0,
            itemId: 42,
            isItemBaseUnit: true,
            sourceUnitId: kg!.id,
          ),
        ]);

        final assignedUnitCheck = await checkUnit(kg.id!);
        expect(assignedUnitCheck.canDelete, isFalse);
        expect(
          assignedUnitCheck.reason,
          UnitDeletionBlockReason.assignedToItem,
        );
        expect(await repository.deleteUnit(kg.id!), isFalse);

        final assignedMeasurementCheck = await checkMeasurement(weight.id!);
        expect(assignedMeasurementCheck.canDelete, isFalse);
        expect(
          assignedMeasurementCheck.reason,
          UnitDeletionBlockReason.assignedToItem,
        );
        expect(await repository.deleteMeasurement(weight.id!), isFalse);
      },
    );

    test(
      'SetItemBaseUnitUseCase supports cross-measurement item units and recalculates factors',
      () {
        final setItemBase = SetItemBaseUnitUseCase();
        final convertToBase = ConvertItemUnitToBaseUseCase();

        // 1 Sack [Count] = 25 kg [Weight]
        const itemUnits = [
          UnitEntity(
            id: 101,
            name: 'Kilogram',
            symbol: 'kg',
            measurementId: 2, // Weight
            factor: 1.0,
            itemId: 50,
            isItemBaseUnit: true,
          ),
          UnitEntity(
            id: 102,
            name: 'Sack',
            symbol: 'sack',
            measurementId: 1, // Count (different measurement!)
            factor: 25.0,
            itemId: 50,
            isItemBaseUnit: false,
          ),
        ];

        // Convert 3 Sacks directly to item base unit (kg)
        expect(convertToBase.toItemBaseQuantity(itemUnits[1], 3), 75.0);

        // Promote Sack to be the new Item Base Unit -> Kilogram becomes 1 / 25 = 0.04
        final rebased = setItemBase(itemUnits, 1);
        expect(rebased[1].isItemBaseUnit, isTrue);
        expect(rebased[1].factor, 1.0);
        expect(rebased[0].isItemBaseUnit, isFalse);
        expect(rebased[0].factor, 0.04);
        expect(convertToBase.toItemBaseQuantity(rebased[0], 50), 2.0);
      },
    );

    test(
      'floating-point precision guardrails round conversions to 6 decimal places',
      () {
        final convert = ConvertUnitQuantityUseCase();
        const piece = UnitEntity(
          id: 1,
          name: 'Piece',
          symbol: 'pcs',
          measurementId: 1,
          factor: 1.0,
          itemId: 0,
        );
        const packOfThree = UnitEntity(
          id: 2,
          name: '3-Pack',
          symbol: 'pk3',
          measurementId: 1,
          factor: 3.0,
          itemId: 0,
        );

        // 1 / 3 = 0.3333333333333333 -> rounded to 6 decimal places
        expect(convert(quantity: 1, from: piece, to: packOfThree), 0.333333);

        // 0.1 * 3 = 0.30000000000000004 -> rounded to 0.3
        expect(roundUnitValue(0.1 * 3), 0.3);
        expect(packOfThree.toItemBaseQuantity(0.1), 0.3);
      },
    );

    test(
      'ConvertItemUnitToBaseUseCase produces serializable UnitConversionSnapshot',
      () {
        final convertToBase = ConvertItemUnitToBaseUseCase();
        const carton = UnitEntity(
          id: 205,
          name: 'Carton',
          symbol: 'ctn',
          measurementId: 1,
          factor: 12.0,
          itemId: 77,
        );

        final snapshot = convertToBase.createInvoiceSnapshot(
          itemUnit: carton,
          enteredQuantity: 2.5,
        );

        expect(snapshot.unitId, 205);
        expect(snapshot.unitName, 'Carton');
        expect(snapshot.unitSymbol, 'ctn');
        expect(snapshot.enteredQuantity, 2.5);
        expect(snapshot.appliedConversionFactor, 12.0);
        expect(snapshot.baseQuantity, 30.0);

        final roundTripped = UnitConversionSnapshot.fromMap(snapshot.toMap());
        expect(roundTripped, snapshot);
      },
    );

    test(
      'ConvertUnitQuantityUseCase converts within same measurement and rejects mismatches',
      () {
        final convert = ConvertUnitQuantityUseCase();
        const gram = UnitEntity(
          id: 1,
          name: 'Gram',
          symbol: 'g',
          measurementId: 2,
          factor: 1.0,
          itemId: 0,
        );
        const kg = UnitEntity(
          id: 2,
          name: 'Kilogram',
          symbol: 'kg',
          measurementId: 2,
          factor: 1000.0,
          itemId: 0,
        );
        const liter = UnitEntity(
          id: 3,
          name: 'Liter',
          symbol: 'L',
          measurementId: 3,
          factor: 1000.0,
          itemId: 0,
        );

        expect(convert(quantity: 2.5, from: kg, to: gram), 2500.0);
        expect(convert(quantity: 500, from: gram, to: kg), 0.5);
        expect(
          () => convert(quantity: 1, from: kg, to: liter),
          throwsArgumentError,
        );
      },
    );

    test(
      'SearchUnitsUseCase filters by name, symbol, measurement, factor, and barcode',
      () {
        final search = SearchUnitsUseCase();
        const list = [
          UnitEntity(
            id: 1,
            name: 'حبة',
            symbol: 'pcs',
            measurementId: 1,
            factor: 1.0,
            itemId: 0,
            barcodes: ['111'],
          ),
          UnitEntity(
            id: 2,
            name: 'كرتون',
            symbol: 'ctn',
            measurementId: 1,
            factor: 12.0,
            itemId: 0,
            barcodes: ['222'],
          ),
          UnitEntity(
            id: 3,
            name: 'كيلوجرام',
            symbol: 'kg',
            measurementId: 2,
            factor: 1000.0,
            itemId: 0,
          ),
        ];
        const measurementNames = {1: 'العدد', 2: 'الوزن'};

        expect(search(list, '').length, 3);
        expect(search(list, 'كرتون').map((u) => u.id), [2]);
        expect(search(list, 'kg').map((u) => u.id), [3]);
        expect(
          search(
            list,
            'الوزن',
            measurementNames: measurementNames,
          ).map((u) => u.id),
          [3],
        );
        expect(search(list, '', measurementIdFilter: 1).map((u) => u.id), [
          1,
          2,
        ]);
        expect(search(list, '12').map((u) => u.id), [2]);
        expect(search(list, '111').map((u) => u.id), [1]);
        expect(search(list, 'missing'), isEmpty);
      },
    );

    test(
      'enforces unique unit names across system units (case-insensitive and trimmed)',
      () async {
        final dataSource = UnitLocalDataSourceImpl(
          sharedPreferences: prefs,
          seedDefaults: false,
        );
        final repository = UnitRepositoryImpl(localDataSource: dataSource);

        final first = await repository.saveUnit(
          const UnitEntity(
            name: 'Kilogram',
            symbol: 'kg',
            measurementId: 2,
            factor: 1000.0,
            itemId: 0,
          ),
        );
        expect(first, isNotNull);

        // Exact duplicate
        final exactDup = await repository.saveUnit(
          const UnitEntity(
            name: 'Kilogram',
            symbol: 'kg2',
            measurementId: 1,
            factor: 1.0,
            itemId: 0,
          ),
        );
        expect(exactDup, isNull);

        // Case-insensitive + whitespace duplicate
        final caseWhitespaceDup = await repository.saveUnit(
          const UnitEntity(
            name: '  kilogram  ',
            symbol: 'KG',
            measurementId: 2,
            factor: 500.0,
            itemId: 0,
          ),
        );
        expect(caseWhitespaceDup, isNull);

        // Empty/whitespace name rejected
        final emptyName = await repository.saveUnit(
          const UnitEntity(name: '   ', factor: 1.0, itemId: 0),
        );
        expect(emptyName, isNull);

        expect((await repository.getSystemUnits()).length, 1);
      },
    );

    test(
      'rejects updating a unit to a duplicate name while allowing self-updates',
      () async {
        final dataSource = UnitLocalDataSourceImpl(
          sharedPreferences: prefs,
          seedDefaults: false,
        );
        final repository = UnitRepositoryImpl(localDataSource: dataSource);

        final gram = await repository.saveUnit(
          const UnitEntity(
            name: 'Gram',
            symbol: 'g',
            measurementId: 2,
            factor: 1.0,
            itemId: 0,
          ),
        );
        final kg = await repository.saveUnit(
          const UnitEntity(
            name: 'Kilogram',
            symbol: 'kg',
            measurementId: 2,
            factor: 1000.0,
            itemId: 0,
          ),
        );
        expect(gram, isNotNull);
        expect(kg, isNotNull);

        // Renaming kg to collide with gram fails
        final collidingUpdate = await repository.updateUnit(
          kg!.copyWith(name: '  gram '),
        );
        expect(collidingUpdate, isFalse);

        // Updating kg while keeping its own name (even changing case/symbol) succeeds
        final selfUpdate = await repository.updateUnit(
          kg.copyWith(name: 'KILOGRAM', symbol: 'KG'),
        );
        expect(selfUpdate, isTrue);

        final allUnits = await repository.getSystemUnits();
        final updatedKg = allUnits.firstWhere((u) => u.id == kg.id);
        expect(updatedKg.name, 'KILOGRAM');
        expect(updatedKg.symbol, 'KG');
      },
    );

    test(
      'allows different items to share unit names while rejecting duplicates within the same item',
      () async {
        final dataSource = UnitLocalDataSourceImpl(
          sharedPreferences: prefs,
          seedDefaults: false,
        );
        final repository = UnitRepositoryImpl(localDataSource: dataSource);

        await repository.saveUnit(
          const UnitEntity(
            name: 'Piece',
            symbol: 'pcs',
            measurementId: 1,
            factor: 1.0,
            itemId: 0,
          ),
        );

        // Different items can both attach "Piece"
        expect(
          await repository.saveUnits(const [
            UnitEntity(
              name: 'Piece',
              symbol: 'pcs',
              measurementId: 1,
              factor: 1.0,
              itemId: 10,
              isItemBaseUnit: true,
            ),
            UnitEntity(
              name: 'Carton',
              symbol: 'ctn',
              measurementId: 1,
              factor: 12.0,
              itemId: 10,
            ),
          ]),
          isTrue,
        );
        expect(
          await repository.saveUnits(const [
            UnitEntity(
              name: 'Piece',
              symbol: 'pcs',
              measurementId: 1,
              factor: 1.0,
              itemId: 20,
              isItemBaseUnit: true,
            ),
          ]),
          isTrue,
        );

        // Exact duplicate (same name and same factor) within the same item is rejected
        expect(
          await repository.saveUnits(const [
            UnitEntity(
              name: 'Piece',
              symbol: 'pcs',
              measurementId: 1,
              factor: 1.0,
              itemId: 30,
              isItemBaseUnit: true,
            ),
            UnitEntity(
              name: '  piece ',
              symbol: 'pc',
              measurementId: 2,
              factor: 1.0,
              itemId: 30,
            ),
          ]),
          isFalse,
        );
        expect(await repository.getUnitsByItemId(30), isEmpty);
      },
    );

    test(
      'SwitchMeasurementBaseUnitUseCase rejects duplicate name without mutating siblings',
      () async {
        final dataSource = UnitLocalDataSourceImpl(
          sharedPreferences: prefs,
          seedDefaults: false,
        );
        final repository = UnitRepositoryImpl(localDataSource: dataSource);

        final weight = await repository.saveMeasurement(
          const MeasurementEntity(name: 'Weight'),
        );
        final gram = await repository.saveUnit(
          UnitEntity(
            name: 'Gram',
            symbol: 'g',
            measurementId: weight!.id,
            factor: 1.0,
            itemId: 0,
          ),
        );

        final switchBase = SwitchMeasurementBaseUnitUseCase(repository);
        final ok = await switchBase(
          newBaseUnit: UnitEntity(
            name: 'gram',
            symbol: 'g2',
            measurementId: weight.id,
            factor: 1.0,
            itemId: 0,
          ),
          ratioToPreviousBase: 1000.0,
        );
        expect(ok, isFalse);

        // Existing sibling factor must remain untouched
        final units = await repository.getUnitsByMeasurementId(weight.id!);
        expect(units.length, 1);
        expect(units.first.id, gram!.id);
        expect(units.first.factor, 1.0);
      },
    );

    test(
      'seeds 305m and 500m cable roll units under Length with exact meter conversions',
      () async {
        final dataSource = UnitLocalDataSourceImpl(sharedPreferences: prefs);
        final repository = UnitRepositoryImpl(localDataSource: dataSource);

        final lengthUnits = await repository.getUnitsByMeasurementId(4);
        final meter = lengthUnits.firstWhere((u) => u.name == 'متر');
        final roll305 = lengthUnits.firstWhere((u) => u.name == 'لفة 305 متر');
        final roll500 = lengthUnits.firstWhere((u) => u.name == 'لفة 500 متر');

        expect(roll305.symbol, 'roll-305m');
        expect(roll305.factor, 30500.0);
        expect(roll305.convertTo(1, meter), 305.0);

        expect(roll500.symbol, 'roll-500m');
        expect(roll500.factor, 50000.0);
        expect(roll500.convertTo(1, meter), 500.0);
      },
    );

    test(
      'migrates existing installs with 305m and 500m length rolls once without re-seeding after delete',
      () async {
        SharedPreferences.setMockInitialValues({
          'units_measurements_seeded_v1': true,
          'measurements_list': [
            '{"id":4,"name":"الطول","description":"وحدات قياس الطول والمسافة"}',
          ],
          'units_list': [
            '{"id":8,"name":"سنتيمتر","symbol":"cm","measurementId":4,"factor":0.01,"itemId":0}',
            '{"id":9,"name":"متر","symbol":"m","measurementId":4,"factor":1.0,"itemId":0}',
          ],
        });
        prefs = await SharedPreferences.getInstance();

        final dataSource = UnitLocalDataSourceImpl(sharedPreferences: prefs);
        final repository = UnitRepositoryImpl(localDataSource: dataSource);

        final lengthUnits = await repository.getUnitsByMeasurementId(4);
        final roll305 = lengthUnits.firstWhere((u) => u.name == 'لفة 305 متر');
        final roll500 = lengthUnits.firstWhere((u) => u.name == 'لفة 500 متر');

        // Respects meter as base unit (factor 1.0)
        expect(roll305.factor, 305.0);
        expect(roll500.factor, 500.0);

        // Deleting them does not cause re-seeding on subsequent reads
        expect(await repository.deleteUnit(roll305.id!), isTrue);
        expect(await repository.deleteUnit(roll500.id!), isTrue);
        final afterDelete = await repository.getUnitsByMeasurementId(4);
        expect(afterDelete.any((u) => u.name == 'لفة 305 متر'), isFalse);
        expect(afterDelete.any((u) => u.name == 'لفة 500 متر'), isFalse);
      },
    );
  });
}
