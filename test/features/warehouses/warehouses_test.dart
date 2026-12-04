import 'package:bokrah_retailer/app/features/warehouses/data/datasources/warehouse_local_datasource.dart';
import 'package:bokrah_retailer/app/features/warehouses/data/models/warehouse_model.dart';
import 'package:bokrah_retailer/app/features/warehouses/data/repositories/warehouse_repository_impl.dart';
import 'package:bokrah_retailer/app/features/warehouses/domain/entities/warehouse_entity.dart';
import 'package:bokrah_retailer/app/features/warehouses/domain/usecases/warehouse_usecases.dart';
import 'package:bokrah_retailer/app/features/warehouses/presentation/cubits/warehouse_cubit.dart';
import 'package:bokrah_retailer/app/features/warehouses/presentation/cubits/warehouse_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('WarehouseModel', () {
    test('serializes to and from map cleanly', () {
      final createdAt = DateTime(2026, 5, 10, 14, 30);
      final model = WarehouseModel(
        id: 101,
        name: 'Main Warehouse',
        code: 'WH-001',
        type: WarehouseType.main,
        address: 'Riyadh - Olaya',
        managerName: 'Ahmed',
        phone: '0501234567',
        notes: 'Primary dispatch hub',
        isDefault: true,
        isActive: true,
        createdAt: createdAt,
      );

      final roundTripped = WarehouseModel.fromMap(model.toMap());
      expect(roundTripped, equals(model));
    });
  });

  group('WarehouseLocalDataSourceImpl & WarehouseCubit', () {
    late WarehouseLocalDataSourceImpl dataSource;
    late WarehouseRepositoryImpl repository;
    late WarehouseCubit cubit;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      dataSource = WarehouseLocalDataSourceImpl(sharedPreferences: prefs);
      repository = WarehouseRepositoryImpl(localDataSource: dataSource);
      cubit = WarehouseCubit(
        getAllWarehousesUseCase: GetAllWarehousesUseCase(repository),
        saveWarehouseUseCase: SaveWarehouseUseCase(repository),
        updateWarehouseUseCase: UpdateWarehouseUseCase(repository),
        deleteWarehouseUseCase: DeleteWarehouseUseCase(repository),
        setDefaultWarehouseUseCase: SetDefaultWarehouseUseCase(repository),
      );
    });

    tearDown(() async {
      await cubit.close();
    });

    test(
      'first saved warehouse automatically becomes default and active',
      () async {
        final saved = await dataSource.saveWarehouse(
          WarehouseModel(
            name: 'المستودع الرئيسي',
            code: 'WH-001',
            isDefault: false,
            isActive: false,
            createdAt: DateTime(2026),
          ),
        );

        expect(saved, isNotNull);
        expect(saved!.isDefault, isTrue);
        expect(saved.isActive, isTrue);
      },
    );

    test(
      'setting a new default clears previous default and ensures single default',
      () async {
        final first = await dataSource.saveWarehouse(
          WarehouseModel(
            name: 'Main',
            code: 'WH-01',
            isDefault: true,
            createdAt: DateTime(2026),
          ),
        );
        final second = await dataSource.saveWarehouse(
          WarehouseModel(
            name: 'Branch',
            code: 'WH-02',
            type: WarehouseType.branch,
            isDefault: false,
            createdAt: DateTime(2026),
          ),
        );

        final switched = await dataSource.setDefaultWarehouse(second!.id!);
        expect(switched, isTrue);

        final all = await dataSource.getAllWarehouses();
        expect(all.firstWhere((w) => w.id == first!.id).isDefault, isFalse);
        expect(all.firstWhere((w) => w.id == second.id).isDefault, isTrue);
      },
    );

    test(
      'deleting the default warehouse promotes another warehouse to default',
      () async {
        final first = await dataSource.saveWarehouse(
          WarehouseModel(
            name: 'Main',
            code: 'WH-01',
            isDefault: true,
            createdAt: DateTime(2026),
          ),
        );
        final second = await dataSource.saveWarehouse(
          WarehouseModel(
            name: 'Branch',
            code: 'WH-02',
            isDefault: false,
            createdAt: DateTime(2026),
          ),
        );

        await dataSource.deleteWarehouse(first!.id!);
        final all = await dataSource.getAllWarehouses();

        expect(all, hasLength(1));
        expect(all.first.id, second!.id);
        expect(all.first.isDefault, isTrue);
      },
    );

    test(
      'cubit loads, adds, edits, sets default, and removes warehouses',
      () async {
        await cubit.loadWarehouses();
        expect(cubit.state, isA<WarehouseLoaded>());
        expect((cubit.state as WarehouseLoaded).warehouses, isEmpty);

        final added = await cubit.addWarehouse(
          WarehouseEntity(
            name: 'Showroom POS',
            code: 'POS-01',
            type: WarehouseType.pos,
            managerName: 'Omar',
            createdAt: DateTime(2026),
          ),
        );
        expect(added, isTrue);

        final loaded = cubit.state as WarehouseLoaded;
        expect(loaded.totalCount, 1);
        expect(loaded.activeCount, 1);
        expect(loaded.defaultWarehouse?.name, 'Showroom POS');

        final updated = await cubit.editWarehouse(
          loaded.warehouses.first.copyWith(name: 'Showroom Main'),
        );
        expect(updated, isTrue);
        expect(
          (cubit.state as WarehouseLoaded).warehouses.first.name,
          'Showroom Main',
        );

        final removed = await cubit.removeWarehouse(
          (cubit.state as WarehouseLoaded).warehouses.first.id!,
        );
        expect(removed, isTrue);
        expect((cubit.state as WarehouseLoaded).warehouses, isEmpty);
      },
    );
  });

  group('SearchWarehousesUseCase', () {
    const search = SearchWarehousesUseCase();
    final sample = [
      WarehouseEntity(
        id: 1,
        name: 'Main Warehouse',
        code: 'WH-001',
        managerName: 'Ali',
        address: 'Riyadh',
        isActive: true,
        isDefault: true,
        createdAt: DateTime(2026),
      ),
      WarehouseEntity(
        id: 2,
        name: 'North Storage',
        code: 'ST-002',
        managerName: 'Sara',
        address: 'Jeddah',
        isActive: false,
        createdAt: DateTime(2026),
      ),
    ];

    test('filters by query across name, code, manager, and address', () {
      expect(search(sample, query: 'wh-001'), hasLength(1));
      expect(search(sample, query: 'sara').first.id, 2);
      expect(search(sample, query: 'riyadh').first.id, 1);
    });

    test('filters by active and inactive status', () {
      expect(
        search(
          sample,
          statusFilter: WarehouseStatusFilter.active,
        ).map((w) => w.id),
        [1],
      );
      expect(
        search(
          sample,
          statusFilter: WarehouseStatusFilter.inactive,
        ).map((w) => w.id),
        [2],
      );
    });
  });
}
