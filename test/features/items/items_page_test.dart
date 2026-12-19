import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bokrah_retailer/app/features/items/data/services/items_service.dart';
import 'package:bokrah_retailer/app/features/items/domain/entities/item_entity.dart';
import 'package:bokrah_retailer/app/features/items/presentation/pages/items_page.dart';

void main() {
  late ItemsService itemsService;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    itemsService = ItemsService();
  });

  testWidgets('ItemsPage renders empty state when there are no items', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: ItemsPage()));
    await tester.pumpAndSettle();

    expect(find.text('العناصر والمنتجات'), findsOneWidget);
    expect(find.text('إضافة عنصر'), findsOneWidget);
  });

  testWidgets(
    'ItemsPage renders multiple added items and filters by search query',
    (tester) async {
      await itemsService.saveItem(
        ItemEntity(
          name: 'شاشة سامسونج 27 بوصة',
          company: 'Samsung',
          brand: 'Odyssey',
          usageStatus: ItemUsageStatus.newItem,
          sellPrice: 1200,
          purchasePrice: 950,
          quantity: 6,
          barcodes: const ['8801001'],
        ),
      );
      await itemsService.saveItem(
        ItemEntity(
          name: 'لوحة مفاتيح ميكانيكية',
          company: 'Keychron',
          brand: 'K2',
          usageStatus: ItemUsageStatus.renew,
          sellPrice: 350,
          purchasePrice: 240,
          quantity: 14,
          barcodes: const ['8801002'],
        ),
      );
      await itemsService.saveItem(
        ItemEntity(
          name: 'سماعة رأس لاسلكية',
          company: 'Sony',
          brand: 'XM5',
          usageStatus: ItemUsageStatus.used,
          sellPrice: 800,
          purchasePrice: 600,
          quantity: 4,
          barcodes: const ['8801003'],
        ),
      );

      // Use a desktop-sized surface so all cards in the grid are laid out cleanly.
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const MaterialApp(home: ItemsPage()));
      await tester.pumpAndSettle();

      expect(find.text('شاشة سامسونج 27 بوصة'), findsOneWidget);
      expect(find.text('لوحة مفاتيح ميكانيكية'), findsOneWidget);
      expect(find.text('سماعة رأس لاسلكية'), findsOneWidget);

      // Search by barcode to narrow down to a single item
      await tester.enterText(find.byType(TextField), '8801002');
      await tester.pump();

      expect(find.text('لوحة مفاتيح ميكانيكية'), findsOneWidget);
      expect(find.text('شاشة سامسونج 27 بوصة'), findsNothing);
      expect(find.text('سماعة رأس لاسلكية'), findsNothing);
    },
  );

  testWidgets(
    'ItemsPage renders multiple colors on cards and filters by color',
    (tester) async {
      await itemsService.saveItem(
        ItemEntity(
          name: 'حقيبة ظهر',
          colors: const ['أسود', 'أزرق', 'رمادي', 'أخضر'],
          sellPrice: 150,
          purchasePrice: 90,
          quantity: 10,
        ),
      );
      await itemsService.saveItem(
        ItemEntity(
          name: 'زجاجة ماء',
          colors: const ['وردي', 'أبيض'],
          sellPrice: 40,
          purchasePrice: 20,
          quantity: 25,
        ),
      );

      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const MaterialApp(home: ItemsPage()));
      await tester.pumpAndSettle();

      expect(find.text('أسود'), findsOneWidget);
      expect(find.text('أزرق'), findsOneWidget);
      expect(find.text('رمادي'), findsOneWidget);
      expect(find.text('+1'), findsOneWidget);
      expect(find.text('وردي'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'وردي');
      await tester.pump();

      expect(find.text('زجاجة ماء'), findsOneWidget);
      expect(find.text('حقيبة ظهر'), findsNothing);
    },
  );

  testWidgets(
    'ItemsPage renders multiple colors on cards and filters by color',
    (tester) async {
      await itemsService.saveItem(
        ItemEntity(
          name: 'حقيبة ظهر',
          colors: const ['أسود', 'أزرق', 'رمادي', 'أخضر'],
          sellPrice: 150,
          purchasePrice: 90,
          quantity: 10,
        ),
      );
      await itemsService.saveItem(
        ItemEntity(
          name: 'زجاجة ماء',
          colors: const ['وردي', 'أبيض'],
          sellPrice: 40,
          purchasePrice: 20,
          quantity: 25,
        ),
      );

      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const MaterialApp(home: ItemsPage()));
      await tester.pumpAndSettle();

      expect(find.text('أسود'), findsOneWidget);
      expect(find.text('أزرق'), findsOneWidget);
      expect(find.text('رمادي'), findsOneWidget);
      expect(find.text('+1'), findsOneWidget);
      expect(find.text('وردي'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'وردي');
      await tester.pump();

      expect(find.text('زجاجة ماء'), findsOneWidget);
      expect(find.text('حقيبة ظهر'), findsNothing);
    },
  );

  testWidgets(
    'ItemsPage renders multiple popular names on cards and filters by popular name',
    (tester) async {
      await itemsService.saveItem(
        ItemEntity(
          name: 'محول طاقة 65 واط',
          popularNames: const ['شاحن سريع', 'راس تايب سي', 'شاحن لابتوب'],
          sellPrice: 120,
          purchasePrice: 80,
          quantity: 12,
        ),
      );
      await itemsService.saveItem(
        ItemEntity(
          name: 'كابل صوت 3.5 ملم',
          popularNames: const ['وصلة أوكس'],
          sellPrice: 25,
          purchasePrice: 10,
          quantity: 30,
        ),
      );

      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const MaterialApp(home: ItemsPage()));
      await tester.pumpAndSettle();

      expect(find.text('شاحن سريع'), findsOneWidget);
      expect(find.text('راس تايب سي'), findsOneWidget);
      expect(find.text('+1'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'أوكس');
      await tester.pump();

      expect(find.text('كابل صوت 3.5 ملم'), findsOneWidget);
      expect(find.text('محول طاقة 65 واط'), findsNothing);
    },
  );

  testWidgets(
    'ItemsPage opens AI settings dialog from both standalone AppBar and embedded filter header',
    (tester) async {
      await tester.pumpWidget(const MaterialApp(home: ItemsPage()));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey('items_appbar_ai_settings_button')),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('ai_settings_dialog')), findsOneWidget);

      await tester.tap(find.text('إلغاء'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('ai_settings_dialog')), findsNothing);

      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: ItemsPage(showAppBar: false))),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('items_ai_settings_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('ai_settings_dialog')), findsOneWidget);
    },
  );
}
