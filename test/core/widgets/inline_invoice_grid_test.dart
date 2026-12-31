import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/core/widgets/widgets.dart';
import 'package:bokrah_retailer/app/features/items/domain/entities/item_entity.dart';
import 'package:bokrah_retailer/app/features/units/domain/entities/unit_entity.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'InlineInvoiceGrid supports custom price resolver, autocomplete, and row commit callbacks',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final rows = [InvoiceGridRow()];
      addTearDown(() {
        for (final r in rows) {
          r.dispose();
        }
      });

      final catalog = [
        ItemEntity(
          id: 10,
          name: 'Sparkling Water',
          purchasePrice: 1.5,
          sellPrice: 3.0,
          quantity: 20,
        ),
      ];
      final unitsByItem = {
        10: const [
          UnitEntity(
            id: 1,
            name: 'Bottle',
            symbol: 'btl',
            factor: 1.0,
            itemId: 10,
            isItemBaseUnit: true,
          ),
          UnitEntity(
            id: 2,
            name: 'Pack',
            symbol: 'pk',
            factor: 6.0,
            itemId: 10,
          ),
        ],
      };

      int? committedIndex;

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: BkTheme.light(
            arabic: false,
          ).copyWith(splashFactory: InkRipple.splashFactory),
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => InlineInvoiceGrid(
                rows: rows,
                catalogItems: catalog,
                unitsByItemId: unitsByItem,
                currencyCode: 'SAR',
                activeRowIndex: 0,
                enabled: true,
                sectionTitle: 'Sales Items',
                priceColumnLabel: 'Sell Price',
                basePriceResolver: (item) => item.sellPrice,
                onActiveRowChanged: (_) {},
                onChanged: () => setState(() {}),
                onCommitRow: (idx) => committedIndex = idx,
                onDeleteRow: (_) {},
                onAddRow: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sales Items'), findsOneWidget);
      expect(find.text('Sell Price'), findsOneWidget);

      final itemField = find.byType(TextField).first;
      await tester.tap(itemField);
      await tester.enterText(itemField, 'Sparkling');
      await tester.pumpAndSettle();

      // Shows sellPrice (3.00 SAR) from custom basePriceResolver
      expect(find.text('3.00 SAR'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      expect(rows.first.unitPrice, 3.0);
      expect(find.text('Bottle (1)'), findsOneWidget);

      // Press Enter on Qty to commit row 0
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(committedIndex, 0);
    },
  );

  testWidgets('InlineInvoiceGrid does not overflow under tight vertical height', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1024, 300);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final rows = [InvoiceGridRow()];
    addTearDown(() {
      for (final r in rows) {
        r.dispose();
      }
    });

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: BkTheme.light(
          arabic: false,
        ).copyWith(splashFactory: InkRipple.splashFactory),
        home: Scaffold(
          body: SizedBox(
            height: 80,
            child: InlineInvoiceGrid(
              rows: rows,
              catalogItems: const [],
              unitsByItemId: const {},
              currencyCode: 'SAR',
              activeRowIndex: 0,
              enabled: true,
              onActiveRowChanged: (_) {},
              onChanged: () {},
              onCommitRow: (_) {},
              onDeleteRow: (_) {},
              onAddRow: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'InlineInvoiceGrid scrolls horizontally on narrow mobile width with sell price',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final rows = [InvoiceGridRow()];
      addTearDown(() {
        for (final r in rows) {
          r.dispose();
        }
      });

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: BkTheme.light(
            arabic: true,
          ).copyWith(splashFactory: InkRipple.splashFactory),
          home: Scaffold(
            body: InlineInvoiceGrid(
              rows: rows,
              catalogItems: const [],
              unitsByItemId: const {},
              currencyCode: 'SAR',
              activeRowIndex: 0,
              enabled: true,
              showSellPrice: true,
              onActiveRowChanged: (_) {},
              onChanged: () {},
              onCommitRow: (_) {},
              onDeleteRow: (_) {},
              onAddRow: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    },
  );
}
