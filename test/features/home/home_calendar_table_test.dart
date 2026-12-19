import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/home/widgets/home_calendar_table.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

void main() {
  testWidgets('renders the calendar as a navigable seven-column table', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: HomeCalendarTable()),
      ),
    );

    expect(find.text('Calendar'), findsOneWidget);
    expect(find.byType(Table), findsOneWidget);
    expect(tester.widget<Table>(find.byType(Table)).children, hasLength(7));
    expect(
      find.text(DateFormat.yMMMM('en').format(DateTime.now())),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Next month'));
    await tester.pumpAndSettle();
    final nextMonth = DateTime(DateTime.now().year, DateTime.now().month + 1);
    expect(find.text(DateFormat.yMMMM('en').format(nextMonth)), findsOneWidget);

    await tester.tap(find.byTooltip('Previous month'));
    await tester.pumpAndSettle();
    expect(
      find.text(DateFormat.yMMMM('en').format(DateTime.now())),
      findsOneWidget,
    );
  });

  testWidgets('renders the calendar table in Arabic RTL', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: HomeCalendarTable()),
      ),
    );

    expect(find.text('التقويم'), findsOneWidget);
    expect(find.byType(Table), findsOneWidget);
    expect(tester.widget<Table>(find.byType(Table)).children, hasLength(7));
    expect(tester.takeException(), isNull);
  });
}
