import 'package:bokrah_retailer/app/features/currencies/domain/entities/currency_entity.dart';
import 'package:bokrah_retailer/app/features/currencies/domain/usecases/currency_usecases.dart';
import 'package:bokrah_retailer/app/features/currencies/presentation/cubits/currency_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class CurrencyCubit extends Cubit<CurrencyState> {
  final GetAllCurrenciesUseCase getAllCurrenciesUseCase;
  final SaveCurrencyUseCase saveCurrencyUseCase;
  final UpdateCurrencyUseCase updateCurrencyUseCase;
  final DeleteCurrencyUseCase deleteCurrencyUseCase;
  final SetPrimaryCurrencyUseCase setPrimaryCurrencyUseCase;
  final UpdateExchangeRateUseCase updateExchangeRateUseCase;
  final ResetCurrenciesUseCase resetCurrenciesUseCase;

  CurrencyCubit({
    required this.getAllCurrenciesUseCase,
    required this.saveCurrencyUseCase,
    required this.updateCurrencyUseCase,
    required this.deleteCurrencyUseCase,
    required this.setPrimaryCurrencyUseCase,
    required this.updateExchangeRateUseCase,
    required this.resetCurrenciesUseCase,
  }) : super(CurrencyState.initial());

  Future<void> loadCurrencies() async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final currencies = await getAllCurrenciesUseCase();
      emit(state.copyWith(currencies: currencies, isLoading: false));
    } catch (e) {
      emit(state.copyWith(isLoading: false, errorMessage: e.toString()));
    }
  }

  Future<bool> setPrimaryCurrency(String code) async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final updated = await setPrimaryCurrencyUseCase(code);
      emit(state.copyWith(currencies: updated, isLoading: false));
      return true;
    } catch (e) {
      emit(state.copyWith(isLoading: false, errorMessage: e.toString()));
      return false;
    }
  }

  Future<bool> updateExchangeRate(String code, double rateToBase) async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final updated = await updateExchangeRateUseCase(code, rateToBase);
      emit(state.copyWith(currencies: updated, isLoading: false));
      return true;
    } catch (e) {
      emit(state.copyWith(isLoading: false, errorMessage: e.toString()));
      return false;
    }
  }

  Future<bool> addCurrency(CurrencyEntity currency) async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      await saveCurrencyUseCase(currency);
      final updated = await getAllCurrenciesUseCase();
      emit(state.copyWith(currencies: updated, isLoading: false));
      return true;
    } catch (e) {
      emit(state.copyWith(isLoading: false, errorMessage: e.toString()));
      return false;
    }
  }

  Future<bool> updateCurrency(CurrencyEntity currency) async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      await updateCurrencyUseCase(currency);
      final updated = await getAllCurrenciesUseCase();
      emit(state.copyWith(currencies: updated, isLoading: false));
      return true;
    } catch (e) {
      emit(state.copyWith(isLoading: false, errorMessage: e.toString()));
      return false;
    }
  }

  Future<bool> toggleCurrencyActive(String code) async {
    final target = state.findByCode(code);
    if (target == null || target.isPrimary) return false;
    return updateCurrency(target.copyWith(isActive: !target.isActive));
  }

  Future<bool> deleteCurrency(String code) async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final deleted = await deleteCurrencyUseCase(code);
      final updated = await getAllCurrenciesUseCase();
      emit(state.copyWith(currencies: updated, isLoading: false));
      return deleted;
    } catch (e) {
      emit(state.copyWith(isLoading: false, errorMessage: e.toString()));
      return false;
    }
  }

  Future<void> resetToDefaults() async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final defaults = await resetCurrenciesUseCase();
      emit(state.copyWith(currencies: defaults, isLoading: false));
    } catch (e) {
      emit(state.copyWith(isLoading: false, errorMessage: e.toString()));
    }
  }
}
