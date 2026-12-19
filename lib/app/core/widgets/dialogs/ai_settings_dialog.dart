import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/core/widgets/inputs/ai_settings_section.dart';
import 'package:bokrah_retailer/app/features/settings/data/datasources/settings_local_datasource.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/cubits/settings_cubit.dart';

/// Modal dialog allowing the user to configure AI item auto-fill settings
/// from anywhere in the application without losing their current screen state.
class AiSettingsDialog extends StatelessWidget {
  const AiSettingsDialog({super.key});

  /// Opens [AiSettingsDialog], reusing the ancestor [SettingsCubit] when
  /// available or creating a temporary instance backed by [SharedPreferences].
  static Future<void> show(BuildContext context) async {
    SettingsCubit? existingCubit;
    try {
      existingCubit = context.read<SettingsCubit>();
    } catch (_) {}

    if (existingCubit != null) {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => BlocProvider<SettingsCubit>.value(
          value: existingCubit!,
          child: const AiSettingsDialog(),
        ),
      );
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    if (!context.mounted) return;
    final tempCubit = SettingsCubit(
      localDataSource: SettingsLocalDataSource(sharedPreferences: prefs),
    );
    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => BlocProvider<SettingsCubit>.value(
          value: tempCubit,
          child: const AiSettingsDialog(),
        ),
      );
    } finally {
      await tempCubit.close();
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasL10n = AppLocalizations.of(context) != null;

    final dialog = Dialog(
      key: const ValueKey('ai_settings_dialog'),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BkRadius.lg),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: SingleChildScrollView(
          child: AiSettingsSection(
            embeddedInDialog: true,
            onSaved: () => Navigator.of(context).pop(),
            onCancel: () => Navigator.of(context).pop(),
          ),
        ),
      ),
    );

    if (hasL10n) {
      return dialog;
    }

    return Localizations.override(
      context: context,
      locale: const Locale('ar'),
      delegates: AppLocalizations.localizationsDelegates,
      child: dialog,
    );
  }
}
