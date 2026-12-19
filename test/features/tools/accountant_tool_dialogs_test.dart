import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/settings/data/datasources/settings_local_datasource.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/cubits/settings_cubit.dart';
import 'package:bokrah_retailer/app/features/tools/tools.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<SettingsCubit> _createSettingsCubit({String languageCode = 'en'}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final ds = SettingsLocalDataSource(sharedPreferences: prefs);
  await ds.cacheLanguageCode(languageCode);
  return SettingsCubit(localDataSource: ds);
}

Widget _wrapDialogHost({
  required SettingsCubit settingsCubit,
  required AccountantToolType tool,
  required bool isArabic,
}) {
  return BlocProvider<SettingsCubit>.value(
    value: settingsCubit,
    child: MaterialApp(
      locale: Locale(isArabic ? 'ar' : 'en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: BkTheme.light(arabic: isArabic),
      home: Directionality(
        textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                key: const ValueKey('open_tool_btn'),
                onPressed: () => showAccountantToolDialog(context, tool),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('opens VAT calculator modal and updates totals on input', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final settingsCubit = await _createSettingsCubit(languageCode: 'en');
    addTearDown(settingsCubit.close);

    await tester.pumpWidget(
      _wrapDialogHost(
        settingsCubit: settingsCubit,
        tool: AccountantToolType.vatCalculator,
        isArabic: false,
      ),
    );
    await tester.tap(find.byKey(const ValueKey('open_tool_btn')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('tool_dialog_vat')), findsOneWidget);
    expect(find.text('1150.00'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('vat_amount_field')),
      '200',
    );
    await tester.pump();
    expect(find.text('230.00'), findsOneWidget);
  });

  testWidgets(
    'opens all accountant tool dialogs in Arabic RTL without errors',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final settingsCubit = await _createSettingsCubit(languageCode: 'ar');
      addTearDown(settingsCubit.close);

      final expectedKeys = <AccountantToolType, ValueKey<String>>{
        AccountantToolType.vatCalculator: const ValueKey('tool_dialog_vat'),
        AccountantToolType.profitMargin: const ValueKey(
          'tool_dialog_profit_margin',
        ),
        AccountantToolType.discountCalculator: const ValueKey(
          'tool_dialog_discount',
        ),
        AccountantToolType.cashDrawerCounter: const ValueKey(
          'tool_dialog_cash_drawer',
        ),
        AccountantToolType.currencyConverter: const ValueKey(
          'tool_dialog_currency_converter',
        ),
        AccountantToolType.tapeCalculator: const ValueKey(
          'tool_dialog_tape_calculator',
        ),
        AccountantToolType.depreciationBreakEven: const ValueKey(
          'tool_dialog_depreciation_breakeven',
        ),
        AccountantToolType.calendar: const ValueKey('tool_dialog_calendar'),
      };

      for (final entry in expectedKeys.entries) {
        await tester.pumpWidget(
          _wrapDialogHost(
            settingsCubit: settingsCubit,
            tool: entry.key,
            isArabic: true,
          ),
        );
        await tester.tap(find.byKey(const ValueKey('open_tool_btn')));
        await tester.pumpAndSettle();

        expect(find.byKey(entry.value), findsOneWidget);

        if (entry.key == AccountantToolType.calendar) {
          await tester.tap(find.byKey(const ValueKey('calendar_close_button')));
        } else {
          await tester.tap(find.text('إغلاق'));
        }
        await tester.pumpAndSettle();
        expect(find.byKey(entry.value), findsNothing);
      }
    },
  );

  testWidgets('calendar tool saves a note for the selected date', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});
    final settingsCubit = await _createSettingsCubit(languageCode: 'en');
    addTearDown(settingsCubit.close);

    await tester.pumpWidget(
      _wrapDialogHost(
        settingsCubit: settingsCubit,
        tool: AccountantToolType.calendar,
        isArabic: false,
      ),
    );
    await tester.tap(find.byKey(const ValueKey('open_tool_btn')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('calendar_note_field')),
      'Call the supplier',
    );
    await tester.tap(find.text('Add note'));
    await tester.pumpAndSettle();

    expect(find.text('Call the supplier'), findsOneWidget);
    final preferences = await SharedPreferences.getInstance();
    expect(
      preferences.getString('home_calendar_notes_v1'),
      contains('Call the supplier'),
    );
  });
}
