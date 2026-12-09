import 'package:bokrah_retailer/app/features/currencies/domain/entities/currency_entity.dart';
import 'package:bokrah_retailer/app/features/currencies/domain/repositories/currency_repository.dart';

class GetAllCurrenciesUseCase {
  final CurrencyRepository repository;
  const GetAllCurrenciesUseCase(this.repository);

  Future<List<CurrencyEntity>> call() => repository.getAllCurrencies();
}

class SaveCurrencyUseCase {
  final CurrencyRepository repository;
  const SaveCurrencyUseCase(this.repository);

  Future<CurrencyEntity> call(CurrencyEntity currency) =>
      repository.saveCurrency(currency);
}

class UpdateCurrencyUseCase {
  final CurrencyRepository repository;
  const UpdateCurrencyUseCase(this.repository);

  Future<bool> call(CurrencyEntity currency) =>
      repository.updateCurrency(currency);
}

class DeleteCurrencyUseCase {
  final CurrencyRepository repository;
  const DeleteCurrencyUseCase(this.repository);

  Future<bool> call(String code) => repository.deleteCurrency(code);
}

class SetPrimaryCurrencyUseCase {
  final CurrencyRepository repository;
  const SetPrimaryCurrencyUseCase(this.repository);

  Future<List<CurrencyEntity>> call(String code) =>
      repository.setPrimaryCurrency(code);
}

class UpdateExchangeRateUseCase {
  final CurrencyRepository repository;
  const UpdateExchangeRateUseCase(this.repository);

  Future<List<CurrencyEntity>> call(String code, double rateToBase) =>
      repository.updateExchangeRate(code, rateToBase);
}

class ResetCurrenciesUseCase {
  final CurrencyRepository repository;
  const ResetCurrenciesUseCase(this.repository);

  Future<List<CurrencyEntity>> call() => repository.resetToDefaults();
}
