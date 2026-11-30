import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/core/widgets/widgets.dart';

void main() {
  group('ItemColorsSection', () {
    testWidgets(
      'selects multiple presets, adds custom color, and removes one',
      (tester) async {
        List<String> current = [];

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('ar'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SingleChildScrollView(
                child: StatefulBuilder(
                  builder: (context, setState) {
                    return ItemColorsSection(
                      colors: current,
                      onColorsChanged: (updated) {
                        setState(() => current = updated);
                      },
                    );
                  },
                ),
              ),
            ),
          ),
        );

        expect(find.text('لا توجد ألوان مضافة بعد'), findsOneWidget);

        // Select two preset colors
        await tester.tap(find.widgetWithText(FilterChip, 'أسود'));
        await tester.pump();
        await tester.tap(find.widgetWithText(FilterChip, 'أزرق'));
        await tester.pump();

        expect(current, ['أسود', 'أزرق']);

        // Add a custom color
        await tester.enterText(find.byType(TextField), 'تيتانيوم طبيعي');
        await tester.tap(find.text('إضافة'));
        await tester.pump();

        expect(current, ['أسود', 'أزرق', 'تيتانيوم طبيعي']);

        // Duplicate custom color should not be added again
        await tester.enterText(find.byType(TextField), 'تيتانيوم طبيعي');
        await tester.tap(find.text('إضافة'));
        await tester.pump();

        expect(current, ['أسود', 'أزرق', 'تيتانيوم طبيعي']);

        // Remove first selected color via chip close button
        await tester.tap(find.byIcon(Icons.close).first);
        await tester.pump();

        expect(current, ['أزرق', 'تيتانيوم طبيعي']);
      },
    );

    test('resolveItemColorSwatch maps AR, EN, hex, and unknown names', () {
      expect(resolveItemColorSwatch('أسود'), const Color(0xFF1F2937));
      expect(resolveItemColorSwatch('Blue'), const Color(0xFF2563EB));
      expect(resolveItemColorSwatch('#FF5500'), const Color(0xFFFF5500));
      expect(resolveItemColorSwatch('تيتانيوم طبيعي'), isNull);
    });
  });
}
