import 'package:bokrah_retailer/app/features/currencies/data/datasources/currency_local_datasource.dart';
import 'package:bokrah_retailer/app/features/currencies/data/models/currency_model.dart';
import 'package:bokrah_retailer/app/features/currencies/domain/entities/currency_entity.dart';
import 'package:bokrah_retailer/app/features/currencies/domain/repositories/currency_repository.dart';

class CurrencyRepositoryImpl implements CurrencyRepository {
  final CurrencyLocalDataSource localDataSource;

  const CurrencyRepositoryImpl({required this.localDataSource});

  @override
  Future<List<CurrencyEntity>> getAllCurrencies() {
    return localDataSource.getAllCurrencies();
  }

  @override
  Future<CurrencyEntity> saveCurrency(CurrencyEntity currency) {
    return localDataSource.saveCurrency(CurrencyModel.fromEntity(currency));
  }

  @override
  Future<bool> updateCurrency(CurrencyEntity currency) {
    return localDataSource.updateCurrency(CurrencyModel.fromEntity(currency));
  }

  @override
  Future<bool> deleteCurrency(String code) {
    return localDataSource.deleteCurrency(code);
  }

  @override
  Future<List<CurrencyEntity>> setPrimaryCurrency(String code) {
    return localDataSource.setPrimaryCurrency(code);
  }

  @override
  Future<List<CurrencyEntity>> updateExchangeRate(
    String code,
    double rateToBase,
  ) {
    return localDataSource.updateExchangeRate(code, rateToBase);
  }

  @override
  Future<List<CurrencyEntity>> resetToDefaults() {
    return localDataSource.resetToDefaults();
  }
}
