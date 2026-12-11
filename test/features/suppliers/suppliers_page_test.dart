import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/purchases/domain/entities/purchase_invoice_entity.dart';
import 'package:bokrah_retailer/app/features/purchases/domain/repositories/purchase_invoices_repository.dart';
import 'package:bokrah_retailer/app/features/purchases/domain/usecases/purchase_invoice_usecases.dart';
import 'package:bokrah_retailer/app/features/suppliers/domain/entities/supplier_entity.dart';
import 'package:bokrah_retailer/app/features/suppliers/domain/repositories/suppliers_repository.dart';
import 'package:bokrah_retailer/app/features/suppliers/domain/usecases/supplier_usecases.dart';
import 'package:bokrah_retailer/app/features/suppliers/presentation/cubits/suppliers_cubit.dart';
import 'package:bokrah_retailer/app/features/suppliers/presentation/pages/suppliers_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _InMemorySuppliersRepository implements SuppliersRepository {
  final List<SupplierEntity> _items;
  int _nextId = 100;

  _InMemorySuppliersRepository(List<SupplierEntity> initial)
    : _items = List<SupplierEntity>.from(initial);

  @override
  Future<List<SupplierEntity>> getAllSuppliers() async =>
      List<SupplierEntity>.unmodifiable(_items);

  @override
  Future<SupplierEntity?> getSupplierById(int id) async {
    for (final s in _items) {
      if (s.id == id) return s;
    }
    return null;
  }

  @override
  Future<SupplierEntity?> saveSupplier(SupplierEntity supplier) async {
    final created = supplier.copyWith(id: supplier.id ?? _nextId++);
    _items.insert(0, created);
    return created;
  }

  @override
  Future<bool> updateSupplier(SupplierEntity supplier) async {
    final idx = _items.indexWhere((s) => s.id == supplier.id);
    if (idx == -1) return false;
    _items[idx] = supplier;
    return true;
  }

  @override
  Future<bool> deleteSupplier(int id) async {
    final before = _items.length;
    _items.removeWhere((s) => s.id == id);
    return _items.length < before;
  }
}

class _InMemoryPurchaseRepo implements PurchaseInvoicesRepository {
  final List<PurchaseInvoiceEntity> _invoices;

  _InMemoryPurchaseRepo(this._invoices);

  @override
  Future<List<PurchaseInvoiceEntity>> getAllPurchaseInvoices() async =>
      _invoices;

  @override
  Future<PurchaseInvoiceEntity?> getPurchaseInvoiceById(int id) async => null;

  @override
  Future<PurchaseInvoiceEntity?> savePurchaseInvoice(
    PurchaseInvoiceEntity invoice,
  ) async => invoice;
}

Widget _wrap(Widget child, {Locale locale = const Locale('en')}) {
  return MaterialApp(
    locale: locale,
    theme: BkTheme.light(arabic: locale.languageCode == 'ar'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: child,
  );
}

SuppliersCubit _buildCubit(
  SuppliersRepository repo, [
  List<PurchaseInvoiceEntity> invoices = const [],
]) {
  return SuppliersCubit(
    getAllSuppliers: GetAllSuppliersUseCase(repo),
    saveSupplier: SaveSupplierUseCase(repo),
    updateSupplier: UpdateSupplierUseCase(repo),
    deleteSupplier: DeleteSupplierUseCase(repo),
    toggleSupplierStatus: ToggleSupplierStatusUseCase(repo),
    getAllPurchaseInvoices: GetAllPurchaseInvoicesUseCase(
      _InMemoryPurchaseRepo(invoices),
    ),
  );
}

void main() {
  testWidgets('admin can add a supplier from SuppliersPage', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final repo = _InMemorySuppliersRepository([]);
    final cubit = _buildCubit(repo);
    addTearDown(cubit.close);
    await cubit.loadSuppliers();

    await tester.pumpWidget(
      _wrap(SuppliersPage(cubit: cubit, canManageOverride: true)),
    );
    await tester.pump();

    expect(find.text('No suppliers yet'), findsOneWidget);
    expect(find.byKey(const ValueKey('suppliers_add_button')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('suppliers_add_button')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('supplier_arabic_name_field')),
      'شركة الأفق',
    );
    await tester.enterText(
      find.byKey(const ValueKey('supplier_english_name_field')),
      'Horizon Wholesale',
    );
    await tester.enterText(
      find.byKey(const ValueKey('supplier_code_field')),
      'SUP-101',
    );
    await tester.enterText(
      find.byKey(const ValueKey('supplier_phone_field')),
      '777112233',
    );

    await tester.tap(find.byKey(const ValueKey('supplier_save_button')));
    await tester.pumpAndSettle();

    expect(find.text('Horizon Wholesale'), findsOneWidget);
    expect(find.text('SUP-101'), findsOneWidget);
    expect(find.text('777112233'), findsOneWidget);
  });

  testWidgets('non-admin sees read-only notice and no management actions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final repo = _InMemorySuppliersRepository([
      SupplierEntity(
        id: 1,
        arabicName: 'مورد السلام',
        englishName: 'Salam Trading',
        phone: '771000222',
      ),
    ]);
    final cubit = _buildCubit(repo);
    addTearDown(cubit.close);
    await cubit.loadSuppliers();

    await tester.pumpWidget(
      _wrap(SuppliersPage(cubit: cubit, canManageOverride: false)),
    );
    await tester.pump();

    expect(
      find.text('View-only mode: Admin access is required to manage suppliers'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('suppliers_add_button')), findsNothing);
    expect(find.byIcon(Icons.edit_outlined), findsNothing);
    expect(find.byIcon(Icons.delete_outline), findsNothing);
    expect(find.text('Salam Trading'), findsOneWidget);
  });

  testWidgets('supplier details dialog displays linked purchase history', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final supplier = SupplierEntity(
      id: 5,
      arabicName: 'مؤسسة الخليج',
      englishName: 'Gulf Electronics',
      code: 'SUP-005',
      taxNumber: '30099887766',
    );
    final invoice = PurchaseInvoiceEntity(
      id: 10,
      invoiceNumber: 'PUR-20261210-0001',
      supplierId: 5,
      supplierName: 'Gulf Electronics',
      warehouseId: 1,
      warehouseName: 'Main Warehouse',
      createdAt: DateTime(2026, 12, 10),
      items: const [],
      subtotal: 450,
      total: 450,
      paymentStatus: PurchasePaymentStatus.unpaid,
      currencyCode: 'YER',
    );

    final repo = _InMemorySuppliersRepository([supplier]);
    final cubit = _buildCubit(repo, [invoice]);
    addTearDown(cubit.close);
    await cubit.loadSuppliers();

    await tester.pumpWidget(
      _wrap(SuppliersPage(cubit: cubit, canManageOverride: true)),
    );
    await tester.pump();

    await tester.tap(find.text('Gulf Electronics'));
    await tester.pumpAndSettle();

    expect(find.text('Purchase History'), findsOneWidget);
    expect(find.text('PUR-20261210-0001'), findsOneWidget);
    expect(find.text('450.00 YER'), findsOneWidget);
  });
}
