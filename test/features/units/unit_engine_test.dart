import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bokrah_retailer/app/features/units/data/datasources/unit_local_datasource.dart';
import 'package:bokrah_retailer/app/features/units/data/repositories/unit_repository_impl.dart';
import 'package:bokrah_retailer/app/features/units/domain/services/unit_engine.dart';

void main() {
  group('UnitEngine', () {
    test(
      'resolves chained units automatically (متر = 1, لفة = 360 م, كرتون = 12 لفة => 4320 م)',
      () {
        var units = UnitEngine.addUnit(
          currentUnits: const [],
          name: 'متر',
          quantityInParent: 1,
          itemId: 5,
        );
        expect(units.length, 1);
        expect(units.first.isItemBaseUnit, isTrue);
        expect(units.first.factor, 1.0);

        final meterId = units.first.id!;
        units = UnitEngine.addUnit(
          currentUnits: units,
          name: 'لفة',
          quantityInParent: 360,
          parentUnitId: meterId,
          itemId: 5,
        );
        final roll = units.last;
        expect(roll.factor, 360.0);
        expect(roll.parentUnitId, meterId);
        expect(roll.parentQuantity, 360.0);

        units = UnitEngine.addUnit(
          currentUnits: units,
          name: 'كرتون',
          quantityInParent: 12,
          parentUnitId: roll.id,
          itemId: 5,
        );
        final carton = units.last;
        expect(carton.factor, 4320.0);
        expect(carton.parentUnitId, roll.id);
        expect(carton.parentQuantity, 12.0);
        expect(
          UnitEngine.conversionEquation(carton, units),
          '1 كرتون = 12 لفة = 4320 متر',
        );
      },
    );

    test(
      'cascades recalculation when an intermediate unit quantity changes',
      () {
        var units = UnitEngine.addUnit(
          currentUnits: const [],
          name: 'متر',
          quantityInParent: 1,
        );
        units = UnitEngine.addUnit(
          currentUnits: units,
          name: 'لفة',
          quantityInParent: 360,
          parentUnitId: units.first.id,
        );
        final rollId = units.last.id!;
        units = UnitEngine.addUnit(
          currentUnits: units,
          name: 'كرتون',
          quantityInParent: 12,
          parentUnitId: rollId,
        );

        // Change لفة from 360m to 305m -> كرتون automatically becomes 3660m
        units = UnitEngine.updateQuantity(
          units,
          unitId: rollId,
          newQuantityInParent: 305,
        );
        expect(units.firstWhere((u) => u.name == 'لفة').factor, 305.0);
        expect(units.firstWhere((u) => u.name == 'كرتون').factor, 3660.0);
      },
    );

    test(
      'accepts multiple units with the same name (لفة 305م and لفة 500م), auto-disambiguates, and supports optional generalName',
      () {
        var units = UnitEngine.addUnit(
          currentUnits: const [],
          name: 'متر',
          quantityInParent: 1,
        );
        final meterId = units.first.id!;

        units = UnitEngine.addUnit(
          currentUnits: units,
          name: 'لفة',
          quantityInParent: 305,
          parentUnitId: meterId,
        );
        units = UnitEngine.addUnit(
          currentUnits: units,
          name: 'لفة',
          quantityInParent: 500,
          parentUnitId: meterId,
        );

        expect(units.length, 3);
        final roll305 = units[1];
        final roll500 = units[2];
        expect(UnitEngine.hasSharedName(roll305, units), isTrue);
        expect(UnitEngine.smartDisplayName(roll305, units), 'لفة (305 متر)');
        expect(UnitEngine.smartDisplayName(roll500, units), 'لفة (500 متر)');

        // Exact duplicate (لفة = 305 م again) is ignored
        final afterDup = UnitEngine.addUnit(
          currentUnits: units,
          name: 'لفة',
          quantityInParent: 305,
          parentUnitId: meterId,
        );
        expect(afterDup.length, 3);

        // User can assign an optional generalName to disambiguate cleanly
        final renamed = UnitEngine.updateGeneralName(
          units,
          unitId: roll305.id!,
          generalName: 'لفة شبكات صغيرة',
        );
        expect(
          UnitEngine.smartDisplayName(renamed[1], renamed),
          'لفة شبكات صغيرة',
        );
      },
    );

    test(
      'removing an intermediate unit re-parents its children cleanly to base',
      () {
        var units = UnitEngine.addUnit(
          currentUnits: const [],
          name: 'متر',
          quantityInParent: 1,
        );
        final meterId = units.first.id!;
        units = UnitEngine.addUnit(
          currentUnits: units,
          name: 'لفة',
          quantityInParent: 360,
          parentUnitId: meterId,
        );
        final rollId = units.last.id!;
        units = UnitEngine.addUnit(
          currentUnits: units,
          name: 'كرتون',
          quantityInParent: 12,
          parentUnitId: rollId,
        );

        final afterRemove = UnitEngine.removeUnit(units, rollId);
        expect(afterRemove.length, 2);
        final carton = afterRemove.firstWhere((u) => u.name == 'كرتون');
        expect(carton.factor, 4320.0);
        expect(carton.parentUnitId, meterId);
        expect(carton.parentQuantity, 4320.0);
      },
    );

    test(
      'persists chained units and same-name rolls with ID remapping through repository',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final repo = UnitRepositoryImpl(
          localDataSource: UnitLocalDataSourceImpl(
            sharedPreferences: prefs,
            seedDefaults: false,
          ),
        );

        var units = UnitEngine.addUnit(
          currentUnits: const [],
          name: 'متر',
          quantityInParent: 1,
          itemId: 99,
        );
        final meterId = units.first.id!;
        units = UnitEngine.addUnit(
          currentUnits: units,
          name: 'لفة',
          quantityInParent: 305,
          parentUnitId: meterId,
          generalName: 'لفة 305م',
          itemId: 99,
        );
        final roll305Id = units.last.id!;
        units = UnitEngine.addUnit(
          currentUnits: units,
          name: 'لفة',
          quantityInParent: 500,
          parentUnitId: meterId,
          itemId: 99,
        );
        units = UnitEngine.addUnit(
          currentUnits: units,
          name: 'كرتون',
          quantityInParent: 12,
          parentUnitId: roll305Id,
          itemId: 99,
        );

        expect(await repo.saveUnits(units), isTrue);

        final loaded = await repo.getUnitsByItemId(99);
        expect(loaded.length, 4);

        final loadedMeter = loaded.firstWhere((u) => u.name == 'متر');
        final loadedRoll305 = loaded.firstWhere(
          (u) => u.name == 'لفة' && u.factor == 305.0,
        );
        final loadedRoll500 = loaded.firstWhere(
          (u) => u.name == 'لفة' && u.factor == 500.0,
        );
        final loadedCarton = loaded.firstWhere((u) => u.name == 'كرتون');

        expect(loadedMeter.id, greaterThan(0));
        expect(loadedRoll305.parentUnitId, loadedMeter.id);
        expect(loadedRoll305.generalName, 'لفة 305م');
        expect(loadedRoll500.parentUnitId, loadedMeter.id);
        expect(loadedCarton.parentUnitId, loadedRoll305.id);
        expect(loadedCarton.parentQuantity, 12.0);
        expect(loadedCarton.factor, 3660.0);
      },
    );
  });
}
