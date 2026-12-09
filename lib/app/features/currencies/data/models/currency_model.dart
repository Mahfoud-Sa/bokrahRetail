import 'package:bokrah_retailer/app/features/currencies/domain/entities/currency_entity.dart';

class CurrencyModel extends CurrencyEntity {
  const CurrencyModel({
    required super.code,
    required super.nameAr,
    required super.nameEn,
    required super.symbolAr,
    required super.symbolEn,
    super.decimalDigits = 2,
    super.exchangeRateToBase = 1.0,
    super.isPrimary = false,
    super.isActive = true,
    super.isSystemDefault = false,
  });

  factory CurrencyModel.fromEntity(CurrencyEntity entity) {
    return CurrencyModel(
      code: entity.code.trim().toUpperCase(),
      nameAr: entity.nameAr.trim(),
      nameEn: entity.nameEn.trim(),
      symbolAr: entity.symbolAr.trim(),
      symbolEn: entity.symbolEn.trim(),
      decimalDigits: entity.decimalDigits,
      exchangeRateToBase: entity.exchangeRateToBase,
      isPrimary: entity.isPrimary,
      isActive: entity.isActive,
      isSystemDefault: entity.isSystemDefault,
    );
  }

  factory CurrencyModel.fromMap(Map<String, dynamic> map) {
    return CurrencyModel(
      code: (map['code'] ?? '').toString().trim().toUpperCase(),
      nameAr: (map['nameAr'] ?? '').toString(),
      nameEn: (map['nameEn'] ?? '').toString(),
      symbolAr: (map['symbolAr'] ?? '').toString(),
      symbolEn: (map['symbolEn'] ?? '').toString(),
      decimalDigits: (map['decimalDigits'] as num?)?.toInt() ?? 2,
      exchangeRateToBase:
          (map['exchangeRateToBase'] as num?)?.toDouble() ?? 1.0,
      isPrimary: map['isPrimary'] == true,
      isActive: map['isActive'] != false,
      isSystemDefault: map['isSystemDefault'] == true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'code': code,
      'nameAr': nameAr,
      'nameEn': nameEn,
      'symbolAr': symbolAr,
      'symbolEn': symbolEn,
      'decimalDigits': decimalDigits,
      'exchangeRateToBase': exchangeRateToBase,
      'isPrimary': isPrimary,
      'isActive': isActive,
      'isSystemDefault': isSystemDefault,
    };
  }
}
