import 'dart:convert';
import 'package:bokrah_retailer/app/features/purchases/data/models/purchase_invoice_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract class PurchaseInvoicesLocalDataSource {
  Future<List<PurchaseInvoiceModel>> getAllPurchaseInvoices();
  Future<PurchaseInvoiceModel?> getPurchaseInvoiceById(int id);
  Future<PurchaseInvoiceModel?> savePurchaseInvoice(
    PurchaseInvoiceModel invoice,
  );
}

class PurchaseInvoicesLocalDataSourceImpl
    implements PurchaseInvoicesLocalDataSource {
  static const String _storageKey = 'purchase_invoices_list';
  final SharedPreferences? _prefs;

  PurchaseInvoicesLocalDataSourceImpl({SharedPreferences? prefs})
    : _prefs = prefs;

  Future<SharedPreferences> get _instance async =>
      _prefs ?? await SharedPreferences.getInstance();

  @override
  Future<List<PurchaseInvoiceModel>> getAllPurchaseInvoices() async {
    final prefs = await _instance;
    final rawList = prefs.getStringList(_storageKey) ?? const [];
    final invoices = <PurchaseInvoiceModel>[];

    for (final raw in rawList) {
      try {
        final decoded = json.decode(raw);
        if (decoded is Map) {
          invoices.add(
            PurchaseInvoiceModel.fromMap(Map<String, dynamic>.from(decoded)),
          );
        }
      } catch (_) {
        // Skip corrupted entries gracefully.
      }
    }

    invoices.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return invoices;
  }

  @override
  Future<PurchaseInvoiceModel?> getPurchaseInvoiceById(int id) async {
    final invoices = await getAllPurchaseInvoices();
    for (final invoice in invoices) {
      if (invoice.id == id) return invoice;
    }
    return null;
  }

  @override
  Future<PurchaseInvoiceModel?> savePurchaseInvoice(
    PurchaseInvoiceModel invoice,
  ) async {
    try {
      final prefs = await _instance;
      final existing = await getAllPurchaseInvoices();

      final nowId = DateTime.now().millisecondsSinceEpoch;
      final maxExistingId = existing.fold<int>(
        0,
        (max, current) =>
            (current.id != null && current.id! > max) ? current.id! : max,
      );
      final generatedId = nowId > maxExistingId ? nowId : maxExistingId + 1;

      final saved = invoice.id != null
          ? invoice
          : PurchaseInvoiceModel.fromEntity(invoice.copyWith(id: generatedId));

      final nextList = [saved, ...existing];
      final encoded = nextList.map((i) => json.encode(i.toMap())).toList();
      final ok = await prefs.setStringList(_storageKey, encoded);
      return ok ? saved : null;
    } catch (_) {
      return null;
    }
  }
}
