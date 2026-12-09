import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/currencies/data/datasources/currency_local_datasource.dart';
import 'package:bokrah_retailer/app/features/currencies/data/repositories/currency_repository_impl.dart';
import 'package:bokrah_retailer/app/features/currencies/domain/usecases/currency_usecases.dart';
import 'package:bokrah_retailer/app/features/currencies/presentation/cubits/currency_cubit.dart';
import 'package:bokrah_retailer/app/features/currencies/presentation/pages/currencies_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('renders Yemeni Riyal and Saudi Riyal currencies and converter', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final ds = CurrencyLocalDataSourceImpl(sharedPreferences: prefs);
    final repo = CurrencyRepositoryImpl(localDataSource: ds);
    final cubit = CurrencyCubit(
      getAllCurrenciesUseCase: GetAllCurrenciesUseCase(repo),
      saveCurrencyUseCase: SaveCurrencyUseCase(repo),
      updateCurrencyUseCase: UpdateCurrencyUseCase(repo),
      deleteCurrencyUseCase: DeleteCurrencyUseCase(repo),
      setPrimaryCurrencyUseCase: SetPrimaryCurrencyUseCase(repo),
      updateExchangeRateUseCase: UpdateExchangeRateUseCase(repo),
      resetCurrenciesUseCase: ResetCurrenciesUseCase(repo),
    );
    await cubit.loadCurrencies();
    addTearDown(cubit.close);

    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      BlocProvider<CurrencyCubit>.value(
        value: cubit,
        child: const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: CurrenciesPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Currencies'), findsWidgets);
    expect(find.text('Yemeni Riyal'), findsWidgets);
    expect(find.text('Saudi Riyal'), findsWidgets);
    expect(find.text('YER'), findsWidgets);
    expect(find.text('SAR'), findsWidgets);
    expect(find.text('Quick Currency Converter'), findsOneWidget);
  });
}
