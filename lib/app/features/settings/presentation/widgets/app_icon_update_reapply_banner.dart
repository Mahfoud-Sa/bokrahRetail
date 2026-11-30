import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:bokrah_design_system/bokrah_design_system.dart';

import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/cubits/app_icon_cubit.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/cubits/app_icon_state.dart';

class AppIconUpdateReapplyBanner extends StatelessWidget {
  final bool isAdmin;

  const AppIconUpdateReapplyBanner({super.key, required this.isAdmin});

  @override
  Widget build(BuildContext context) {
    if (!isAdmin) return const SizedBox.shrink();

    return BlocBuilder<AppIconCubit, AppIconState>(
      builder: (context, state) {
        if (!state.isWindows) {
          return const SizedBox.shrink();
        }

        final l10n = AppLocalizations.of(context)!;
        final theme = Theme.of(context);
        final colors = theme.colorScheme;

        final banners = <Widget>[];

        if (state.errorCode == AppIconErrorCode.patchFailed) {
          banners.add(
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 0),
              child: Material(
                color: colors.errorContainer.withValues(alpha: 0.75),
                borderRadius: BorderRadius.circular(BkRadius.md),
                child: Padding(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        color: colors.onErrorContainer,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          l10n.customAppIconErrorPatchFailed,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onErrorContainer,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: colors.onErrorContainer,
                        ),
                        onPressed: () =>
                            context.read<AppIconCubit>().clearError(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        if (state.hasPendingUpdateReapply) {
          banners.add(
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 0),
              child: Material(
                color: colors.secondaryContainer.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(BkRadius.md),
                child: Padding(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Icon(
                        Icons.app_shortcut_rounded,
                        color: colors.onSecondaryContainer,
                      ),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 520),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              l10n.customAppIconUpdateReapplyTitle,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: colors.onSecondaryContainer,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              l10n.customAppIconUpdateReapplyMessage,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onSecondaryContainer,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () => context
                            .read<AppIconCubit>()
                            .dismissUpdateReapplyPrompt(),
                        child: Text(l10n.customAppIconDismissAction),
                      ),
                      OutlinedButton(
                        onPressed: state.isApplying
                            ? null
                            : () =>
                                  context.read<AppIconCubit>().resetToDefault(),
                        child: Text(l10n.customAppIconResetButton),
                      ),
                      FilledButton(
                        onPressed: state.isApplying
                            ? null
                            : () => context
                                  .read<AppIconCubit>()
                                  .reapplySavedIcon(),
                        child: Text(l10n.customAppIconUpdateReapplyAction),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        if (banners.isEmpty) return const SizedBox.shrink();
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: banners,
        );
      },
    );
  }
}
