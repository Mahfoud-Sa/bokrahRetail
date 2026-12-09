import 'dart:convert';

import 'package:bokrah_retailer/app/features/currencies/data/models/currency_model.dart';
import 'package:bokrah_retailer/app/features/currencies/domain/entities/currency_entity.dart';
import 'package:bokrah_retailer/app/features/currencies/domain/usecases/currency_converter.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract class CurrencyLocalDataSource {
  Future<List<CurrencyModel>> getAllCurrencies();
  Future<CurrencyModel> saveCurrency(CurrencyModel currency);
  Future<bool> updateCurrency(CurrencyModel currency);
  Future<bool> deleteCurrency(String code);
  Future<List<CurrencyModel>> setPrimaryCurrency(String code);
  Future<List<CurrencyModel>> updateExchangeRate(
    String code,
    double rateToBase,
  );
  Future<List<CurrencyModel>> resetToDefaults();
}

class CurrencyLocalDataSourceImpl implements CurrencyLocalDataSource {
  static const String _currenciesKey = 'currencies_list';
  final SharedPreferences? _prefs;

  CurrencyLocalDataSourceImpl({SharedPreferences? sharedPreferences})
      : _prefs = sharedPreferences;

  Future<SharedPreferences> get _instance async =>
      _prefs ?? await SharedPreferences.getInstance();

  Future<void> _persist(List<CurrencyModel> currencies) async {
    final prefs = await _instance;
    final encoded = currencies.map((c) => json.encode(c.toMap())).toList();
    await prefs.setStringList(_currenciesKey, encoded);
  }

  List<CurrencyModel> _defaultModels() {
    return CurrencyEntity.defaultCurrencies
        .map(CurrencyModel.fromEntity)
        .toList();
  }

  @override
  Future<List<CurrencyModel>> getAllCurrencies() async {
    final prefs = await _instance;
    final rawList = prefs.getStringList(_currenciesKey);
    if (rawList == null || rawList.isEmpty) {
      final defaults = _defaultModels();
      await _persist(defaults);
      return defaults;
    }

    final parsed = <CurrencyModel>[];
    for (final raw in rawList) {
      try {
        final map = json.decode(raw) as Map<String, dynamic>;
        final model = CurrencyModel.fromMap(map);
        if (model.code.isNotEmpty) {
          parsed.add(model);
        }
      } catch (_) {
        // Skip malformed legacy entries.
      }
    }

    if (parsed.isEmpty) {
      final defaults = _defaultModels();
      await _persist(defaults);
      return defaults;
    }

    // Ensure the two main currencies (YER and SAR) are always present.
    var mutated = false;
    for (final def in CurrencyEntity.defaultCurrencies) {
      final exists = parsed.any(
        (c) => c.code.toUpperCase() == def.code.toUpperCase(),
      );
      if (!exists) {
        parsed.add(
          CurrencyModel.fromEntity(
            def.copyWith(isPrimary: false),
          ),
        );
        mutated = true;
      }
    }

    // Ensure exactly one primary currency exists.
    if (!parsed.any((c) => c.isPrimary)) {
      final yerIndex = parsed.indexWhere((c) => c.code == 'YER');
      final idx = yerIndex >= 0 ? yerIndex : 0;
      parsed[idx] = CurrencyModel.fromEntity(
        parsed[idx].copyWith(
          isPrimary: true,
          isActive: true,
          exchangeRateToBase: 1.0,
        ),
      );
      mutated = true;
    }

    if (mutated) {
      await _persist(parsed);
    }

    return parsed;
  }

