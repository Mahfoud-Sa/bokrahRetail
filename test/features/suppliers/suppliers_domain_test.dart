import 'package:bokrah_retailer/app/features/purchases/domain/entities/purchase_invoice_entity.dart';
import 'package:bokrah_retailer/app/features/suppliers/data/datasources/suppliers_local_datasource.dart';
import 'package:bokrah_retailer/app/features/suppliers/data/models/supplier_model.dart';
import 'package:bokrah_retailer/app/features/suppliers/data/repositories/suppliers_repository_impl.dart';
import 'package:bokrah_retailer/app/features/suppliers/domain/entities/supplier_entity.dart';
import 'package:bokrah_retailer/app/features/suppliers/domain/usecases/supplier_usecases.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('SupplierEntity', () {
    test('localizedName and secondaryName respect locale and fallbacks', () {
      final supplier = SupplierEntity(
        id: 1,
        arabicName: 'مؤسسة التقنية',
        englishName: 'Tech Corp',
      );

      expect(supplier.localizedName(true), 'مؤسسة التقنية');
      expect(supplier.localizedName(false), 'Tech Corp');
      expect(supplier.secondaryName(true), 'Tech Corp');
      expect(supplier.secondaryName(false), 'مؤسسة التقنية');

      final sameName = SupplierEntity(arabicName: 'Acme', englishName: 'Acme');
      expect(sameName.secondaryName(false), isNull);
    });

    test(
      'matches searches across name, code, contact, phone, email, and tax',
      () {
        final supplier = SupplierEntity(
          id: 7,
          arabicName: 'شركة الرواد',
          englishName: 'Al-Ruwad Trading',
          code: 'SUP-007',
          contactPerson: 'Khaled Ali',
          phone: '771234567',
          email: 'sales@ruwad.com',
          taxNumber: '30011223344',
          commercialRegistration: 'CR-9988',
        );

        expect(supplier.matches('رواد'), isTrue);
        expect(supplier.matches('sup-007'), isTrue);
        expect(supplier.matches('khaled'), isTrue);
        expect(supplier.matches('771234'), isTrue);
        expect(supplier.matches('sales@ruwad'), isTrue);
        expect(supplier.matches('3001122'), isTrue);
        expect(supplier.matches('CR-9988'), isTrue);
        expect(supplier.matches('nonexistent'), isFalse);
      },
    );
  });

  group('Supplier use cases and SharedPreferences persistence', () {
    late SuppliersRepositoryImpl repository;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      repository = SuppliersRepositoryImpl(
        localDataSource: SuppliersLocalDataSourceImpl(prefs: prefs),
      );
    });

    test(
      'save, update, toggle status, and delete supplier end-to-end',
      () async {
        final save = SaveSupplierUseCase(repository);
        final getAll = GetAllSuppliersUseCase(repository);
        final update = UpdateSupplierUseCase(repository);
        final toggle = ToggleSupplierStatusUseCase(repository);
        final delete = DeleteSupplierUseCase(repository);

        final created = await save(
          SupplierEntity(
            arabicName: '  مورد النخبة  ',
            englishName: '',
            code: '  SUP-01  ',
            phone: '777000111',
          ),
        );

        expect(created, isNotNull);
        expect(created!.id, isNotNull);
        expect(created.arabicName, 'مورد النخبة');
        expect(created.englishName, 'مورد النخبة');
        expect(created.code, 'SUP-01');
        expect(created.isActive, isTrue);

        final updatedOk = await update(
          created.copyWith(englishName: 'Elite Supplier'),
        );
        expect(updatedOk, isTrue);

        final afterUpdate = await getAll();
        expect(afterUpdate, hasLength(1));
        expect(afterUpdate.first.englishName, 'Elite Supplier');

        final toggledOk = await toggle(afterUpdate.first);
        expect(toggledOk, isTrue);

        final afterToggle = await getAll();
        expect(afterToggle.first.isActive, isFalse);

        final deletedOk = await delete(created.id!);
        expect(deletedOk, isTrue);
        expect(await getAll(), isEmpty);
      },
    );

    test('save rejects empty arabic and english names', () async {
      final save = SaveSupplierUseCase(repository);
      await expectLater(
        () => save(SupplierEntity(arabicName: '   ', englishName: '')),
        throwsArgumentError,
      );
    });

    test('SearchSuppliersUseCase filters by status and query', () {
      const search = SearchSuppliersUseCase();
      final suppliers = [
        SupplierModel(
          id: 1,
          arabicName: 'مورد نشط',
          englishName: 'Active Co',
          isActive: true,
        ),
        SupplierModel(
          id: 2,
          arabicName: 'مورد متوقف',
          englishName: 'Paused Co',
          isActive: false,
        ),
      ];

      expect(
        search(suppliers, statusFilter: SupplierStatusFilter.active),
        hasLength(1),
      );
      expect(
        search(suppliers, statusFilter: SupplierStatusFilter.inactive).first.id,
        2,
      );
      expect(search(suppliers, query: 'active').first.id, 1);
    });

    test(
      'GetSupplierPurchaseInvoicesUseCase matches by id and legacy name',
      () {
        const resolver = GetSupplierPurchaseInvoicesUseCase();
        final supplier = SupplierEntity(
          id: 42,
          arabicName: 'مؤسسة الفجر',
          englishName: 'Al-Fajr Supplies',
        );
        final now = DateTime(2026, 12, 10);

        final invoices = [
          PurchaseInvoiceEntity(
            id: 1,
            invoiceNumber: 'PUR-20261210-0001',
            supplierId: 42,
            supplierName: 'Old Name',
            warehouseId: 1,
            warehouseName: 'Main',
            createdAt: now,
            items: const [],
            subtotal: 100,
            total: 100,
          ),
          PurchaseInvoiceEntity(
            id: 2,
            invoiceNumber: 'PUR-20261210-0002',
            supplierName: 'Al-Fajr Supplies',
            warehouseId: 1,
            warehouseName: 'Main',
            createdAt: now,
            items: const [],
            subtotal: 200,
            total: 200,
          ),
          PurchaseInvoiceEntity(
            id: 3,
            invoiceNumber: 'PUR-20261210-0003',
            supplierId: 99,
            supplierName: 'Al-Fajr Supplies',
            warehouseId: 1,
            warehouseName: 'Main',
            createdAt: now,
            items: const [],
            subtotal: 300,
            total: 300,
          ),
        ];

        final matched = resolver(supplier, invoices);
        expect(matched.map((e) => e.id).toList(), [1, 2]);
      },
    );
  });
}
