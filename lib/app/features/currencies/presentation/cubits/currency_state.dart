import 'package:bokrah_retailer/app/features/currencies/domain/entities/currency_entity.dart';
import 'package:bokrah_retailer/app/features/currencies/domain/usecases/currency_converter.dart';
import 'package:equatable/equatable.dart';

class CurrencyState extends Equatable {
  final List<CurrencyEntity> currencies;
  final bool isLoading;
  final String? errorMessage;

  const CurrencyState({
    this.currencies = CurrencyEntity.defaultCurrencies,
    this.isLoading = false,
    this.errorMessage,
  });

  factory CurrencyState.initial() => const CurrencyState();

  /// The active primary (base) currency (defaults to Yemeni Riyal `YER`).
  CurrencyEntity get primaryCurrency =>
      CurrencyConverter.resolvePrimary(currencies);

  /// All currencies currently enabled for transactions.
  List<CurrencyEntity> get activeCurrencies {
    final active = currencies.where((c) => c.isActive).toList();
    return active.isNotEmpty ? active : [primaryCurrency];
  }

  CurrencyEntity? findByCode(String code) =>
      CurrencyConverter.findByCode(currencies, code);

  double convert({
    required double amount,
    required String fromCode,
    required String toCode,
    bool round = true,
  }) {
    return CurrencyConverter.convertByCode(
      amount: amount,
      fromCode: fromCode,
      toCode: toCode,
      currencies: currencies,
      round: round,
    );
  }

  String formatAmount(
    double amount, {
    String? currencyCode,
    bool isArabic = true,
  }) {
    final code = currencyCode ?? primaryCurrency.code;
    return CurrencyConverter.format(
      amount: amount,
      currencyCode: code,
      currencies: currencies,
      isArabic: isArabic,
    );
  }

  CurrencyState copyWith({
    List<CurrencyEntity>? currencies,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return CurrencyState(
      currencies: currencies ?? this.currencies,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [currencies, isLoading, errorMessage];
}
