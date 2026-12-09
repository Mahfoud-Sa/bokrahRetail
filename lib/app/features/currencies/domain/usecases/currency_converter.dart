import 'dart:math' as math;

import 'package:bokrah_retailer/app/features/currencies/domain/entities/currency_entity.dart';

/// Pure domain calculator for currency conversion, exchange-rate rebasing,
/// and amount formatting across active store currencies.
class CurrencyConverter {
  const CurrencyConverter._();

  /// Converts [amount] from [from] currency to [to] currency using their
  /// respective [CurrencyEntity.exchangeRateToBase] values.
  static double convert({
    required double amount,
    required CurrencyEntity from,
    required CurrencyEntity to,
    bool round = true,
  }) {
    if (from.code.toUpperCase() == to.code.toUpperCase()) {
      return round ? roundToDecimals(amount, to.decimalDigits) : amount;
    }
    if (from.exchangeRateToBase <= 0 || to.exchangeRateToBase <= 0) {
      return round ? roundToDecimals(amount, to.decimalDigits) : amount;
    }
    final inBase = amount * from.exchangeRateToBase;
    final converted = inBase / to.exchangeRateToBase;
    return round ? roundToDecimals(converted, to.decimalDigits) : converted;
  }

  /// Returns how many units of [to] equal `1` unit of [from].
  static double rateBetween({
    required CurrencyEntity from,
    required CurrencyEntity to,
  }) {
    if (from.code.toUpperCase() == to.code.toUpperCase()) return 1.0;
    if (from.exchangeRateToBase <= 0 || to.exchangeRateToBase <= 0) return 1.0;
    return from.exchangeRateToBase / to.exchangeRateToBase;
  }

  /// Converts [amount] using currency codes resolved against [currencies].
  ///
  /// If either code is not found, returns [amount] unchanged.
  static double convertByCode({
    required double amount,
    required String fromCode,
    required String toCode,
    required List<CurrencyEntity> currencies,
    bool round = true,
  }) {
    final from = findByCode(currencies, fromCode);
    final to = findByCode(currencies, toCode);
    if (from == null || to == null) return amount;
    return convert(amount: amount, from: from, to: to, round: round);
  }

  /// Rebases all [currencies] so that [newPrimaryCode] becomes the primary
  /// currency with `exchangeRateToBase == 1.0`, preserving pairwise ratios.
  static List<CurrencyEntity> rebaseToPrimary({
    required List<CurrencyEntity> currencies,
    required String newPrimaryCode,
  }) {
    final normalizedCode = newPrimaryCode.trim().toUpperCase();
    final target = findByCode(currencies, normalizedCode);
    if (target == null) return currencies;

    final divisor = target.exchangeRateToBase > 0
        ? target.exchangeRateToBase
        : 1.0;

    return currencies.map((currency) {
      final isNewPrimary = currency.code.toUpperCase() == normalizedCode;
      if (isNewPrimary) {
        return currency.copyWith(
          isPrimary: true,
          isActive: true,
          exchangeRateToBase: 1.0,
        );
      }
      final rebasedRate = currency.exchangeRateToBase / divisor;
      return currency.copyWith(
        isPrimary: false,
        exchangeRateToBase: _roundRate(rebasedRate),
      );
    }).toList();
  }

  /// Looks up a currency by ISO [code] (case-insensitive).
  static CurrencyEntity? findByCode(
    List<CurrencyEntity> currencies,
    String code,
  ) {
    final normalized = code.trim().toUpperCase();
    for (final currency in currencies) {
      if (currency.code.toUpperCase() == normalized) {
        return currency;
      }
    }
    return null;
  }

  /// Resolves the primary currency from [currencies], defaulting to YER.
  static CurrencyEntity resolvePrimary(List<CurrencyEntity> currencies) {
    for (final currency in currencies) {
      if (currency.isPrimary) return currency;
    }
    if (currencies.isNotEmpty) return currencies.first;
    return CurrencyEntity.yerDefault;
  }

  /// Formats [amount] with the localized symbol of [currencyCode] (or fallback
  /// to the code itself if not registered).
  static String format({
    required double amount,
    required String currencyCode,
    required List<CurrencyEntity> currencies,
    bool isArabic = true,
  }) {
    final currency = findByCode(currencies, currencyCode);
    if (currency != null) {
      return currency.formatAmount(amount, isArabic: isArabic);
    }
    return '${amount.toStringAsFixed(2)} $currencyCode';
  }

  /// Rounds [value] to [decimalDigits] places.
  static double roundToDecimals(double value, int decimalDigits) {
    final factor = math.pow(10, decimalDigits).toDouble();
    return (value * factor).roundToDouble() / factor;
  }

  static double _roundRate(double rate) {
    // Keep 6 decimal digits of precision for inverse rates (e.g. 1 / 140).
    return (rate * 1000000).roundToDouble() / 1000000;
  }
}
