import 'package:bokrah_retailer/app/features/currencies/domain/entities/currency_entity.dart';

abstract class CurrencyRepository {
  Future<List<CurrencyEntity>> getAllCurrencies();
  Future<CurrencyEntity> saveCurrency(CurrencyEntity currency);
  Future<bool> updateCurrency(CurrencyEntity currency);
  Future<bool> deleteCurrency(String code);
  Future<List<CurrencyEntity>> setPrimaryCurrency(String code);
  Future<List<CurrencyEntity>> updateExchangeRate(
    String code,
    double rateToBase,
  );
  Future<List<CurrencyEntity>> resetToDefaults();
}
