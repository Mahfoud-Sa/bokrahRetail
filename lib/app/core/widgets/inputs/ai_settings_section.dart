import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/config/theme.dart';
import 'package:bokrah_retailer/app/core/widgets/inputs/app_form_text_field.dart';
import 'package:bokrah_retailer/app/features/items/data/services/item_ai_autofill_service.dart';
import 'package:bokrah_retailer/app/features/items/domain/entities/item_ai_suggestion.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/cubits/settings_cubit.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/cubits/settings_state.dart';

/// Reusable settings form for configuring the hybrid AI item auto-fill engine.
///
/// Renders inside a styled [Card] by default (e.g. on the Settings page) or
/// borderless when [embeddedInDialog] is `true`.
class AiSettingsSection extends StatefulWidget {
  final bool embeddedInDialog;
  final VoidCallback? onSaved;
  final VoidCallback? onCancel;

  const AiSettingsSection({
    super.key,
    this.embeddedInDialog = false,
    this.onSaved,
    this.onCancel,
  });

  @override
  State<AiSettingsSection> createState() => _AiSettingsSectionState();
}

class _AiSettingsSectionState extends State<AiSettingsSection> {
  late ItemAiProvider _provider;
  late final TextEditingController _apiKeyController;
  late final TextEditingController _modelController;
  late final TextEditingController _baseUrlController;
  bool _obscureKey = true;

  @override
  void initState() {
    super.initState();
    final state = context.read<SettingsCubit>().state;
    _provider = state.aiProvider;
    _apiKeyController = TextEditingController(text: state.aiApiKey);
    _modelController = TextEditingController(text: state.aiModel);
    _baseUrlController = TextEditingController(text: state.aiBaseUrl);
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    _modelController.dispose();
    _baseUrlController.dispose();
    super.dispose();
  }

  void _syncFromState(SettingsState state) {
    if (_provider != state.aiProvider) {
      setState(() => _provider = state.aiProvider);
    }
    if (_apiKeyController.text != state.aiApiKey) {
      _apiKeyController.text = state.aiApiKey;
    }
    if (_modelController.text != state.aiModel) {
      _modelController.text = state.aiModel;
    }
    if (_baseUrlController.text != state.aiBaseUrl) {
      _baseUrlController.text = state.aiBaseUrl;
    }
  }

  bool _isSaving = false;

  Future<void> _save() async {
    if (_isSaving) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() => _isSaving = true);
    try {
      await context.read<SettingsCubit>().updateAiSettings(
        provider: _provider,
        apiKey: _apiKeyController.text,
        model: _modelController.text,
        baseUrl: _baseUrlController.text,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.aiSettingsSaveFailed),
          backgroundColor: AppTheme.error,
        ),
      );
      return;
    }
    if (!mounted) return;
    setState(() => _isSaving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.aiSettingsSavedMessage),
        backgroundColor: AppTheme.success,
      ),
    );
    widget.onSaved?.call();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final formContent = Padding(
      padding: EdgeInsetsDirectional.all(widget.embeddedInDialog ? 24 : 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(l10n, theme, colors),
          const SizedBox(height: 16),
          _buildProviderSelector(l10n, theme),
          if (_provider != ItemAiProvider.offline) ...[
            const SizedBox(height: 16),
            _buildRemoteFields(l10n),
          ],
          const SizedBox(height: 16),
          _buildActions(l10n),
        ],
      ),
    );

    return BlocListener<SettingsCubit, SettingsState>(
      listenWhen: (prev, next) =>
          prev.aiProvider != next.aiProvider ||
          prev.aiApiKey != next.aiApiKey ||
          prev.aiModel != next.aiModel ||
          prev.aiBaseUrl != next.aiBaseUrl,
      listener: (_, state) => _syncFromState(state),
      child: widget.embeddedInDialog
          ? formContent
          : Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(BkRadius.lg),
                side: BorderSide(color: colors.outlineVariant),
              ),
              child: formContent,
            ),
    );
  }

  Widget _buildHeader(
    AppLocalizations l10n,
    ThemeData theme,
    ColorScheme colors,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.auto_awesome_outlined, color: colors.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                l10n.aiSettingsSectionTitle,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          l10n.aiSettingsSectionSubtitle,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildProviderSelector(AppLocalizations l10n, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.aiSettingsProviderLabel, style: theme.textTheme.labelLarge),
        const SizedBox(height: 8),
        SegmentedButton<ItemAiProvider>(
          segments: [
            ButtonSegment(
              value: ItemAiProvider.offline,
              icon: const Icon(Icons.offline_bolt_outlined),
              label: Text(l10n.aiSettingsProviderOffline),
            ),
            ButtonSegment(
              value: ItemAiProvider.gemini,
              icon: const Icon(Icons.auto_awesome),
              label: Text(l10n.aiSettingsProviderGemini),
            ),
            ButtonSegment(
              value: ItemAiProvider.openai,
              icon: const Icon(Icons.hub_outlined),
              label: Text(l10n.aiSettingsProviderOpenAi),
            ),
          ],
          selected: {_provider},
          onSelectionChanged: (selection) {
            if (selection.isEmpty) return;
            setState(() => _provider = selection.first);
          },
        ),
      ],
    );
  }

  Widget _buildRemoteFields(AppLocalizations l10n) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          key: const ValueKey('ai_settings_api_key_field'),
          controller: _apiKeyController,
          obscureText: _obscureKey,
          decoration:
              buildAppInputDecoration(
                label: l10n.aiSettingsApiKeyLabel,
                icon: Icons.key_outlined,
                hintText: l10n.aiSettingsApiKeyHint,
              ).copyWith(
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscureKey
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  onPressed: () {
                    setState(() => _obscureKey = !_obscureKey);
                  },
                ),
              ),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey('ai_settings_model_field'),
          controller: _modelController,
          decoration: buildAppInputDecoration(
            label: l10n.aiSettingsModelLabel,
            icon: Icons.memory_outlined,
            hintText: _provider == ItemAiProvider.gemini
                ? ItemAiConfig.defaultGeminiModel
                : ItemAiConfig.defaultOpenAiModel,
          ),
        ),
        if (_provider == ItemAiProvider.openai) ...[
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('ai_settings_base_url_field'),
            controller: _baseUrlController,
            decoration: buildAppInputDecoration(
              label: l10n.aiSettingsBaseUrlLabel,
              icon: Icons.link_outlined,
              hintText: ItemAiConfig.defaultOpenAiBaseUrl,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildActions(AppLocalizations l10n) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        if (widget.onCancel != null) ...[
          TextButton(
            onPressed: _isSaving ? null : widget.onCancel,
            child: Text(l10n.cancel),
          ),
          const SizedBox(width: 8),
        ],
        FilledButton.icon(
          key: const ValueKey('settings_save_ai_button'),
          onPressed: _isSaving ? null : _save,
          icon: _isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.save_outlined, size: 18),
          label: Text(l10n.save),
        ),
      ],
    );
  }
}
