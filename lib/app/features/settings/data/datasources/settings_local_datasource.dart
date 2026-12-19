import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bokrah_retailer/app/features/items/domain/entities/item_ai_suggestion.dart';
import '../../presentation/cubits/settings_state.dart';

class SettingsLocalDataSource {
  static const String _themeKey = 'theme_mode';
  static const String _languageKey = 'language_code';
  static const String _aiProviderKey = 'ai_provider';
  static const String _aiApiKey = 'ai_api_key';
  static const String _aiModelKey = 'ai_model';
  static const String _aiBaseUrlKey = 'ai_base_url';

  final SharedPreferences sharedPreferences;

  SettingsLocalDataSource({required this.sharedPreferences});

  Future<void> cacheThemeMode(ThemeMode themeMode) async {
    await sharedPreferences.setString(_themeKey, themeMode.name);
  }

  Future<void> cacheBkThemeMode(BkThemeMode mode) async {
    await sharedPreferences.setString(_themeKey, mode.name);
  }

  BkThemeMode getBkThemeMode() {
    final themeName = sharedPreferences.getString(_themeKey);
    return switch (themeName) {
      'dark' => BkThemeMode.dark,
      'highContrast' => BkThemeMode.highContrast,
      _ => BkThemeMode.light,
    };
  }

  ThemeMode getThemeMode() {
    final themeName = sharedPreferences.getString(_themeKey);
    return switch (themeName) {
      'dark' => ThemeMode.dark,
      'light' => ThemeMode.light,
      _ => ThemeMode.light,
    };
  }

  Future<void> cacheLanguageCode(String languageCode) async {
    await sharedPreferences.setString(_languageKey, languageCode);
  }

  String getLanguageCode() {
    return sharedPreferences.getString(_languageKey) ?? 'ar';
  }

  Future<void> cacheAiSettings({
    required ItemAiProvider provider,
    required String apiKey,
    required String model,
    required String baseUrl,
  }) async {
    await sharedPreferences.setString(_aiProviderKey, provider.key);
    await sharedPreferences.setString(_aiApiKey, apiKey.trim());
    await sharedPreferences.setString(_aiModelKey, model.trim());
    await sharedPreferences.setString(_aiBaseUrlKey, baseUrl.trim());
  }

  ItemAiProvider getAiProvider() {
    return ItemAiProvider.fromKey(sharedPreferences.getString(_aiProviderKey));
  }

  String getAiApiKey() => sharedPreferences.getString(_aiApiKey) ?? '';

  String getAiModel() => sharedPreferences.getString(_aiModelKey) ?? '';

  String getAiBaseUrl() => sharedPreferences.getString(_aiBaseUrlKey) ?? '';
}
