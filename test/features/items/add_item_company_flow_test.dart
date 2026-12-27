import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/companies/domain/entities/company_entity.dart';
import 'package:bokrah_retailer/app/features/companies/presentation/bloc/companies_cubit.dart';
import 'package:bokrah_retailer/app/features/companies/presentation/bloc/companies_state.dart';
import 'package:bokrah_retailer/app/features/items/presentation/pages/add_item_page.dart';
import 'package:bokrah_retailer/app/features/settings/data/datasources/settings_local_datasource.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/cubits/settings_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeCompaniesCubit extends Cubit<CompaniesState>
    implements CompaniesCubit {
  _FakeCompaniesCubit() : super(const CompaniesState());

  int loadCount = 0;

  @override
  Future<void> loadCompanyDirectory() async {
    loadCount++;
    if (loadCount >= 2) {
      emit(
        state.copyWith(
          companies: [
            CompanyEntity(
              id: 99,
              arabicName: 'شركة جديدة',
              englishName: 'New Co',
            ),
          ],
        ),
      );
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  testWidgets(
    'AddItemPage selects a company created from the company selector',
    (tester) async {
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

      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(path: '/', builder: (context, state) => const AddItemPage()),
          GoRoute(
            path: '/add-company',
            builder: (context, state) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => context.pop(true),
                  child: const Text('finish-add-company'),
                ),
              ),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);

      tester.view.physicalSize = const Size(1200, 4000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<SettingsCubit>.value(value: settingsCubit),
            BlocProvider<CompaniesCubit>.value(value: companiesCubit),
          ],
          child: MaterialApp.router(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final addCompanyButton = find.text('إضافة شركة');
      await tester.ensureVisible(addCompanyButton);
      await tester.tap(addCompanyButton);
      await tester.pumpAndSettle();

      await tester.tap(find.text('finish-add-company'));
      await tester.pumpAndSettle();

      expect(companiesCubit.loadCount, 2);
      expect(find.text('New Co'), findsOneWidget);
    },
  );
}
