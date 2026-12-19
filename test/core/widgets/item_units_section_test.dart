import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/core/widgets/widgets.dart';
import 'package:bokrah_retailer/app/features/items/data/models/item_model.dart';
import 'package:bokrah_retailer/app/features/units/domain/entities/unit_entity.dart';

void main() {
  Widget buildHarness({
    required String initialBaseUnitName,
    required List<UnitEntity> initialUnits,
    required ValueChanged<String> onBaseUnitNameChanged,
    required ValueChanged<List<UnitEntity>> onUnitsChanged,
  }) {
    var baseName = initialBaseUnitName;
    var current = List<UnitEntity>.from(initialUnits);
    return MaterialApp(
      locale: const Locale('ar'),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: StatefulBuilder(
          builder: (context, setState) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: ItemUnitsSection(
                baseUnitName: baseName,
                onBaseUnitNameChanged: (updatedBase) {
                  setState(() => baseName = updatedBase);
                  onBaseUnitNameChanged(updatedBase);
                },
                units: current,
                itemId: 1,
                onUnitsChanged: (updated) {
                  setState(() => current = updated);
                  onUnitsChanged(updated);
                },
              ),
            );
          },
        ),
      ),
    );
  }

  test('ItemModel persists baseUnitName on the item record', () {
    final model = ItemModel(name: 'سلك شبكة Cat6', baseUnitName: 'متر');
    final map = model.toMap();
    expect(map['baseUnitName'], 'متر');

    final restored = ItemModel.fromMap(map);
    expect(restored.baseUnitName, 'متر');

    // Legacy items without baseUnitName default safely to 'حبة'
    final legacy = ItemModel.fromMap({'name': 'صنف قديم'});
    expect(legacy.baseUnitName, 'حبة');
  });

  testWidgets(
    'sets base unit on item, adds two same-name rolls (305م and 500م), chains carton, and supports general name',
    (tester) async {
      var latestBase = 'حبة';
      List<UnitEntity> latestUnits = const [];

      await tester.pumpWidget(
        buildHarness(
          initialBaseUnitName: latestBase,
          initialUnits: latestUnits,
          onBaseUnitNameChanged: (b) => latestBase = b,
          onUnitsChanged: (u) => latestUnits = u,
        ),
      );
      await tester.pump();

      // Switch base unit to 'متر' in 1 tap via preset chip
      await tester.tap(find.widgetWithText(ChoiceChip, 'متر'));
      await tester.pump();
      expect(latestBase, 'متر');

      // Base unit is NOT shown as a cluttered ListTile row
      expect(find.byType(ListTile), findsNothing);

      // TextFields: [0] = base unit, [1] = new unit name, [2] = quantity
      final textFields = find.byType(TextField);

      // Add first لفة = 305 متر
      await tester.enterText(textFields.at(1), 'لفة');
      await tester.enterText(textFields.at(2), '305');
      await tester.tap(find.text('إضافة وحدة'));
      await tester.pump();

      // Add second لفة = 500 متر (parent defaults back to base unit 'متر'!)
      await tester.enterText(textFields.at(1), 'لفة');
      await tester.enterText(textFields.at(2), '500');
      await tester.tap(find.text('إضافة وحدة'));
      await tester.pump();

      expect(latestUnits.length, 3); // base + 2 rolls
      expect(find.byType(ListTile), findsNWidgets(2));
      expect(
        find.descendant(
          of: find.byType(ListTile),
          matching: find.text('لفة (305 متر)'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(ListTile),
          matching: find.text('لفة (500 متر)'),
        ),
        findsOneWidget,
      );

      // Chain كرتون = 12 of لفة (305 متر) -> 3660 متر
      await tester.tap(find.byType(DropdownButtonFormField<int>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('لفة (305 متر)').last);
      await tester.pumpAndSettle();

      await tester.enterText(textFields.at(1), 'كرتون');
      await tester.enterText(textFields.at(2), '12');
      await tester.tap(find.text('إضافة وحدة'));
      await tester.pump();

      expect(latestUnits.last.name, 'كرتون');
      expect(latestUnits.last.factor, 3660.0);
      expect(
        find.text('1 كرتون = 12 لفة (305 متر) = 3660 متر'),
        findsOneWidget,
      );

      // Assign optional general name to first لفة
      await tester.tap(find.byIcon(Icons.label_outline).first);
      await tester.pumpAndSettle();

      final dialogField = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      );
      await tester.enterText(dialogField, 'لفة شبكات صغيرة');
      await tester.tap(find.text('حفظ'));
      await tester.pumpAndSettle();

      expect(latestUnits[1].generalName, 'لفة شبكات صغيرة');
      expect(find.text('لفة شبكات صغيرة'), findsOneWidget);
    },
  );

  testWidgets('rejects non-positive quantity without adding unit', (
    tester,
  ) async {
    var changedCalls = 0;

    await tester.pumpWidget(
      buildHarness(
        initialBaseUnitName: 'متر',
        initialUnits: const [],
        onBaseUnitNameChanged: (_) {},
        onUnitsChanged: (_) => changedCalls += 1,
      ),
    );
    await tester.pump();

    final textFields = find.byType(TextField);
    await tester.enterText(textFields.at(1), 'لفة');
    await tester.enterText(textFields.at(2), '0');
    await tester.tap(find.text('إضافة وحدة'));
    await tester.pump();

    expect(changedCalls, 0);
    expect(find.text('يرجى إدخال رقم أكبر من الصفر'), findsOneWidget);
  });

  testWidgets('opens help dialog explaining item units when help icon tapped', (
    tester,
  ) async {
    await tester.pumpWidget(
      buildHarness(
        initialBaseUnitName: 'متر',
        initialUnits: const [],
        onBaseUnitNameChanged: (_) {},
        onUnitsChanged: (_) {},
      ),
    );
    await tester.pump();

    final helpButton = find.byIcon(Icons.help_outline_rounded);
    expect(helpButton, findsOneWidget);

    await tester.tap(helpButton);
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('كيف تعمل وحدات الصنف؟'), findsOneWidget);
    expect(find.text('1. الوحدة الأساسية'), findsOneWidget);
    expect(find.text('مثال سريع (سلك شبكة)'), findsOneWidget);

    await tester.tap(find.text('إغلاق'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
  });
}
