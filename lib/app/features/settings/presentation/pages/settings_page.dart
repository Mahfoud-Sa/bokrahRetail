import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/core/widgets/widgets.dart';
import 'package:bokrah_retailer/app/features/auth/presentation/cubits/auth_cubit.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/cubits/settings_cubit.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/cubits/settings_state.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/widgets/custom_app_icon_section.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/widgets/excel_downloads_section.dart';
import 'package:bokrah_retailer/app/features/users/presentation/cubits/session_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class SettingsPage extends StatelessWidget {
  final bool embedded;

  /// Optional test hook to override the Admin operator check without needing
  /// full auth/session providers in isolated widget tests.
  final bool? canManageAppIconOverride;

  /// Optional override invoked when opening Document Designer & Templates
  /// (e.g., switching to the Backstage Printers & Templates tab without
  /// pushing a separate route).
  final VoidCallback? onOpenDocumentDesigner;

  const SettingsPage({
    super.key,
    this.embedded = false,
    this.canManageAppIconOverride,
    this.onOpenDocumentDesigner,
  });

  bool _resolveCanManageAppIcon(BuildContext context) {
    if (canManageAppIconOverride != null) {
      return canManageAppIconOverride!;
    }
    try {
      final authState = context.watch<AuthCubit>().state;
      final sessionState = context.watch<SessionCubit>().state;
      return authState.isAuthenticated &&
          !authState.isGuest &&
          sessionState.isAdmin;
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final canManageAppIcon = _resolveCanManageAppIcon(context);

    final content = SingleChildScrollView(
      padding: const EdgeInsetsDirectional.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.settingsPageTitle,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 20),
              Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(BkRadius.lg),
                  side: BorderSide(color: colors.outlineVariant),
                ),
                child: Padding(
                  padding: const EdgeInsetsDirectional.all(20),
                  child: BlocBuilder<SettingsCubit, SettingsState>(
                    builder: (context, settingsState) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.palette_outlined,
                                color: colors.primary,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                l10n.settingsAppearanceSectionTitle,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            l10n.settingsThemeLabel,
                            style: theme.textTheme.labelLarge,
                          ),
                          const SizedBox(height: 8),
                          SegmentedButton<BkThemeMode>(
                            segments: [
                              ButtonSegment(
                                value: BkThemeMode.light,
                                icon: const Icon(Icons.light_mode_outlined),
                                label: Text(l10n.settingsThemeLight),
                              ),
                              ButtonSegment(
                                value: BkThemeMode.dark,
                                icon: const Icon(Icons.dark_mode_outlined),
                                label: Text(l10n.settingsThemeDark),
                              ),
                              ButtonSegment(
                                value: BkThemeMode.highContrast,
                                icon: const Icon(Icons.contrast_rounded),
                                label: Text(l10n.settingsThemeHighContrast),
                              ),
                            ],
                            selected: {settingsState.bkThemeMode},
                            onSelectionChanged: (selection) {
                              if (selection.isEmpty) return;
                              context.read<SettingsCubit>().updateBkThemeMode(
                                selection.first,
                              );
                            },
                          ),
                          const SizedBox(height: 20),
                          Text(
                            l10n.settingsLanguageLabel,
                            style: theme.textTheme.labelLarge,
                          ),
                          const SizedBox(height: 8),
                          SegmentedButton<String>(
                            segments: [
                              ButtonSegment(
                                value: 'ar',
                                label: Text(l10n.settingsLanguageArabic),
                              ),
                              ButtonSegment(
                                value: 'en',
                                label: Text(l10n.settingsLanguageEnglish),
                              ),
                            ],
                            selected: {settingsState.locale.languageCode},
                            onSelectionChanged: (selection) {
                              if (selection.isEmpty) return;
                              context.read<SettingsCubit>().updateLanguageCode(
                                selection.first,
                              );
                            },
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
              if (canManageAppIcon) ...[
                const SizedBox(height: 20),
                const CustomAppIconSection(),
              ],
              const SizedBox(height: 20),
              const AiSettingsSection(),
              const SizedBox(height: 20),
              const ExcelDownloadsSection(),
              const SizedBox(height: 20),
              Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(BkRadius.lg),
                  side: BorderSide(color: colors.outlineVariant),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsetsDirectional.all(20),
                  leading: const Icon(Icons.design_services_outlined),
                  title: Text(l10n.docDesignerTitle),
                  subtitle: Text(l10n.docDesignerSubtitle),
                  trailing: BkButton(
                    key: const ValueKey('settings_open_doc_designer_button'),
                    label: l10n.docDesignerTitle,
                    variant: BkButtonVariant.secondary,
                    onPressed:
                        onOpenDocumentDesigner ??
                        () => context.push('/document-designer'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (embedded) {
      return content;
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsPageTitle)),
      body: content,
    );
  }
}
