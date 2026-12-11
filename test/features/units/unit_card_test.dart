import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/units/domain/entities/unit_entity.dart';
import 'package:bokrah_retailer/app/features/units/presentation/widgets/unit_card.dart';

void main() {
  testWidgets(
    'UnitCard renders unit details, symbol, measurement and invokes callbacks',
    (tester) async {
      var editTapped = false;
      var deleteTapped = false;

      const unit = UnitEntity(
        id: 1,
        name: 'Kilogram',
        symbol: 'kg',
        measurementId: 2,
        factor: 1000.0,
        itemId: 0,
        barcodes: ['12345'],
      );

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
            body: UnitCard(
              unit: unit,
              measurementName: 'Weight',
              baseUnitLabel: 'g',
              onEdit: () => editTapped = true,
              onDelete: () => deleteTapped = true,
            ),
          ),
        ),
      );

      expect(find.text('Kilogram'), findsOneWidget);
      expect(find.text('kg'), findsWidgets);
      expect(find.text('Weight'), findsOneWidget);
      expect(find.text('1 kg = 1000 g'), findsOneWidget);
      expect(find.text('1 barcodes'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.tap(find.byIcon(Icons.delete_outline));

      expect(editTapped, isTrue);
      expect(deleteTapped, isTrue);
    },
  );

  testWidgets('UnitCard displays base unit badge for factor 1.0', (
    tester,
  ) async {
    const unit = UnitEntity(id: 1, name: 'Piece', factor: 1.0, itemId: 0);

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
          body: UnitCard(unit: unit, onEdit: () {}, onDelete: () {}),
        ),
      ),
    );

    expect(find.text('Piece'), findsOneWidget);
    expect(find.text('Base Unit'), findsOneWidget);
    expect(find.text('Factor: 1.0'), findsOneWidget);
  });
}
