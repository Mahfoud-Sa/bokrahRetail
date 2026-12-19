import 'package:equatable/equatable.dart';

import 'package:bokrah_retailer/app/features/items/domain/entities/item_entity.dart';

/// Supported AI backends for item auto-fill.
enum ItemAiProvider {
  offline('offline'),
  gemini('gemini'),
  openai('openai');

  final String key;
  const ItemAiProvider(this.key);

  static ItemAiProvider fromKey(String? raw) {
    final normalized = raw?.trim().toLowerCase();
    for (final provider in ItemAiProvider.values) {
      if (provider.key == normalized) return provider;
    }
    return ItemAiProvider.gemini;
  }
}

/// Source that actually produced an [ItemAiSuggestion].
enum ItemAiSuggestionSource { gemini, openai, localFallback }

/// A suggested packaging/larger unit to attach to the item.
class SuggestedUnit extends Equatable {
  final String name;
  final double quantityInParent;

  /// Optional parent unit name. When `null`, attaches directly to the item's
  /// base unit.
  final String? parentUnitName;
  final String? generalName;

  const SuggestedUnit({
    required this.name,
    required this.quantityInParent,
    this.parentUnitName,
    this.generalName,
  });

  @override
  List<Object?> get props => [
    name,
    quantityInParent,
    parentUnitName,
    generalName,
  ];
}

/// Logical auto-fill suggestion for an item generated from its name.
class ItemAiSuggestion extends Equatable {
  final String? subname;
  final List<String> popularNames;
  final ItemUsageStatus? usageStatus;
  final int? departmentId;
  final int? categoryId;
  final int? companyId;
  final String? companyName;
  final String? brand;
  final int? manufactureYear;
  final String? shortDescription;
  final String? fullDescription;
  final String? baseUnitName;
  final List<SuggestedUnit> extraUnits;
  final List<String> colors;
  final List<String> advantages;
  final ItemAiSuggestionSource source;
  final String? fallbackReason;

  const ItemAiSuggestion({
    this.subname,
    this.popularNames = const [],
    this.usageStatus,
    this.departmentId,
    this.categoryId,
    this.companyId,
    this.companyName,
    this.brand,
    this.manufactureYear,
    this.shortDescription,
    this.fullDescription,
    this.baseUnitName,
    this.extraUnits = const [],
    this.colors = const [],
    this.advantages = const [],
    this.source = ItemAiSuggestionSource.localFallback,
    this.fallbackReason,
  });

  bool get isEmpty =>
      (subname == null || subname!.trim().isEmpty) &&
      popularNames.isEmpty &&
      usageStatus == null &&
      departmentId == null &&
      categoryId == null &&
      companyId == null &&
      (companyName == null || companyName!.trim().isEmpty) &&
      (brand == null || brand!.trim().isEmpty) &&
      manufactureYear == null &&
      (shortDescription == null || shortDescription!.trim().isEmpty) &&
      (fullDescription == null || fullDescription!.trim().isEmpty) &&
      (baseUnitName == null || baseUnitName!.trim().isEmpty) &&
      extraUnits.isEmpty &&
      colors.isEmpty &&
      advantages.isEmpty;

  ItemAiSuggestion copyWith({
    String? subname,
    List<String>? popularNames,
    ItemUsageStatus? usageStatus,
    int? departmentId,
    int? categoryId,
    int? companyId,
    String? companyName,
    String? brand,
    int? manufactureYear,
    String? shortDescription,
    String? fullDescription,
    String? baseUnitName,
    List<SuggestedUnit>? extraUnits,
    List<String>? colors,
    List<String>? advantages,
    ItemAiSuggestionSource? source,
    String? fallbackReason,
  }) {
    return ItemAiSuggestion(
      subname: subname ?? this.subname,
      popularNames: popularNames ?? this.popularNames,
      usageStatus: usageStatus ?? this.usageStatus,
      departmentId: departmentId ?? this.departmentId,
      categoryId: categoryId ?? this.categoryId,
      companyId: companyId ?? this.companyId,
      companyName: companyName ?? this.companyName,
      brand: brand ?? this.brand,
      manufactureYear: manufactureYear ?? this.manufactureYear,
      shortDescription: shortDescription ?? this.shortDescription,
      fullDescription: fullDescription ?? this.fullDescription,
      baseUnitName: baseUnitName ?? this.baseUnitName,
      extraUnits: extraUnits ?? this.extraUnits,
      colors: colors ?? this.colors,
      advantages: advantages ?? this.advantages,
      source: source ?? this.source,
      fallbackReason: fallbackReason ?? this.fallbackReason,
    );
  }

  @override
  List<Object?> get props => [
    subname,
    popularNames,
    usageStatus,
    departmentId,
    categoryId,
    companyId,
    companyName,
    brand,
    manufactureYear,
    shortDescription,
    fullDescription,
    baseUnitName,
    extraUnits,
    colors,
    advantages,
    source,
    fallbackReason,
  ];
}
