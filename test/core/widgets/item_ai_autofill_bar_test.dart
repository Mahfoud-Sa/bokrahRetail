import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/core/widgets/widgets.dart';
import 'package:bokrah_retailer/app/features/settings/data/datasources/settings_local_datasource.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/cubits/settings_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'ItemAiAutofillBar displays live provider label and opens AI settings dialog',
    (tester) async {
      SharedPreferences.setMockInitialValues({'language_code': 'en'});
      final prefs = await SharedPreferences.getInstance();
      final settingsCubit = SettingsCubit(
        localDataSource: SettingsLocalDataSource(sharedPreferences: prefs),
      );
      addTearDown(settingsCubit.close);

      var autoFillCalled = false;

      await tester.pumpWidget(
        BlocProvider<SettingsCubit>.value(
          value: settingsCubit,
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: ItemAiAutofillBar(
                isLoading: false,
                onAutoFill: () => autoFillCalled = true,
              ),
            ),
          ),
        ),
      );

      expect(find.text('AI Auto-Fill'), findsOneWidget);
      expect(find.text('AI Settings (Smart Offline)'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey('add_item_ai_autofill_button')),
      );
      expect(autoFillCalled, isTrue);

      await tester.tap(
        find.byKey(const ValueKey('add_item_ai_settings_button')),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('ai_settings_dialog')), findsOneWidget);

      await tester.tap(find.text('Gemini'));
      await tester.pump();
      await tester.enterText(
        find.byKey(const ValueKey('ai_settings_api_key_field')),
        'gm-test-key',
      );
      await tester.tap(find.byKey(const ValueKey('settings_save_ai_button')));
      await tester.pumpAndSettle();

      expect(find.text('AI Settings (Gemini)'), findsOneWidget);
    },
  );

  testWidgets('ItemAiAutofillBar disables auto-fill button while loading', (
    tester,
  ) async {
    var autoFillCalls = 0;

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: ItemAiAutofillBar(
            isLoading: true,
            onAutoFill: () => autoFillCalls++,
          ),
        ),
      ),
    );

    expect(find.text('Analyzing...'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('add_item_ai_autofill_button')));
    expect(autoFillCalls, 0);
  });
}
