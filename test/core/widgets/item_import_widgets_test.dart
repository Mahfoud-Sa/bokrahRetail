import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/core/widgets/widgets.dart';
import 'package:bokrah_retailer/app/features/items/domain/entities/item_entity.dart';
import 'package:bokrah_retailer/app/features/items/domain/usecases/item_catalog_importer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget wrap(Widget child) {
    return MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: child),
    );
  }

  testWidgets(
    'ItemImportBar triggers file, paste, existing, and template actions',
    (tester) async {
      var fileTapped = false;
      var pasteTapped = false;
      var existingTapped = false;
      ItemImportTemplateType? templateSelected;

      await tester.pumpWidget(
        wrap(
          ItemImportBar(
            onImportFromFile: () => fileTapped = true,
            onPasteImport: () => pasteTapped = true,
            onImportFromExisting: () => existingTapped = true,
            onDownloadTemplate: (t) => templateSelected = t,
          ),
        ),
      );

      await tester.tap(find.byKey(const ValueKey('item_import_file_button')));
      await tester.tap(find.byKey(const ValueKey('item_import_paste_button')));
      await tester.tap(
        find.byKey(const ValueKey('item_import_existing_button')),
      );
      expect(fileTapped, isTrue);
      expect(pasteTapped, isTrue);
      expect(existingTapped, isTrue);

      await tester.tap(
        find.byKey(const ValueKey('item_import_template_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('CSV Template (.csv)'));
      await tester.pumpAndSettle();

      expect(templateSelected, ItemImportTemplateType.csv);
    },
  );

  testWidgets(
    'ItemImportDialog enforces single selection for Fill Form and allows bulk save',
    (tester) async {
      ItemImportDialogDecision? decision;

      final result = ItemImportResult(
        format: ItemImportFormat.csv,
        rows: [
          ItemImportRow(
            rowNumber: 2,
            status: ItemImportRowStatus.ready,
            rawName: 'Item One',
            item: ItemEntity(name: 'Item One', baseUnitName: 'Piece'),
          ),
          ItemImportRow(
            rowNumber: 3,
            status: ItemImportRowStatus.ready,
            rawName: 'Item Two',
            item: ItemEntity(name: 'Item Two', baseUnitName: 'Box'),
          ),
          const ItemImportRow(
            rowNumber: 4,
            status: ItemImportRowStatus.invalid,
            issue: ItemImportRowIssue.missingName,
          ),
        ],
      );

      await tester.pumpWidget(
        wrap(
          Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                decision = await ItemImportDialog.show(
                  context,
                  sourceLabel: 'catalog.csv',
                  result: result,
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('item_import_preview_dialog')),
        findsOneWidget,
      );
      expect(find.text('Import Selected (2)'), findsOneWidget);

      // Fill Form should be disabled while 2 rows are selected.
      final fillButton = tester.widget<OutlinedButton>(
        find.byKey(const ValueKey('item_import_fill_form_button')),
      );
      expect(fillButton.onPressed, isNull);

      // Uncheck the second item so only 1 row remains selected.
      await tester.tap(find.text('Item Two'));
      await tester.pump();

      await tester.tap(
        find.byKey(const ValueKey('item_import_fill_form_button')),
      );
      await tester.pumpAndSettle();

      expect(decision, isNotNull);
      expect(decision!.action, ItemImportAction.fillForm);
      expect(decision!.selectedRows.single.rawName, 'Item One');
    },
  );

  testWidgets('ItemPasteImportDialog returns pasted text on analyze', (
    tester,
  ) async {
    String? pasted;

    await tester.pumpWidget(
      wrap(
        Builder(
          builder: (context) => ElevatedButton(
            onPressed: () async {
              pasted = await ItemPasteImportDialog.show(context);
            },
            child: const Text('Paste'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Paste'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('item_paste_import_field')),
      'Item Name\tSell Price\nCable\t15',
    );
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('item_paste_analyze_button')));
    await tester.pumpAndSettle();

    expect(pasted, 'Item Name\tSell Price\nCable\t15');
  });

  testWidgets('ExistingItemPickerDialog filters and returns tapped item', (
    tester,
  ) async {
    ItemEntity? picked;
    final items = [
      ItemEntity(id: 1, name: 'Samsung TV', brand: 'Samsung'),
      ItemEntity(id: 2, name: 'Apple iPhone', brand: 'Apple'),
    ];

    await tester.pumpWidget(
      wrap(
        Builder(
          builder: (context) => ElevatedButton(
            onPressed: () async {
              picked = await ExistingItemPickerDialog.show(
                context,
                items: items,
              );
            },
            child: const Text('Pick'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Pick'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('existing_item_picker_search')),
      'Apple',
    );
    await tester.pump();

    expect(find.text('Samsung TV'), findsNothing);
    expect(find.text('Apple iPhone'), findsOneWidget);

    await tester.tap(find.text('Apple iPhone'));
    await tester.pumpAndSettle();

    expect(picked?.id, 2);
  });
}
