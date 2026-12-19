import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/core/widgets/dialogs/ai_settings_dialog.dart';
import 'package:bokrah_retailer/app/features/items/data/services/item_ai_autofill_service.dart';
import 'package:bokrah_retailer/app/features/items/domain/entities/item_ai_suggestion.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/cubits/settings_cubit.dart';

/// Action bar pairing an AI Auto-Fill trigger button with a live provider
/// configuration button that opens [AiSettingsDialog].
class ItemAiAutofillBar extends StatelessWidget {
  final bool isLoading;
  final VoidCallback onAutoFill;
  final VoidCallback? onOpenSettings;
  final ItemAiConfig? configOverride;

  const ItemAiAutofillBar({
    super.key,
    required this.isLoading,
    required this.onAutoFill,
    this.onOpenSettings,
    this.configOverride,
  });

  ItemAiConfig _resolveConfig(BuildContext context) {
    if (configOverride != null) return configOverride!;
    try {
      return context.watch<SettingsCubit>().state.aiConfig;
    } catch (_) {
      return const ItemAiConfig();
    }
  }

  static String resolveActiveProviderLabel(
    ItemAiConfig config,
    AppLocalizations? l10n,
  ) {
    final offlineLabel = l10n?.aiSettingsProviderOffline ?? 'محلي ذكي';
    return switch (config.provider) {
      ItemAiProvider.offline => offlineLabel,
      ItemAiProvider.gemini =>
        config.effectiveApiKey.isEmpty
            ? offlineLabel
            : (l10n?.aiSettingsProviderGemini ?? 'Gemini'),
      ItemAiProvider.openai =>
        config.effectiveApiKey.isEmpty
            ? offlineLabel
            : (l10n?.aiSettingsProviderOpenAi ?? 'OpenAI'),
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final aiConfig = _resolveConfig(context);
    final activeAiLabel = resolveActiveProviderLabel(aiConfig, l10n);

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        FilledButton.tonalIcon(
          key: const ValueKey('add_item_ai_autofill_button'),
          onPressed: isLoading ? null : onAutoFill,
          icon: isLoading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.auto_awesome, size: 18),
          label: Text(
            isLoading
                ? (l10n?.aiAutoFillLoading ?? 'جاري التحليل...')
                : (l10n?.aiAutoFillButton ?? 'تعبئة ذكية بالذكاء الاصطناعي'),
          ),
        ),
        OutlinedButton.icon(
          key: const ValueKey('add_item_ai_settings_button'),
          onPressed: onOpenSettings ?? () => AiSettingsDialog.show(context),
          icon: const Icon(Icons.tune_rounded, size: 18),
          label: Text(
            '${l10n?.aiSettingsConfigureButton ?? 'إعدادات الذكاء الاصطناعي'} ($activeAiLabel)',
          ),
        ),
      ],
    );
  }
}
