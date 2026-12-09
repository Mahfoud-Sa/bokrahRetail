import 'package:equatable/equatable.dart';

/// Represents a monetary currency configured in the Bokrah Retail system.
///
/// The system ships with two main currencies:
/// - **YER** (`ريال يمني` / Yemeni Riyal) — default primary (base) currency.
/// - **SAR** (`ريال سعودي` / Saudi Riyal) — secondary main currency.
///
/// [exchangeRateToBase] expresses how many units of the current primary (base)
/// currency equal `1` unit of this currency. For the primary currency itself,
/// [exchangeRateToBase] is always `1.0`.
class CurrencyEntity extends Equatable {
  final String code;
  final String nameAr;
  final String nameEn;
  final String symbolAr;
  final String symbolEn;
  final int decimalDigits;
  final double exchangeRateToBase;
  final bool isPrimary;
  final bool isActive;
  final bool isSystemDefault;

  const CurrencyEntity({
    required this.code,
    required this.nameAr,
    required this.nameEn,
    required this.symbolAr,
    required this.symbolEn,
    this.decimalDigits = 2,
    this.exchangeRateToBase = 1.0,
    this.isPrimary = false,
    this.isActive = true,
    this.isSystemDefault = false,
  });

  /// Default ISO code for the primary base currency (`YER`).
  static const String defaultPrimaryCode = 'YER';

  /// Default Yemeni Riyal (YER) — primary base currency.
  static const CurrencyEntity yerDefault = CurrencyEntity(
    code: 'YER',
    nameAr: 'ريال يمني',
    nameEn: 'Yemeni Riyal',
    symbolAr: 'ر.ي',
    symbolEn: 'YER',
    decimalDigits: 2,
    exchangeRateToBase: 1.0,
    isPrimary: true,
    isActive: true,
    isSystemDefault: true,
  );

  /// Default Saudi Riyal (SAR) — secondary main currency.
  ///
  /// Default exchange rate is `1 SAR = 140 YER` and can be updated at any time
  /// from the Currencies screen.
  static const CurrencyEntity sarDefault = CurrencyEntity(
    code: 'SAR',
    nameAr: 'ريال سعودي',
    nameEn: 'Saudi Riyal',
    symbolAr: 'ر.س',
    symbolEn: 'SAR',
    decimalDigits: 2,
    exchangeRateToBase: 140.0,
    isPrimary: false,
    isActive: true,
    isSystemDefault: true,
  );

  /// Default built-in currencies seeded on first launch.
  static const List<CurrencyEntity> defaultCurrencies = [
    yerDefault,
    sarDefault,
  ];

  String localizedName(bool isArabic) => isArabic ? nameAr : nameEn;

  String localizedSymbol(bool isArabic) => isArabic ? symbolAr : symbolEn;

  String formatAmount(double amount, {bool isArabic = true}) {
    return '${amount.toStringAsFixed(decimalDigits)} ${localizedSymbol(isArabic)}';
  }

  CurrencyEntity copyWith({
    String? code,
    String? nameAr,
    String? nameEn,
    String? symbolAr,
    String? symbolEn,
    int? decimalDigits,
    double? exchangeRateToBase,
    bool? isPrimary,
    bool? isActive,
    bool? isSystemDefault,
  }) {
    return CurrencyEntity(
      code: code ?? this.code,
      nameAr: nameAr ?? this.nameAr,
      nameEn: nameEn ?? this.nameEn,
      symbolAr: symbolAr ?? this.symbolAr,
      symbolEn: symbolEn ?? this.symbolEn,
      decimalDigits: decimalDigits ?? this.decimalDigits,
      exchangeRateToBase: exchangeRateToBase ?? this.exchangeRateToBase,
      isPrimary: isPrimary ?? this.isPrimary,
      isActive: isActive ?? this.isActive,
      isSystemDefault: isSystemDefault ?? this.isSystemDefault,
    );
  }

  @override
  List<Object?> get props => [
        code,
        nameAr,
        nameEn,
        symbolAr,
        symbolEn,
        decimalDigits,
        exchangeRateToBase,
        isPrimary,
        isActive,
        isSystemDefault,
      ];
}
