import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/core/widgets/widgets.dart';
import 'package:bokrah_retailer/app/features/currencies/domain/entities/currency_entity.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'InvoiceStickyFooter displays totals, toggles tax, and triggers save callback',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final discountController = TextEditingController();
      addTearDown(discountController.dispose);

      var saved = false;
      bool? nextTaxState;

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: BkTheme.light(
            arabic: false,
          ).copyWith(splashFactory: InkRipple.splashFactory),
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: InvoiceStickyFooter(
                subtotal: 200.0,
                discount: 20.0,
                taxAmount: 27.0,
                total: 207.0,
                discountController: discountController,
                applyTax: true,
                taxRate: 15.0,
                currencyCode: 'YER',
                currencies: CurrencyEntity.defaultCurrencies,
                isSaving: false,
                canSave: true,
                saveLabel: 'Save Invoice',
                onApplyTaxChanged: (v) => nextTaxState = v,
                onDiscountChanged: () {},
                onSave: () => saved = true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('200.00 YER'), findsOneWidget);
      expect(find.text('-20.00 YER'), findsOneWidget);
      expect(find.text('207.00 YER'), findsOneWidget);
      expect(find.text('Ctrl+S'), findsOneWidget);

      await tester.tap(find.byType(FilterChip));
      await tester.pump();
      expect(nextTaxState, isFalse);

      await tester.tap(find.text('Save Invoice'));
      await tester.pump();
      expect(saved, isTrue);
    },
  );
}
