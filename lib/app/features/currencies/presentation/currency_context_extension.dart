import 'package:bokrah_retailer/app/features/currencies/domain/entities/currency_entity.dart';
import 'package:bokrah_retailer/app/features/currencies/presentation/cubits/currency_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Convenience extension on [BuildContext] for reading active currency metadata
/// and formatting monetary values consistently across the application.
///
/// Falls back gracefully to [CurrencyEntity.yerDefault] when [CurrencyCubit] is
/// not present in the widget tree (for example, in isolated widget tests).
extension CurrencyContextX on BuildContext {
  /// Watches [CurrencyCubit] and returns the active primary currency.
  CurrencyEntity get primaryCurrency {
    try {
      return watch<CurrencyCubit>().state.primaryCurrency;
    } catch (_) {
      return CurrencyEntity.yerDefault;
    }
  }

  /// Reads [CurrencyCubit] without subscribing and returns the primary currency.
  CurrencyEntity readPrimaryCurrency() {
    try {
      return read<CurrencyCubit>().state.primaryCurrency;
    } catch (_) {
      return CurrencyEntity.yerDefault;
    }
  }

  /// Watches [CurrencyCubit] and returns all active currencies.
  List<CurrencyEntity> get activeCurrencies {
    try {
      return watch<CurrencyCubit>().state.activeCurrencies;
    } catch (_) {
      return CurrencyEntity.defaultCurrencies;
    }
  }

  /// Watches [CurrencyCubit] and returns the localized primary currency symbol
  /// (e.g. `ر.ي` / `YER` or `ر.س` / `SAR`).
  String get primaryCurrencySymbol {
    final isArabic = Localizations.localeOf(this).languageCode == 'ar';
    return primaryCurrency.localizedSymbol(isArabic);
  }

  /// Watches [CurrencyCubit] and returns the primary currency ISO code.
  String get primaryCurrencyCode => primaryCurrency.code;

  /// Formats [amount] using [currencyCode] (or the primary currency if omitted).
  String formatCurrency(double amount, {String? currencyCode}) {
    final isArabic = Localizations.localeOf(this).languageCode == 'ar';
    try {
      return watch<CurrencyCubit>().state.formatAmount(
        amount,
        currencyCode: currencyCode,
        isArabic: isArabic,
      );
    } catch (_) {
      final code = currencyCode ?? CurrencyEntity.defaultPrimaryCode;
      if (code.toUpperCase() == 'YER') {
        return CurrencyEntity.yerDefault.formatAmount(
          amount,
          isArabic: isArabic,
        );
      }
      if (code.toUpperCase() == 'SAR') {
        return CurrencyEntity.sarDefault.formatAmount(
          amount,
          isArabic: isArabic,
        );
      }
      return '${amount.toStringAsFixed(2)} $code';
    }
  }
}
