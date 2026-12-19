import 'dart:convert';
import 'dart:typed_data';

import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/companies/presentation/bloc/companies_cubit.dart';
import 'package:bokrah_retailer/app/features/companies/presentation/bloc/companies_state.dart';
import 'package:bokrah_retailer/app/features/items/presentation/pages/add_item_page.dart';
import 'package:bokrah_retailer/app/features/settings/data/datasources/settings_local_datasource.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/cubits/settings_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeCompaniesCubit extends Cubit<CompaniesState>
    implements CompaniesCubit {
  _FakeCompaniesCubit() : super(const CompaniesState());

  @override
  Future<void> loadCompanyDirectory() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  testWidgets('AddItemPage uses compact navigation in a short window', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'language_code': 'en'});
    final prefs = await SharedPreferences.getInstance();
    final settingsCubit = SettingsCubit(
      localDataSource: SettingsLocalDataSource(sharedPreferences: prefs),
    );
    final companiesCubit = _FakeCompaniesCubit();
    addTearDown(() async {
      await settingsCubit.close();
      await companiesCubit.close();
    });

    tester.view.physicalSize = const Size(1200, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<SettingsCubit>.value(value: settingsCubit),
          BlocProvider<CompaniesCubit>.value(value: companiesCubit),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const AddItemPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final layoutError = tester.takeException();
    expect(
      find.byKey(const ValueKey('item_editor_section_dropdown')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('item_editor_section_navigation')),
      findsNothing,
    );
    expect(layoutError, isNull);
  });

  testWidgets('AddItemPage imports CSV file into form and supports Undo', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'language_code': 'en'});
    final prefs = await SharedPreferences.getInstance();
    final settingsCubit = SettingsCubit(
      localDataSource: SettingsLocalDataSource(sharedPreferences: prefs),
    );
    final companiesCubit = _FakeCompaniesCubit();
    addTearDown(() async {
      await settingsCubit.close();
      await companiesCubit.close();
    });

    const csvPayload =
        'Item Name,Subname,Brand,Manufacture Year,Base Unit\n'
        'Imported Router,AX3000,TP-Link,2025,Piece\n';

    tester.view.physicalSize = const Size(900, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<SettingsCubit>.value(value: settingsCubit),
          BlocProvider<CompaniesCubit>.value(value: companiesCubit),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: AddItemPage(
            importFilePicker: () async => (
              name: 'routers.csv',
              bytes: Uint8List.fromList(utf8.encode(csvPayload)),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      Directionality.of(
        tester.element(find.byKey(const ValueKey('item_import_bar'))),
      ),
      TextDirection.ltr,
    );
    expect(
      find.byKey(const ValueKey('item_editor_header_save')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('item_editor_footer_actions')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('item_editor_header_save_new')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('item_import_file_button')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('item_import_preview_dialog')),
      findsOneWidget,
    );
    expect(find.text('Imported Router'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey('item_import_fill_form_button')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Imported Router'), findsOneWidget);
    expect(find.text('AX3000'), findsOneWidget);
    expect(find.text('TP-Link'), findsOneWidget);
    expect(find.text('2025'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();

    expect(find.text('Imported Router'), findsNothing);
    expect(find.text('AX3000'), findsNothing);
  });
}
