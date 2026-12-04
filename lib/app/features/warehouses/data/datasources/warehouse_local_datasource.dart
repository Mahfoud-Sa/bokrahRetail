import 'dart:convert';
import 'package:bokrah_retailer/app/features/warehouses/data/models/warehouse_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract class WarehouseLocalDataSource {
  Future<List<WarehouseModel>> getAllWarehouses();
  Future<WarehouseModel?> getWarehouseById(int id);
  Future<WarehouseModel?> saveWarehouse(WarehouseModel warehouse);
  Future<bool> updateWarehouse(WarehouseModel warehouse);
  Future<bool> deleteWarehouse(int id);
  Future<bool> setDefaultWarehouse(int id);
}

class WarehouseLocalDataSourceImpl implements WarehouseLocalDataSource {
  static const String _warehousesKey = 'warehouses_list';
  final SharedPreferences? _prefs;

  WarehouseLocalDataSourceImpl({SharedPreferences? sharedPreferences})
    : _prefs = sharedPreferences;

  Future<SharedPreferences> get _instance async =>
      _prefs ?? await SharedPreferences.getInstance();

  Future<void> _persist(List<WarehouseModel> warehouses) async {
    final prefs = await _instance;
    final encoded = warehouses.map((w) => json.encode(w.toMap())).toList();
    await prefs.setStringList(_warehousesKey, encoded);
  }

  @override
  Future<List<WarehouseModel>> getAllWarehouses() async {
    final prefs = await _instance;
    final jsonList = prefs.getStringList(_warehousesKey) ?? const [];
    return jsonList.map((raw) {
      final map = json.decode(raw) as Map<String, dynamic>;
      return WarehouseModel.fromMap(map);
    }).toList();
  }

  @override
  Future<WarehouseModel?> getWarehouseById(int id) async {
    final warehouses = await getAllWarehouses();
    for (final w in warehouses) {
      if (w.id == id) return w;
    }
    return null;
  }

  @override
  Future<WarehouseModel?> saveWarehouse(WarehouseModel warehouse) async {
    final warehouses = await getAllWarehouses();

    final assignedId = warehouse.id ?? _nextId(warehouses);
    // The very first warehouse created automatically becomes the default.
    final shouldBeDefault = warehouse.isDefault || warehouses.isEmpty;

    final updatedList = shouldBeDefault
        ? warehouses
              .map(
                (w) => WarehouseModel.fromEntity(w.copyWith(isDefault: false)),
              )
              .toList()
        : List<WarehouseModel>.from(warehouses);

    final created = WarehouseModel(
      id: assignedId,
      name: warehouse.name.trim(),
      code: warehouse.code.trim(),
      type: warehouse.type,
      address: warehouse.address.trim(),
      managerName: warehouse.managerName.trim(),
      phone: warehouse.phone.trim(),
      notes: warehouse.notes.trim(),
      isDefault: shouldBeDefault,
      isActive: shouldBeDefault ? true : warehouse.isActive,
      createdAt: warehouse.createdAt,
    );

    updatedList.add(created);
    await _persist(updatedList);
    return created;
  }

  @override
  Future<bool> updateWarehouse(WarehouseModel warehouse) async {
    final warehouses = await getAllWarehouses();
    final index = warehouses.indexWhere((w) => w.id == warehouse.id);
    if (index == -1) return false;

    final normalized = WarehouseModel(
      id: warehouse.id,
      name: warehouse.name.trim(),
      code: warehouse.code.trim(),
      type: warehouse.type,
      address: warehouse.address.trim(),
      managerName: warehouse.managerName.trim(),
      phone: warehouse.phone.trim(),
      notes: warehouse.notes.trim(),
      isDefault: warehouse.isDefault,
      isActive: warehouse.isDefault ? true : warehouse.isActive,
      createdAt: warehouse.createdAt,
    );

    final updatedList = <WarehouseModel>[];
    for (var i = 0; i < warehouses.length; i++) {
      if (i == index) {
        updatedList.add(normalized);
      } else if (normalized.isDefault) {
        updatedList.add(
          WarehouseModel.fromEntity(warehouses[i].copyWith(isDefault: false)),
        );
      } else {
        updatedList.add(warehouses[i]);
      }
    }

    await _persist(updatedList);
    return true;
  }

  @override
  Future<bool> deleteWarehouse(int id) async {
    final warehouses = await getAllWarehouses();
    final index = warehouses.indexWhere((w) => w.id == id);
    if (index == -1) return false;

    final wasDefault = warehouses[index].isDefault;
    warehouses.removeAt(index);

    // If the deleted warehouse was default, promote the first remaining active one.
    if (wasDefault && warehouses.isNotEmpty) {
      final promoteIdx = warehouses.indexWhere((w) => w.isActive);
      final targetIdx = promoteIdx != -1 ? promoteIdx : 0;
      warehouses[targetIdx] = WarehouseModel.fromEntity(
        warehouses[targetIdx].copyWith(isDefault: true, isActive: true),
      );
    }

    await _persist(warehouses);
    return true;
  }

  @override
  Future<bool> setDefaultWarehouse(int id) async {
    final warehouses = await getAllWarehouses();
    final exists = warehouses.any((w) => w.id == id);
    if (!exists) return false;

    final updated = warehouses.map((w) {
      final isTarget = w.id == id;
      return WarehouseModel.fromEntity(
        w.copyWith(isDefault: isTarget, isActive: isTarget ? true : w.isActive),
      );
    }).toList();

    await _persist(updated);
    return true;
  }

  int _nextId(List<WarehouseModel> existing) {
    final now = DateTime.now().millisecondsSinceEpoch;
    var candidate = now;
    while (existing.any((w) => w.id == candidate)) {
      candidate++;
    }
    return candidate;
  }
}
