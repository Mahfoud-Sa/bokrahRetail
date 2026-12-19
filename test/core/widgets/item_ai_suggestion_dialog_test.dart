import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/core/widgets/widgets.dart';
import 'package:bokrah_retailer/app/features/items/domain/entities/item_ai_suggestion.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'pre-selects only empty fields and returns selected fields on apply',
    (tester) async {
      Set<ItemAiField>? appliedFields;

      const suggestion = ItemAiSuggestion(
        subname: 'CAT6 305m',
        brand: 'Alfanar',
        baseUnitName: 'Meter',
        extraUnits: [SuggestedUnit(name: 'Roll', quantityInParent: 305)],
        shortDescription: 'Network cable sold per meter.',
        source: ItemAiSuggestionSource.localFallback,
      );

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  appliedFields = await ItemAiSuggestionDialog.show(
                    context,
                    suggestion: suggestion,
                    emptyFields: const {
                      ItemAiField.units,
                      ItemAiField.shortDescription,
                    },
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('AI Auto-Fill Suggestions'), findsOneWidget);
      expect(find.text('Smart Offline Engine'), findsOneWidget);
      expect(find.text('Already filled — check to replace'), findsNWidgets(2));

      await tester.tap(find.byKey(const ValueKey('ai_autofill_apply_button')));
      await tester.pumpAndSettle();

      expect(
        appliedFields,
        equals({ItemAiField.units, ItemAiField.shortDescription}),
      );
    },
  );

  testWidgets(
    'invokes onConfigureAi and closes suggestion dialog when tapped',
    (tester) async {
      var configured = false;

      const suggestion = ItemAiSuggestion(
        subname: 'CAT6',
        baseUnitName: 'Meter',
        source: ItemAiSuggestionSource.localFallback,
      );

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  ItemAiSuggestionDialog.show(
                    context,
                    suggestion: suggestion,
                    emptyFields: const {ItemAiField.subname},
                    onConfigureAi: () => configured = true,
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey('ai_suggestion_configure_button')),
      );
      await tester.pumpAndSettle();

      expect(configured, isTrue);
      expect(find.text('AI Auto-Fill Suggestions'), findsNothing);
    },
  );
}
