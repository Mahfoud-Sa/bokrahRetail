import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/cubits/app_icon_cubit.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/cubits/app_icon_state.dart';
import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class CustomAppIconSection extends StatefulWidget {
  const CustomAppIconSection({super.key});

  @override
  State<CustomAppIconSection> createState() => _CustomAppIconSectionState();
}

class _CustomAppIconSectionState extends State<CustomAppIconSection> {
  bool _isDragging = false;

  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['png', 'jpg', 'jpeg', 'ico'],
        withData: true,
      );
      if (!mounted || result == null || result.files.isEmpty) return;

      final file = result.files.first;
      final cubit = context.read<AppIconCubit>();
      if (file.bytes != null) {
        await cubit.selectBytes(bytes: file.bytes!, fileName: file.name);
      } else if (file.path != null) {
        await cubit.selectFile(file.path!);
      }
    } catch (e) {
      if (!mounted) return;
      context.read<AppIconCubit>().reportSelectionError(e);
    }
  }

  Future<bool> _showRestartConfirmDialog({
    required String title,
    required String message,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: Text(l10n.customAppIconCancelAction),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: Text(l10n.customAppIconConfirmAction),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  Future<void> _confirmAndApply() async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await _showRestartConfirmDialog(
      title: l10n.customAppIconConfirmApplyTitle,
      message: l10n.customAppIconConfirmApplyMessage,
    );
    if (!mounted || !confirmed) return;
    await context.read<AppIconCubit>().applySelectedIcon();
  }

  Future<void> _confirmAndReset() async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await _showRestartConfirmDialog(
      title: l10n.customAppIconConfirmResetTitle,
      message: l10n.customAppIconConfirmResetMessage,
    );
    if (!mounted || !confirmed) return;
    await context.read<AppIconCubit>().resetToDefault();
  }

  String _localizedError(AppLocalizations l10n, AppIconErrorCode code) {
    return switch (code) {
      AppIconErrorCode.unsupportedFormat => l10n.customAppIconErrorUnsupported,
      AppIconErrorCode.fileTooLarge => l10n.customAppIconErrorTooLarge,
      AppIconErrorCode.invalidImageData => l10n.customAppIconErrorInvalidImage,
      AppIconErrorCode.installDirNotWritable =>
        l10n.customAppIconErrorNotWritable,
      AppIconErrorCode.helperMissing => l10n.customAppIconErrorHelperMissing,
      AppIconErrorCode.patchFailed => l10n.customAppIconErrorPatchFailed,
      AppIconErrorCode.unknown => l10n.customAppIconErrorUnknown,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return BlocBuilder<AppIconCubit, AppIconState>(
      builder: (context, state) {
        if (!state.isWindows) {
          return const SizedBox.shrink();
        }

        return Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(BkRadius.lg),
            side: BorderSide(color: colors.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsetsDirectional.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.app_shortcut_rounded, color: colors.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        l10n.customAppIconSectionTitle,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.customAppIconSectionSubtitle,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                if (state.patchSucceededOnLastLaunch &&
                    state.errorCode == null) ...[
                  _FeedbackBanner(
                    icon: Icons.check_circle_outline_rounded,
                    color: colors.primary,
                    background: colors.primaryContainer.withValues(alpha: 0.4),
                    message: l10n.customAppIconSuccessBanner,
                  ),
                  const SizedBox(height: 12),
                ],
                if (state.errorCode != null) ...[
                  _FeedbackBanner(
                    icon: Icons.error_outline_rounded,
                    color: colors.error,
                    background: colors.errorContainer.withValues(alpha: 0.45),
                    message: _localizedError(l10n, state.errorCode!),
                    onDismiss: () => context.read<AppIconCubit>().clearError(),
                  ),
                  const SizedBox(height: 12),
                ],
                DropTarget(
                  onDragEntered: (_) => setState(() => _isDragging = true),
                  onDragExited: (_) => setState(() => _isDragging = false),
                  onDragDone: (details) async {
                    setState(() => _isDragging = false);
                    if (details.files.isEmpty) return;
                    try {
                      final dropped = details.files.first;
                      final bytes = await dropped.readAsBytes();
                      if (!context.mounted) return;
                      await context.read<AppIconCubit>().selectBytes(
                        bytes: bytes,
                        fileName: dropped.name,
                      );
                    } catch (e) {
                      if (!context.mounted) return;
                      context.read<AppIconCubit>().reportSelectionError(e);
                    }
                  },
                  child: InkWell(
                    onTap: state.isApplying ? null : _pickFile,
                    borderRadius: BorderRadius.circular(BkRadius.md),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      width: double.infinity,
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: 20,
                        vertical: 28,
                      ),
                      decoration: BoxDecoration(
                        color: _isDragging
                            ? colors.primaryContainer.withValues(alpha: 0.35)
                            : colors.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(BkRadius.md),
                        border: Border.all(
                          color: _isDragging
                              ? colors.primary
                              : colors.outlineVariant,
                          width: _isDragging ? 2 : 1,
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.cloud_upload_outlined,
                            size: 36,
                            color: colors.primary,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            l10n.customAppIconDropZoneTitle,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            l10n.customAppIconDropZoneSubtitle,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (state.hasSelection)
                      _IconPreviewTile(
                        label: l10n.customAppIconPreviewLabel,
                        subtitle: state.selectedFileName,
                        child: Image.memory(
                          state.selectedPreviewBytes!,
                          width: 72,
                          height: 72,
                          fit: BoxFit.contain,
                        ),
                      )
                    else if (state.hasCustomIcon &&
                        state.activeCustomPreviewBytes != null)
                      _IconPreviewTile(
                        label: l10n.customAppIconActiveLabel,
                        child: Image.memory(
                          state.activeCustomPreviewBytes!,
                          width: 72,
                          height: 72,
                          fit: BoxFit.contain,
                        ),
                      )
                    else
                      _IconPreviewTile(
                        label: l10n.customAppIconDefaultLabel,
                        child: Icon(
                          Icons.storefront_rounded,
                          size: 48,
                          color: colors.primary,
                        ),
                      ),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        if (state.hasSelection)
                          OutlinedButton.icon(
                            onPressed: state.isApplying ? null : _pickFile,
                            icon: const Icon(
                              Icons.swap_horiz_rounded,
                              size: 18,
                            ),
                            label: Text(l10n.customAppIconReplaceButton),
                          ),
                        FilledButton.icon(
                          onPressed: (!state.hasSelection || state.isApplying)
                              ? null
                              : _confirmAndApply,
                          icon: state.isApplying
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.check_rounded, size: 18),
                          label: Text(l10n.customAppIconApplyButton),
                        ),
                        OutlinedButton.icon(
                          onPressed: state.isApplying ? null : _confirmAndReset,
                          icon: const Icon(Icons.restart_alt_rounded, size: 18),
                          label: Text(l10n.customAppIconResetButton),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 16,
                      color: colors.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.customAppIconTaskbarNote,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _IconPreviewTile extends StatelessWidget {
  final String label;
  final String? subtitle;
  final Widget child;

  const _IconPreviewTile({
    required this.label,
    this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 88,
          height: 88,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: colors.surfaceContainerHighest.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(BkRadius.md),
            border: Border.all(color: colors.outlineVariant),
          ),
          child: child,
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            if (subtitle != null && subtitle!.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                subtitle!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _FeedbackBanner extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color background;
  final String message;
  final VoidCallback? onDismiss;

  const _FeedbackBanner({
    required this.icon,
    required this.color,
    required this.background,
    required this.message,
    this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 12,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(BkRadius.sm),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          if (onDismiss != null)
            IconButton(
              icon: Icon(Icons.close_rounded, size: 16, color: color),
              onPressed: onDismiss,
              visualDensity: VisualDensity.compact,
            ),
        ],
      ),
    );
  }
}
