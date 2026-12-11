import 'dart:convert';
import 'package:bokrah_retailer/app/features/suppliers/data/models/supplier_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract class SuppliersLocalDataSource {
  Future<List<SupplierModel>> getAllSuppliers();
  Future<SupplierModel?> getSupplierById(int id);
  Future<SupplierModel?> saveSupplier(SupplierModel supplier);
  Future<bool> updateSupplier(SupplierModel supplier);
  Future<bool> deleteSupplier(int id);
}

class SuppliersLocalDataSourceImpl implements SuppliersLocalDataSource {
  static const String _suppliersKey = 'suppliers_list';
  final SharedPreferences? _prefs;

  SuppliersLocalDataSourceImpl({SharedPreferences? prefs}) : _prefs = prefs;

  Future<SharedPreferences> get _instance async =>
      _prefs ?? await SharedPreferences.getInstance();

  @override
  Future<List<SupplierModel>> getAllSuppliers() async {
    final prefs = await _instance;
    final jsonList = prefs.getStringList(_suppliersKey) ?? const [];

    final suppliers = <SupplierModel>[];
    for (final raw in jsonList) {
      try {
        final decoded = json.decode(raw);
        if (decoded is Map<String, dynamic>) {
          suppliers.add(SupplierModel.fromMap(decoded));
        }
      } catch (_) {
        // Ignore malformed legacy entries instead of crashing the directory.
      }
    }
    return suppliers;
  }

  @override
  Future<SupplierModel?> getSupplierById(int id) async {
    final suppliers = await getAllSuppliers();
    for (final supplier in suppliers) {
      if (supplier.id == id) return supplier;
    }
    return null;
  }

  @override
  Future<SupplierModel?> saveSupplier(SupplierModel supplier) async {
    try {
      final prefs = await _instance;
      final suppliers = await getAllSuppliers();

      var nextId = supplier.id ?? DateTime.now().millisecondsSinceEpoch;
      final existingIds = suppliers.map((s) => s.id).whereType<int>().toSet();
      while (existingIds.contains(nextId)) {
        nextId++;
      }

      final created = SupplierModel.fromEntity(supplier.copyWith(id: nextId));
      suppliers.insert(0, created);

      final encoded = suppliers.map((s) => json.encode(s.toMap())).toList();
      await prefs.setStringList(_suppliersKey, encoded);
      return created;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> updateSupplier(SupplierModel supplier) async {
    try {
      final prefs = await _instance;
      final suppliers = await getAllSuppliers();

      final index = suppliers.indexWhere((s) => s.id == supplier.id);
      if (index == -1) return false;

      suppliers[index] = supplier;
      final encoded = suppliers.map((s) => json.encode(s.toMap())).toList();
      await prefs.setStringList(_suppliersKey, encoded);
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> deleteSupplier(int id) async {
    try {
      final prefs = await _instance;
      final suppliers = await getAllSuppliers();
      final before = suppliers.length;
      suppliers.removeWhere((s) => s.id == id);
      if (suppliers.length == before) return false;

      final encoded = suppliers.map((s) => json.encode(s.toMap())).toList();
      await prefs.setStringList(_suppliersKey, encoded);
      return true;
    } catch (_) {
      return false;
    }
  }
}
