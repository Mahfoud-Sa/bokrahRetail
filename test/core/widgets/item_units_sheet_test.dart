import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/core/widgets/sheets/item_units_sheet.dart';
import 'package:bokrah_retailer/app/features/units/domain/entities/measurement_entity.dart';
import 'package:bokrah_retailer/app/features/units/domain/entities/unit_entity.dart';

void main() {
  testWidgets(
    'ItemUnitsSheet supports cross-measurement item base unit switching, removal, and safe dialog disposal',
    (tester) async {
      List<UnitEntity>? updatedUnits;

      const measurements = [
        MeasurementEntity(id: 1, name: 'Count'),
        MeasurementEntity(id: 2, name: 'Weight'),
      ];
      const systemUnits = [
        UnitEntity(
          id: 1,
          name: 'Kilogram',
          symbol: 'kg',
          measurementId: 2,
          factor: 1000.0,
          itemId: 0,
        ),
        UnitEntity(
          id: 2,
          name: 'Sack',
          symbol: 'sack',
          measurementId: 1,
          factor: 1.0,
          itemId: 0,
        ),
      ];
      // Cross-measurement item units: 1 Sack [Count] = 25 kg [Weight]
      const itemUnits = [
        UnitEntity(
          name: 'Kilogram',
          symbol: 'kg',
          measurementId: 2,
          factor: 1.0,
          itemId: 10,
          isItemBaseUnit: true,
        ),
        UnitEntity(
          name: 'Sack',
          symbol: 'sack',
          measurementId: 1,
          factor: 25.0,
          itemId: 10,
          isItemBaseUnit: false,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SizedBox(
              height: 600,
              child: ItemUnitsSheet(
                units: itemUnits,
                itemId: 10,
                measurements: measurements,
                systemUnits: systemUnits,
                onUnitsChanged: (units) => updatedUnits = units,
              ),
            ),
          ),
        ),
      );

      expect(find.text('Manage Item Units'), findsOneWidget);
      expect(find.text('Kilogram (kg)'), findsOneWidget);
      expect(find.text('Sack (sack)'), findsOneWidget);
      expect(find.text('Item Base Unit'), findsOneWidget);
      expect(find.text('1 sack = 25 kg'), findsOneWidget);

      // Promote Sack to be the new Item Base Unit -> Kilogram becomes 0.04 sack
      await tester.tap(find.byIcon(Icons.star_border));
      await tester.pump();

      expect(updatedUnits, isNotNull);
      expect(updatedUnits![1].isItemBaseUnit, isTrue);
      expect(updatedUnits![1].factor, 1.0);
      expect(updatedUnits![0].isItemBaseUnit, isFalse);
      expect(updatedUnits![0].factor, 0.04);
      expect(find.text('1 kg = 0.04 sack'), findsOneWidget);

      // Remove the non-base unit (now Kilogram)
      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pump();

      expect(updatedUnits!.length, 1);
      expect(updatedUnits!.first.name, 'Sack');

      // Open and dismiss both dialogs to verify controllers are disposed safely
      await tester.tap(find.text('Create New Unit'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Add Unit'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'ItemUnitsSheet blocks creating a custom unit with a duplicate name',
    (tester) async {
      List<UnitEntity>? updatedUnits;

      const measurements = [
        MeasurementEntity(id: 1, name: 'Count'),
        MeasurementEntity(id: 2, name: 'Weight'),
      ];
      const systemUnits = [
        UnitEntity(
          id: 1,
          name: 'Kilogram',
          symbol: 'kg',
          measurementId: 2,
          factor: 1000.0,
          itemId: 0,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SizedBox(
              height: 600,
              child: ItemUnitsSheet(
                units: const [],
                itemId: 10,
                measurements: measurements,
                systemUnits: systemUnits,
                onUnitsChanged: (units) => updatedUnits = units,
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Create New Unit'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Unit Name *'),
        '  kilogram  ',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('A unit with this name already exists'), findsOneWidget);
      expect(updatedUnits, isNull);
    },
  );
}
