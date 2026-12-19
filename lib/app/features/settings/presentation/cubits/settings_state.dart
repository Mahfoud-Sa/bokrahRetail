import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

import 'package:bokrah_retailer/app/features/items/data/services/item_ai_autofill_service.dart';
import 'package:bokrah_retailer/app/features/items/domain/entities/item_ai_suggestion.dart';

enum BkThemeMode { light, dark, highContrast }

class SettingsState extends Equatable {
  final ThemeMode themeMode;
  final BkThemeMode bkThemeMode;
  final Locale locale;
  final ItemAiProvider aiProvider;
  final String aiApiKey;
  final String aiModel;
  final String aiBaseUrl;

  const SettingsState({
    required this.themeMode,
    required this.bkThemeMode,
    required this.locale,
    this.aiProvider = ItemAiProvider.gemini,
    this.aiApiKey = '',
    this.aiModel = '',
    this.aiBaseUrl = '',
  });

  bool get isHighContrast => bkThemeMode == BkThemeMode.highContrast;

  ItemAiConfig get aiConfig => ItemAiConfig(
    provider: aiProvider,
    apiKey: aiApiKey,
    model: aiModel,
    baseUrl: aiBaseUrl,
  );

  factory SettingsState.initial() {
    return const SettingsState(
      themeMode: ThemeMode.light,
      bkThemeMode: BkThemeMode.light,
      locale: Locale('ar'),
    );
  }

  SettingsState copyWith({
    ThemeMode? themeMode,
    BkThemeMode? bkThemeMode,
    Locale? locale,
    ItemAiProvider? aiProvider,
    String? aiApiKey,
    String? aiModel,
    String? aiBaseUrl,
  }) {
    return SettingsState(
      themeMode: themeMode ?? this.themeMode,
      bkThemeMode: bkThemeMode ?? this.bkThemeMode,
      locale: locale ?? this.locale,
      aiProvider: aiProvider ?? this.aiProvider,
      aiApiKey: aiApiKey ?? this.aiApiKey,
      aiModel: aiModel ?? this.aiModel,
      aiBaseUrl: aiBaseUrl ?? this.aiBaseUrl,
    );
  }

  @override
  List<Object?> get props => [
    themeMode,
    bkThemeMode,
    locale,
    aiProvider,
    aiApiKey,
    aiModel,
    aiBaseUrl,
  ];
}
