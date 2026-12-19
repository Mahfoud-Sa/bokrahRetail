import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/core/widgets/widgets.dart';
import 'package:bokrah_retailer/app/features/items/domain/entities/item_ai_suggestion.dart';
import 'package:bokrah_retailer/app/features/settings/data/datasources/settings_local_datasource.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/cubits/settings_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('AiSettingsDialog updates SettingsCubit and closes when saved', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'language_code': 'en'});
    final prefs = await SharedPreferences.getInstance();
    final settingsCubit = SettingsCubit(
      localDataSource: SettingsLocalDataSource(sharedPreferences: prefs),
    );
    addTearDown(settingsCubit.close);

    await tester.pumpWidget(
      BlocProvider<SettingsCubit>.value(
        value: settingsCubit,
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => AiSettingsDialog.show(context),
                child: const Text('Open AI Settings'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open AI Settings'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('ai_settings_dialog')), findsOneWidget);

    await tester.tap(find.text('OpenAI'));
    await tester.pump();

    await tester.enterText(
      find.byKey(const ValueKey('ai_settings_api_key_field')),
      'sk-test-12345',
    );
    await tester.enterText(
      find.byKey(const ValueKey('ai_settings_model_field')),
      'gpt-4.1-mini',
    );
    await tester.enterText(
      find.byKey(const ValueKey('ai_settings_base_url_field')),
      'https://custom.example.com/v1',
    );

    await tester.tap(find.byKey(const ValueKey('settings_save_ai_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('ai_settings_dialog')), findsNothing);
    expect(settingsCubit.state.aiProvider, ItemAiProvider.openai);
    expect(settingsCubit.state.aiApiKey, 'sk-test-12345');
    expect(settingsCubit.state.aiModel, 'gpt-4.1-mini');
    expect(settingsCubit.state.aiBaseUrl, 'https://custom.example.com/v1');
  });

  testWidgets(
    'AiSettingsDialog works without ancestor SettingsCubit or l10n delegates',
    (tester) async {
      SharedPreferences.setMockInitialValues({'language_code': 'ar'});

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => AiSettingsDialog.show(context),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('ai_settings_dialog')), findsOneWidget);
      expect(find.text('التعبئة الذكية بالذكاء الاصطناعي'), findsOneWidget);

      await tester.tap(find.text('إلغاء'));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('ai_settings_dialog')), findsNothing);
    },
  );

  testWidgets('AiSettingsSection renders standalone Card when not embedded', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'language_code': 'en'});
    final prefs = await SharedPreferences.getInstance();
    final settingsCubit = SettingsCubit(
      localDataSource: SettingsLocalDataSource(sharedPreferences: prefs),
    );
    addTearDown(settingsCubit.close);

    await tester.pumpWidget(
      BlocProvider<SettingsCubit>.value(
        value: settingsCubit,
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(
            body: SingleChildScrollView(child: AiSettingsSection()),
          ),
        ),
      ),
    );

    expect(find.byType(Card), findsOneWidget);
    expect(find.text('AI Item Auto-Fill'), findsOneWidget);
  });
}
