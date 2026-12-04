import 'dart:convert';
import 'package:bokrah_retailer/app/features/sales/data/models/sale_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract class SalesLocalDataSource {
  Future<List<SaleModel>> getAllSales();
  Future<SaleModel?> getSaleById(int id);
  Future<SaleModel?> saveSale(SaleModel sale);
}

class SalesLocalDataSourceImpl implements SalesLocalDataSource {
  static const String _salesKey = 'sales_list';
  final SharedPreferences? _prefs;

  SalesLocalDataSourceImpl({SharedPreferences? prefs}) : _prefs = prefs;

  Future<SharedPreferences> get _instance async =>
      _prefs ?? await SharedPreferences.getInstance();

  @override
  Future<List<SaleModel>> getAllSales() async {
    final prefs = await _instance;
    final rawList = prefs.getStringList(_salesKey) ?? const [];
    final sales = <SaleModel>[];

    for (final raw in rawList) {
      try {
        final decoded = json.decode(raw);
        if (decoded is Map) {
          sales.add(SaleModel.fromMap(Map<String, dynamic>.from(decoded)));
        }
      } catch (_) {
        // Skip corrupted entries gracefully.
      }
    }

    sales.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return sales;
  }

  @override
  Future<SaleModel?> getSaleById(int id) async {
    final sales = await getAllSales();
    for (final sale in sales) {
      if (sale.id == id) return sale;
    }
    return null;
  }

  @override
  Future<SaleModel?> saveSale(SaleModel sale) async {
    try {
      final prefs = await _instance;
      final existing = await getAllSales();

      final nowId = DateTime.now().millisecondsSinceEpoch;
      final maxExistingId = existing.fold<int>(
        0,
        (max, current) =>
            (current.id != null && current.id! > max) ? current.id! : max,
      );
      final generatedId = nowId > maxExistingId ? nowId : maxExistingId + 1;

      final saved = sale.id != null
          ? sale
          : SaleModel.fromEntity(sale.copyWith(id: generatedId));

      final nextList = [saved, ...existing];
      final encoded = nextList.map((s) => json.encode(s.toMap())).toList();
      final ok = await prefs.setStringList(_salesKey, encoded);
      return ok ? saved : null;
    } catch (_) {
      return null;
    }
  }
}