  @override
  Future<CurrencyModel> saveCurrency(CurrencyModel currency) async {
    final currencies = await getAllCurrencies();
    final normalizedCode = currency.code.trim().toUpperCase();
    if (normalizedCode.isEmpty) {
      throw ArgumentError('Currency code must not be empty');
    }

    final duplicate = currencies.any(
      (c) => c.code.toUpperCase() == normalizedCode,
    );
    if (duplicate) {
      throw StateError('Currency $normalizedCode already exists');
    }

    final rate = currency.exchangeRateToBase > 0
        ? currency.exchangeRateToBase
        : 1.0;

    final created = CurrencyModel(
      code: normalizedCode,
      nameAr: currency.nameAr.trim(),
      nameEn: currency.nameEn.trim(),
      symbolAr: currency.symbolAr.trim().isNotEmpty
          ? currency.symbolAr.trim()
          : normalizedCode,
      symbolEn: currency.symbolEn.trim().isNotEmpty
          ? currency.symbolEn.trim()
          : normalizedCode,
      decimalDigits: currency.decimalDigits.clamp(0, 4),
      exchangeRateToBase: currency.isPrimary ? 1.0 : rate,
      isPrimary: currency.isPrimary,
      isActive: currency.isPrimary ? true : currency.isActive,
      isSystemDefault: false,
    );

    final updated = [...currencies, created];
    if (created.isPrimary) {
      final rebased = CurrencyConverter.rebaseToPrimary(
        currencies: updated,
        newPrimaryCode: created.code,
      ).map(CurrencyModel.fromEntity).toList();
      await _persist(rebased);
      return rebased.firstWhere((c) => c.code == created.code);
    }

    await _persist(updated);
    return created;
  }

  @override
  Future<bool> updateCurrency(CurrencyModel currency) async {
    final currencies = await getAllCurrencies();
    final normalizedCode = currency.code.trim().toUpperCase();
    final index = currencies.indexWhere(
      (c) => c.code.toUpperCase() == normalizedCode,
    );
    if (index == -1) return false;

    final existing = currencies[index];
    final isPrimary = existing.isPrimary || currency.isPrimary;
    final rate = isPrimary
        ? 1.0
        : (currency.exchangeRateToBase > 0
            ? currency.exchangeRateToBase
            : existing.exchangeRateToBase);

    currencies[index] = CurrencyModel(
      code: existing.code,
      nameAr: currency.nameAr.trim(),
      nameEn: currency.nameEn.trim(),
      symbolAr: currency.symbolAr.trim(),
      symbolEn: currency.symbolEn.trim(),
      decimalDigits: currency.decimalDigits.clamp(0, 4),
      exchangeRateToBase: rate,
      isPrimary: isPrimary,
      isActive: isPrimary ? true : currency.isActive,
      isSystemDefault: existing.isSystemDefault,
    );

    await _persist(currencies);
    return true;
  }

  @override
  Future<bool> deleteCurrency(String code) async {
    final currencies = await getAllCurrencies();
    final normalizedCode = code.trim().toUpperCase();
    final index = currencies.indexWhere(
      (c) => c.code.toUpperCase() == normalizedCode,
    );
    if (index == -1) return false;

    final target = currencies[index];
    // Protect system defaults (YER, SAR) and the current primary currency.
    if (target.isSystemDefault || target.isPrimary) {
      return false;
    }

    currencies.removeAt(index);
    await _persist(currencies);
    return true;
  }

  @override
  Future<List<CurrencyModel>> setPrimaryCurrency(String code) async {
    final currencies = await getAllCurrencies();
    final rebased = CurrencyConverter.rebaseToPrimary(
      currencies: currencies,
      newPrimaryCode: code,
    ).map(CurrencyModel.fromEntity).toList();
    await _persist(rebased);
    return rebased;
  }

  @override
  Future<List<CurrencyModel>> updateExchangeRate(
    String code,
    double rateToBase,
  ) async {
    if (rateToBase <= 0) {
      throw ArgumentError('Exchange rate must be greater than zero');
    }
    final currencies = await getAllCurrencies();
    final normalizedCode = code.trim().toUpperCase();
    final index = currencies.indexWhere(
      (c) => c.code.toUpperCase() == normalizedCode,
    );
    if (index == -1) return currencies;

    if (currencies[index].isPrimary) {
      return currencies;
    }

    currencies[index] = CurrencyModel.fromEntity(
      currencies[index].copyWith(exchangeRateToBase: rateToBase),
    );
    await _persist(currencies);
    return currencies;
  }

  @override
  Future<List<CurrencyModel>> resetToDefaults() async {
    final defaults = _defaultModels();
    await _persist(defaults);
    return defaults;
  }
}
