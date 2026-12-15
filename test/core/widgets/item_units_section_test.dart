import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/core/widgets/widgets.dart';
import 'package:bokrah_retailer/app/features/units/domain/entities/measurement_entity.dart';
import 'package:bokrah_retailer/app/features/units/domain/entities/unit_entity.dart';

void main() {
  const measurements = [
    MeasurementEntity(id: 1, name: 'العدد'),
    MeasurementEntity(id: 4, name: 'الطول'),
  ];

  const systemUnits = [
    UnitEntity(
      id: 1,
      name: 'حبة',
      symbol: 'pcs',
      measurementId: 1,
      factor: 1.0,
      itemId: 0,
    ),
    UnitEntity(
      id: 9,
      name: 'متر',
      symbol: 'm',
      measurementId: 4,
      factor: 100.0,
      itemId: 0,
    ),
    UnitEntity(
      id: 10,
      name: 'لفة 305 متر',
      symbol: 'roll-305m',
      measurementId: 4,
      factor: 30500.0,
      itemId: 0,
    ),
    UnitEntity(
      id: 11,
      name: 'لفة 500 متر',
      symbol: 'roll-500m',
      measurementId: 4,
      factor: 50000.0,
      itemId: 0,
    ),
  ];

  Widget buildHarness({
    required List<UnitEntity> initialUnits,
    required ValueChanged<List<UnitEntity>> onUnitsChanged,
    Locale locale = const Locale('ar'),
  }) {
    List<UnitEntity> current = List<UnitEntity>.from(initialUnits);
    return MaterialApp(
      locale: locale,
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
                units: current,
                itemId: 1,
                measurements: measurements,
                systemUnits: systemUnits,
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

  testWidgets(
    'filters by measurement, auto-calculates length roll factor, promotes base, and removes unit inline',
    (tester) async {
      List<UnitEntity> latestUnits = const [
        UnitEntity(
          name: 'متر',
          symbol: 'm',
          measurementId: 4,
          factor: 1.0,
          itemId: 1,
          isItemBaseUnit: true,
          sourceUnitId: 9,
        ),
      ];

      await tester.pumpWidget(
        buildHarness(
          initialUnits: latestUnits,
          onUnitsChanged: (u) => latestUnits = u,
        ),
      );
      await tester.pump();

      // Base unit is visible and measurement chips render
      expect(find.text('متر (m)'), findsOneWidget);
      expect(find.text('الطول'), findsWidgets);

      // Default selected available unit under Length is 'لفة 305 متر' with auto-factor 305
      final factorField = tester.widget<TextField>(find.byType(TextField));
      expect(factorField.controller?.text, '305');

      // Add 'لفة 305 متر' inline
      await tester.tap(find.text('إضافة وحدة'));
      await tester.pump();

      expect(latestUnits.length, 2);
      expect(latestUnits[1].name, 'لفة 305 متر');
      expect(latestUnits[1].factor, 305.0);
      expect(find.text('1 لفة 305 متر = 305 متر'), findsOneWidget);

      // Next available unit automatically becomes 'لفة 500 متر' with factor 500
      final nextFactorField = tester.widget<TextField>(find.byType(TextField));
      expect(nextFactorField.controller?.text, '500');

      // Promote 'لفة 305 متر' to base unit
      await tester.tap(find.byIcon(Icons.star_border).first);
      await tester.pump();

      expect(latestUnits[1].isItemBaseUnit, isTrue);
      expect(latestUnits[1].factor, 1.0);

      // Remove the now non-base 'متر' unit
      await tester.tap(find.byIcon(Icons.delete_outline).first);
      await tester.pump();

      expect(latestUnits.length, 1);
      expect(latestUnits.first.name, 'لفة 305 متر');
    },
  );

  testWidgets('rejects non-positive conversion factor without adding unit', (
    tester,
  ) async {
    var changedCalls = 0;
    const initialUnits = [
      UnitEntity(
        name: 'متر',
        symbol: 'm',
        measurementId: 4,
        factor: 1.0,
        itemId: 1,
        isItemBaseUnit: true,
        sourceUnitId: 9,
      ),
    ];

    await tester.pumpWidget(
      buildHarness(
        initialUnits: initialUnits,
        onUnitsChanged: (_) => changedCalls += 1,
      ),
    );
    await tester.pump();

    await tester.enterText(find.byType(TextField), '0');
    await tester.tap(find.text('إضافة وحدة'));
    await tester.pump();

    expect(changedCalls, 0);
    expect(find.text('يرجى إدخال رقم أكبر من الصفر'), findsOneWidget);
  });
}
