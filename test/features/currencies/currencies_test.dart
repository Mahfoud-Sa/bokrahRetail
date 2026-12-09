import 'package:bokrah_retailer/app/features/currencies/data/datasources/currency_local_datasource.dart';
import 'package:bokrah_retailer/app/features/currencies/data/repositories/currency_repository_impl.dart';
import 'package:bokrah_retailer/app/features/currencies/domain/entities/currency_entity.dart';
import 'package:bokrah_retailer/app/features/currencies/domain/usecases/currency_converter.dart';
import 'package:bokrah_retailer/app/features/currencies/domain/usecases/currency_usecases.dart';
import 'package:bokrah_retailer/app/features/currencies/presentation/cubits/currency_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('CurrencyConverter', () {
    test('converts between SAR and YER with YER as primary base', () {
      const yer = CurrencyEntity.yerDefault; // rate = 1.0
      final sar = CurrencyEntity.sarDefault.copyWith(exchangeRateToBase: 530.0);

      final sarToYer = CurrencyConverter.convert(
        amount: 100,
        from: sar,
        to: yer,
      );
      expect(sarToYer, 53000.0);

      final yerToSar = CurrencyConverter.convert(
        amount: 53000,
        from: yer,
        to: sar,
      );
      expect(yerToSar, 100.0);
    });

    test('preserves conversion ratios after rebasing primary from YER to SAR', () {
      final initial = [
        CurrencyEntity.yerDefault,
        CurrencyEntity.sarDefault.copyWith(exchangeRateToBase: 500.0),
      ];

      final rebased = CurrencyConverter.rebaseToPrimary(
        currencies: initial,
        newPrimaryCode: 'SAR',
      );

      final primary = CurrencyConverter.resolvePrimary(rebased);
      expect(primary.code, 'SAR');
      expect(primary.exchangeRateToBase, 1.0);

      final converted = CurrencyConverter.convertByCode(
        amount: 20,
        fromCode: 'SAR',
        toCode: 'YER',
        currencies: rebased,
      );
      expect(converted, 10000.0);

      final backToSar = CurrencyConverter.convertByCode(
        amount: 10000,
        fromCode: 'YER',
        toCode: 'SAR',
        currencies: rebased,
      );
      expect(backToSar, 20.0);
    });

    test('formats amounts using Arabic or English symbols', () {
      const currencies = CurrencyEntity.defaultCurrencies;

      expect(
        CurrencyConverter.format(
          amount: 1500,
          currencyCode: 'YER',
          currencies: currencies,
          isArabic: true,
        ),
        '1500.00 ر.ي',
      );
      expect(
        CurrencyConverter.format(
          amount: 25.5,
          currencyCode: 'SAR',
          currencies: currencies,
          isArabic: false,
        ),
        '25.50 SAR',
      );
    });
  });

  group('CurrencyLocalDataSourceImpl & CurrencyCubit', () {
    late CurrencyCubit cubit;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final ds = CurrencyLocalDataSourceImpl(sharedPreferences: prefs);
      final repo = CurrencyRepositoryImpl(localDataSource: ds);
      cubit = CurrencyCubit(
        getAllCurrenciesUseCase: GetAllCurrenciesUseCase(repo),
        saveCurrencyUseCase: SaveCurrencyUseCase(repo),
        updateCurrencyUseCase: UpdateCurrencyUseCase(repo),
        deleteCurrencyUseCase: DeleteCurrencyUseCase(repo),
        setPrimaryCurrencyUseCase: SetPrimaryCurrencyUseCase(repo),
        updateExchangeRateUseCase: UpdateExchangeRateUseCase(repo),
        resetCurrenciesUseCase: ResetCurrenciesUseCase(repo),
      );
    });

    tearDown(() async {
      await cubit.close();
    });

    test('seeds YER as primary and SAR as secondary on first load', () async {
      await cubit.loadCurrencies();

      expect(cubit.state.currencies.length, 2);
      expect(cubit.state.primaryCurrency.code, 'YER');
      expect(cubit.state.findByCode('SAR')?.isActive, isTrue);
      expect(cubit.state.findByCode('SAR')?.isSystemDefault, isTrue);
    });

    test('updates SAR exchange rate and switches primary to SAR', () async {
      await cubit.loadCurrencies();

      final rateUpdated = await cubit.updateExchangeRate('SAR', 520.0);
      expect(rateUpdated, isTrue);
      expect(cubit.state.findByCode('SAR')?.exchangeRateToBase, 520.0);

      final switched = await cubit.setPrimaryCurrency('SAR');
      expect(switched, isTrue);
      expect(cubit.state.primaryCurrency.code, 'SAR');
      expect(
        cubit.state.convert(amount: 10, fromCode: 'SAR', toCode: 'YER'),
        closeTo(5200.0, 0.5),
      );
    });

    test('protects main currencies (YER, SAR) from deletion while allowing custom currencies', () async {
      await cubit.loadCurrencies();

      expect(await cubit.deleteCurrency('YER'), isFalse);
      expect(await cubit.deleteCurrency('SAR'), isFalse);

      final added = await cubit.addCurrency(
        const CurrencyEntity(
          code: 'USD',
          nameAr: 'دولار أمريكي',
          nameEn: 'US Dollar',
          symbolAr: r'$',
          symbolEn: 'USD',
          exchangeRateToBase: 530.0,
        ),
      );
      expect(added, isTrue);
      expect(cubit.state.findByCode('USD'), isNotNull);

      expect(await cubit.deleteCurrency('USD'), isTrue);
      expect(cubit.state.findByCode('USD'), isNull);
    });
  });
}
