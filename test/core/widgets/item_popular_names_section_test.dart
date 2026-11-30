import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/core/widgets/widgets.dart';

void main() {
  group('ItemPopularNamesSection', () {
    testWidgets(
      'adds multiple popular names, ignores duplicates, and removes one',
      (tester) async {
        List<String> current = [];

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('ar'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) {
                  return ItemPopularNamesSection(
                    popularNames: current,
                    onPopularNamesChanged: (updated) {
                      setState(() => current = updated);
                    },
                  );
                },
              ),
            ),
          ),
        );

        expect(find.text('لا توجد أسماء شعبية مضافة بعد'), findsOneWidget);

        await tester.enterText(find.byType(TextField), 'شاحن أصلي');
        await tester.tap(find.text('إضافة'));
        await tester.pump();

        await tester.enterText(find.byType(TextField), 'وصلة تايب سي');
        await tester.tap(find.text('إضافة'));
        await tester.pump();

        // Duplicate should be ignored
        await tester.enterText(find.byType(TextField), 'شاحن أصلي');
        await tester.tap(find.text('إضافة'));
        await tester.pump();

        expect(current, ['شاحن أصلي', 'وصلة تايب سي']);
        expect(find.text('شاحن أصلي'), findsOneWidget);
        expect(find.text('وصلة تايب سي'), findsOneWidget);

        await tester.tap(find.byIcon(Icons.close).first);
        await tester.pump();

        expect(current, ['وصلة تايب سي']);
      },
    );
  });
}
