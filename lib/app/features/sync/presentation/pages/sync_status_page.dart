import 'dart:convert';
import 'dart:io';

import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/sync/data/services/local_backup_service.dart';
import 'package:bokrah_retailer/app/features/sync/domain/entities/sync_conflict.dart';
import 'package:bokrah_retailer/app/features/sync/domain/entities/sync_operation.dart';
import 'package:bokrah_retailer/app/features/sync/presentation/cubits/sync_cubit.dart';
import 'package:bokrah_retailer/app/features/sync/presentation/cubits/sync_state.dart';
import 'package:bokrah_retailer/app/features/sync/presentation/widgets/sync_status_badge.dart';
import 'package:bokrah_retailer/app/initialzation_dependencies.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Displays store synchronization status, background auto-sync preference,
/// outbox queue, and manual conflict resolution using Fluent 2 surfaces and
/// [BkThemeTokens].
class SyncStatusPage extends StatelessWidget {
  final bool showAppBar;
  final LocalBackupService? backupService;

  const SyncStatusPage({
    super.key,
    this.showAppBar = true,
    this.backupService,
  });

  LocalBackupService? _resolveBackupService() {
    if (backupService != null) return backupService;
    if (singelton.isRegistered<LocalBackupService>()) {
      return singelton<LocalBackupService>();
    }
    return null;
  }

  Future<void> _exportBackup(BuildContext context, int? storeId) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final service = _resolveBackupService();
    if (service == null) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.syncBackupOperationFailed)),
      );
      return;
    }

    try {
      final jsonContent = await service.exportJson(storeId: storeId);
      final stamp = DateTime.now()
          .toIso8601String()
          .replaceAll(':', '-')
          .split('.')
          .first;
      final path = await FilePicker.platform.saveFile(
        dialogTitle: l10n.syncExportBackup,
        fileName: 'bokrah_backup_$stamp.json',
        type: FileType.custom,
        allowedExtensions: const ['json'],
        bytes: utf8.encode(jsonContent),
      );
      if (path == null) return;
      final file = File(path);
      if (!await file.exists()) {
        await file.writeAsString(jsonContent, encoding: utf8);
      }
      if (!context.mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.syncBackupExportedSuccess)),
      );
    } catch (_) {
      if (!context.mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.syncBackupOperationFailed)),
      );
    }
  }

  Future<void> _restoreBackup(BuildContext context, SyncCubit cubit) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final service = _resolveBackupService();
    if (service == null) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.syncBackupOperationFailed)),
      );
      return;
    }

    try {
      final picked = await FilePicker.platform.pickFiles(
        dialogTitle: l10n.syncRestoreBackup,
        type: FileType.custom,
        allowedExtensions: const ['json'],
        withData: true,
      );
      if (picked == null || picked.files.isEmpty) return;

      final file = picked.files.single;
      final String rawJson;
      if (file.bytes != null) {
        rawJson = utf8.decode(file.bytes!);
      } else if (file.path != null) {
        rawJson = await File(file.path!).readAsString(encoding: utf8);
      } else {
        throw const BackupFormatException('Empty backup selection.');
      }

      await service.importJson(rawJson);
      final storeId = cubit.state.activeStoreId;
      if (storeId != null && cubit.state.phase != SyncPhase.guestReadOnly) {
        await cubit.loadStoreQueue(storeId);
      }
      if (!context.mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.syncBackupRestoredSuccess)),
      );
    } catch (_) {
      if (!context.mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.syncBackupOperationFailed)),
      );
    }
  }

  Future<void> _confirmKeepServer(
    BuildContext context,
    AppLocalizations l10n,
    SyncCubit cubit,
    SyncConflict conflict,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.syncConflictConfirmDiscardTitle),
        content: Text(l10n.syncConflictConfirmDiscardMessage),
        actions: [
          TextButton(
            key: const ValueKey('sync_cancel_discard_local_button'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.syncCancelAction),
          ),
          FilledButton(
            key: const ValueKey('sync_confirm_discard_local_button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.syncConflictConfirmDiscardAction),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await cubit.resolveConflict(
        conflict.operationId,
        ConflictResolutionStrategy.serverWins,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = BkThemeTokens.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      key: const ValueKey('sync_status_page'),
      backgroundColor: tokens['background']!,
      appBar: showAppBar
          ? AppBar(
              toolbarHeight: 52,
              backgroundColor: tokens['surface']!,
              foregroundColor: tokens['text']!,
              surfaceTintColor: Colors.transparent,
              elevation: BkElevation.flat,
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(BkBorderWidth.hairline),
                child: Container(
                  height: BkBorderWidth.hairline,
                  color: tokens['border']!,
                ),
              ),
              title: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: colorScheme.primary.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(BkRadius.sm),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.sync_rounded,
                      size: BkIconSize.small + 2,
                      color: colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: BkSpace.sm),
                  Expanded(
                    child: Text(
                      l10n.syncPageTitle,
                      style: TextStyle(
                        fontSize: BkFontSize.body,
                        fontWeight: FontWeight.w600,
                        color: tokens['text']!,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              actions: [
                BlocBuilder<SyncCubit, SyncState>(
                  builder: (context, state) {
                    return Padding(
                      padding: const EdgeInsetsDirectional.only(
                        end: BkSpace.lg,
                      ),
                      child: Center(
                        child: SyncStatusBadge(
                          syncState: state,
                          display: SyncStatusDisplay.pill,
                        ),
                      ),
                    );
                  },
                ),
              ],
            )
          : null,
      body: BlocBuilder<SyncCubit, SyncState>(
        builder: (context, state) {
          final cubit = context.read<SyncCubit>();
          final isGuest = state.phase == SyncPhase.guestReadOnly;
          final isSyncing = state.phase == SyncPhase.syncing;

          return LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 640;

              return Center(
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: isWide ? BkSpace.xl : BkSpace.lg,
                    vertical: BkSpace.xl,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 920),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // 1. Overview Status & Controls Card
                        _buildStatusCard(
                          context: context,
                          l10n: l10n,
                          tokens: tokens,
                          colorScheme: colorScheme,
                          state: state,
                          cubit: cubit,
                          isGuest: isGuest,
                          isSyncing: isSyncing,
                          isWide: isWide,
                        ),
                        const SizedBox(height: BkSpace.lg),

                        // 2. Summary Metrics Strip
                        _buildMetricsStrip(
                          l10n: l10n,
                          tokens: tokens,
                          state: state,
                          isWide: isWide,
                        ),
                        const SizedBox(height: BkSpace.lg),

                        // 3. Conflicts Section (conditional)
                        if (state.conflicts.isNotEmpty) ...[
                          _buildConflictsCard(
                            context: context,
                            l10n: l10n,
                            tokens: tokens,
                            state: state,
                            cubit: cubit,
                            isWide: isWide,
                          ),
                          const SizedBox(height: BkSpace.lg),
                        ],

                        // 4. Local Backup & Restore Section
                        _buildBackupCard(
                          context: context,
                          l10n: l10n,
                          tokens: tokens,
                          colorScheme: colorScheme,
                          state: state,
                          cubit: cubit,
                          isWide: isWide,
                        ),
                        const SizedBox(height: BkSpace.lg),

                        // 5. Pending Outbox Queue Section
                        _buildQueueCard(
                          l10n: l10n,
                          tokens: tokens,
                          colorScheme: colorScheme,
                          state: state,
                          isWide: isWide,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildStatusCard({
    required BuildContext context,
    required AppLocalizations l10n,
    required Map<String, Color> tokens,
    required ColorScheme colorScheme,
    required SyncState state,
    required SyncCubit cubit,
    required bool isGuest,
    required bool isSyncing,
    required bool isWide,
  }) {
    final lastSyncedSubtitle = state.lastSyncedAt != null
        ? '${l10n.syncLastSyncedLabel}: ${_formatTimestamp(state.lastSyncedAt!)}'
        : l10n.syncNeverSynced;

    return BkCard(
      child: Padding(
        padding: EdgeInsets.all(isWide ? BkSpace.xl : BkSpace.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: BkSpace.md,
              runSpacing: BkSpace.sm,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: colorScheme.primary.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(BkRadius.md),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.cloud_sync_outlined,
                        size: BkIconSize.medium,
                        color: colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: BkSpace.md),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            l10n.syncCurrentStatusTitle,
                            style: TextStyle(
                              fontSize: BkFontSize.body,
                              fontWeight: FontWeight.w700,
                              color: tokens['text']!,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            lastSyncedSubtitle,
                            style: TextStyle(
                              fontSize: BkFontSize.small,
                              color: tokens['muted']!,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SyncStatusBadge(
                  syncState: state,
                  display: SyncStatusDisplay.pill,
                ),
              ],
            ),

            if (isGuest) ...[
              const SizedBox(height: BkSpace.md),
              _FluentInfoBar(
                key: const ValueKey('sync_guest_info_bar'),
                icon: Icons.info_outline_rounded,
                message: l10n.syncGuestNotice,
                backgroundColor: tokens['infoSurface']!,
                foregroundColor: tokens['info']!,
              ),
            ],

            if (state.lastError != null && state.lastError!.isNotEmpty) ...[
              const SizedBox(height: BkSpace.md),
              _FluentInfoBar(
                key: const ValueKey('sync_error_info_bar'),
                icon: Icons.error_outline_rounded,
                message: state.lastError!,
                backgroundColor: tokens['dangerSurface']!,
                foregroundColor: tokens['danger']!,
              ),
            ],

            const SizedBox(height: BkSpace.lg),

            // Fluent Windows 11 Setting Tile: Background Auto-Sync
            Container(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: BkSpace.md,
                vertical: BkSpace.sm,
              ),
              decoration: BoxDecoration(
                color: tokens['surfaceAlt']!,
                borderRadius: BorderRadius.circular(BkRadius.md),
                border: Border.all(
                  color: tokens['border']!,
                  width: BkBorderWidth.hairline,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.autorenew_rounded,
                    size: BkIconSize.medium,
                    color: isGuest ? tokens['muted']! : colorScheme.primary,
                  ),
                  const SizedBox(width: BkSpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l10n.syncAutoSyncTitle,
                          style: TextStyle(
                            fontSize: BkFontSize.small,
                            fontWeight: FontWeight.w600,
                            color: tokens['text']!,
                          ),
                        ),
                        Text(
                          l10n.syncAutoSyncSubtitle,
                          style: TextStyle(
                            fontSize: BkFontSize.caption,
                            color: tokens['muted']!,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: BkSpace.sm),
                  Switch.adaptive(
                    key: const ValueKey('sync_auto_sync_switch'),
                    value: state.autoSyncEnabled,
                    onChanged: isGuest ? null : cubit.setAutoSync,
                  ),
                ],
              ),
            ),

            const SizedBox(height: BkSpace.lg),

            // Primary Action Row
            Wrap(
              spacing: BkSpace.md,
              runSpacing: BkSpace.sm,
              children: [
                FilledButton.icon(
                  key: const ValueKey('sync_now_button'),
                  onPressed: isGuest || isSyncing
                      ? null
                      : () => cubit.syncNow(),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: BkSpace.lg),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(BkRadius.md),
                    ),
                  ),
                  icon: isSyncing
                      ? SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: colorScheme.onPrimary,
                          ),
                        )
                      : const Icon(
                          Icons.sync_rounded,
                          size: BkIconSize.small + 2,
                        ),
                  label: Text(
                    isSyncing ? l10n.syncStatusSyncing : l10n.syncNow,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                if (state.failedCount > 0)
                  OutlinedButton.icon(
                    key: const ValueKey('sync_retry_failed_button'),
                    onPressed: isGuest || isSyncing
                        ? null
                        : () => cubit.retryFailed(),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(
                        horizontal: BkSpace.lg,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(BkRadius.md),
                      ),
                    ),
                    icon: const Icon(
                      Icons.refresh_rounded,
                      size: BkIconSize.small + 2,
                    ),
                    label: Text(
                      '${l10n.syncRetryFailed} (${state.failedCount})',
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricsStrip({
    required AppLocalizations l10n,
    required Map<String, Color> tokens,
    required SyncState state,
    required bool isWide,
  }) {
    final metrics = [
      _FluentSyncMetricTile(
        icon: Icons.cloud_upload_outlined,
        label: l10n.syncMetricPending,
        value: '${state.pendingCount}',
        accentColor: state.pendingCount > 0
            ? tokens['warning']!
            : tokens['success']!,
        accentSurface: state.pendingCount > 0
            ? tokens['warningSurface']!
            : tokens['successSurface']!,
        tokens: tokens,
      ),
      _FluentSyncMetricTile(
        icon: Icons.error_outline_rounded,
        label: l10n.syncMetricFailed,
        value: '${state.failedCount}',
        accentColor: state.failedCount > 0
            ? tokens['danger']!
            : tokens['muted']!,
        accentSurface: state.failedCount > 0
            ? tokens['dangerSurface']!
            : tokens['surfaceAlt']!,
        tokens: tokens,
      ),
      _FluentSyncMetricTile(
        icon: Icons.warning_amber_rounded,
        label: l10n.syncMetricConflicts,
        value: '${state.conflictCount}',
        accentColor: state.conflictCount > 0
            ? tokens['danger']!
            : tokens['muted']!,
        accentSurface: state.conflictCount > 0
            ? tokens['dangerSurface']!
            : tokens['surfaceAlt']!,
        tokens: tokens,
      ),
    ];

    if (isWide) {
      return Row(
        children: [
          for (var i = 0; i < metrics.length; i++) ...[
            if (i > 0) const SizedBox(width: BkSpace.md),
            Expanded(child: metrics[i]),
          ],
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < metrics.length; i++) ...[
          if (i > 0) const SizedBox(height: BkSpace.sm),
          metrics[i],
        ],
      ],
    );
  }

  Widget _buildBackupCard({
    required BuildContext context,
    required AppLocalizations l10n,
    required Map<String, Color> tokens,
    required ColorScheme colorScheme,
    required SyncState state,
    required SyncCubit cubit,
    required bool isWide,
  }) {
    return BkCard(
      child: Padding(
        padding: EdgeInsets.all(isWide ? BkSpace.xl : BkSpace.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: colorScheme.primary.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(BkRadius.sm),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.inventory_2_outlined,
                    size: BkIconSize.small + 2,
                    color: colorScheme.primary,
                  ),
                ),
                const SizedBox(width: BkSpace.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.syncBackupSectionTitle,
                        style: TextStyle(
                          fontSize: BkFontSize.body,
                          fontWeight: FontWeight.w600,
                          color: tokens['text']!,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.syncBackupSectionSubtitle,
                        style: TextStyle(
                          fontSize: BkFontSize.caption,
                          color: tokens['muted']!,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: BkSpace.md),
            Wrap(
              spacing: BkSpace.md,
              runSpacing: BkSpace.sm,
              children: [
                OutlinedButton.icon(
                  key: const ValueKey('sync_export_backup_button'),
                  onPressed: () => _exportBackup(context, state.activeStoreId),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: BkSpace.lg),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(BkRadius.md),
                    ),
                  ),
                  icon: const Icon(
                    Icons.download_outlined,
                    size: BkIconSize.small + 2,
                  ),
                  label: Text(l10n.syncExportBackup),
                ),
                OutlinedButton.icon(
                  key: const ValueKey('sync_restore_backup_button'),
                  onPressed: () => _restoreBackup(context, cubit),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: BkSpace.lg),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(BkRadius.md),
                    ),
                  ),
                  icon: const Icon(
                    Icons.upload_file_outlined,
                    size: BkIconSize.small + 2,
                  ),
                  label: Text(l10n.syncRestoreBackup),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConflictsCard({
    required BuildContext context,
    required AppLocalizations l10n,
    required Map<String, Color> tokens,
    required SyncState state,
    required SyncCubit cubit,
    required bool isWide,
  }) {
    return BkCard(
      child: Padding(
        padding: EdgeInsets.all(isWide ? BkSpace.xl : BkSpace.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _FluentSectionHeader(
              icon: Icons.warning_amber_rounded,
              iconColor: tokens['warning']!,
              iconBg: tokens['warningSurface']!,
              title: l10n.syncConflictsTitle,
              count: state.conflictCount,
              tokens: tokens,
            ),
            Divider(height: BkSpace.xl, color: tokens['border']!),
            for (var i = 0; i < state.conflicts.length; i++) ...[
              if (i > 0) const SizedBox(height: BkSpace.md),
              _buildConflictItem(
                context: context,
                conflict: state.conflicts[i],
                l10n: l10n,
                tokens: tokens,
                cubit: cubit,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildConflictItem({
    required BuildContext context,
    required SyncConflict conflict,
    required AppLocalizations l10n,
    required Map<String, Color> tokens,
    required SyncCubit cubit,
  }) {
    final entityLabel = _entityTypeLabel(l10n, conflict.entityType);
    final diffKeys = <String>{
      ...conflict.localPayload.keys,
      ...conflict.serverPayload.keys,
    }.where((k) {
      return conflict.localPayload[k]?.toString() !=
          conflict.serverPayload[k]?.toString();
    }).toList();

    return Container(
      key: ValueKey('sync_conflict_${conflict.operationId}'),
      padding: const EdgeInsets.all(BkSpace.md),
      decoration: BoxDecoration(
        color: tokens['surfaceAlt']!,
        borderRadius: BorderRadius.circular(BkRadius.md),
        border: Border.all(
          color: tokens['warning']!.withValues(alpha: 0.40),
          width: BkBorderWidth.hairline,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.merge_type_rounded,
                size: BkIconSize.small + 2,
                color: tokens['warning']!,
              ),
              const SizedBox(width: BkSpace.xs + 2),
              Expanded(
                child: Text(
                  '$entityLabel #${conflict.localEntityId}',
                  style: TextStyle(
                    fontSize: BkFontSize.small,
                    fontWeight: FontWeight.w700,
                    color: tokens['text']!,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: BkSpace.xs),
          Text(
            conflict.reason,
            style: TextStyle(
              fontSize: BkFontSize.caption + 1,
              color: tokens['muted']!,
            ),
          ),
          if (diffKeys.isNotEmpty) ...[
            const SizedBox(height: BkSpace.sm),
            Container(
              key: ValueKey('sync_conflict_diff_${conflict.operationId}'),
              padding: const EdgeInsets.all(BkSpace.sm),
              decoration: BoxDecoration(
                color: tokens['surface']!,
                borderRadius: BorderRadius.circular(BkRadius.sm),
                border: Border.all(
                  color: tokens['border']!,
                  width: BkBorderWidth.hairline,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: Text(
                          l10n.syncConflictFieldLabel,
                          style: TextStyle(
                            fontSize: BkFontSize.caption,
                            fontWeight: FontWeight.w700,
                            color: tokens['muted']!,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(
                          l10n.syncConflictLocalLabel,
                          style: TextStyle(
                            fontSize: BkFontSize.caption,
                            fontWeight: FontWeight.w700,
                            color: tokens['warning']!,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(
                          l10n.syncConflictServerLabel,
                          style: TextStyle(
                            fontSize: BkFontSize.caption,
                            fontWeight: FontWeight.w700,
                            color: tokens['info']!,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Divider(height: BkSpace.sm, color: tokens['border']!),
                  for (final key in diffKeys)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 2,
                            child: Text(
                              key,
                              style: TextStyle(
                                fontSize: BkFontSize.caption,
                                fontWeight: FontWeight.w600,
                                color: tokens['text']!,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 3,
                            child: Text(
                              '${conflict.localPayload[key] ?? '—'}',
                              style: TextStyle(
                                fontSize: BkFontSize.caption,
                                color: tokens['text']!,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 3,
                            child: Text(
                              '${conflict.serverPayload[key] ?? '—'}',
                              style: TextStyle(
                                fontSize: BkFontSize.caption,
                                color: tokens['text']!,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: BkSpace.md),
          Wrap(
            spacing: BkSpace.sm,
            runSpacing: BkSpace.sm,
            children: [
              OutlinedButton.icon(
                key: ValueKey('sync_resolve_server_${conflict.operationId}'),
                onPressed: () =>
                    _confirmKeepServer(context, l10n, cubit, conflict),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(horizontal: BkSpace.md),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(BkRadius.sm),
                  ),
                ),
                icon: const Icon(
                  Icons.cloud_download_outlined,
                  size: BkIconSize.small,
                ),
                label: Text(l10n.syncKeepServer),
              ),
              FilledButton.icon(
                key: ValueKey('sync_resolve_client_${conflict.operationId}'),
                onPressed: () => cubit.resolveConflict(
                  conflict.operationId,
                  ConflictResolutionStrategy.clientWins,
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: tokens['warning']!,
                  foregroundColor: tokens['onWarning']!,
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(horizontal: BkSpace.md),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(BkRadius.sm),
                  ),
                ),
                icon: const Icon(Icons.upload_outlined, size: BkIconSize.small),
                label: Text(l10n.syncKeepLocal),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQueueCard({
    required AppLocalizations l10n,
    required Map<String, Color> tokens,
    required ColorScheme colorScheme,
    required SyncState state,
    required bool isWide,
  }) {
    return BkCard(
      child: Padding(
        padding: EdgeInsets.all(isWide ? BkSpace.xl : BkSpace.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _FluentSectionHeader(
              icon: Icons.queue_outlined,
              iconColor: colorScheme.primary,
              iconBg: colorScheme.primary.withValues(alpha: 0.10),
              title: l10n.syncPendingQueueTitle,
              count: state.pendingCount,
              tokens: tokens,
            ),
            Divider(height: BkSpace.xl, color: tokens['border']!),
            if (state.pendingOperations.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: BkSpace.lg),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: tokens['successSurface']!,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.cloud_done_outlined,
                        size: BkIconSize.standard,
                        color: tokens['success']!,
                      ),
                    ),
                    const SizedBox(height: BkSpace.md),
                    Text(
                      l10n.syncQueueEmptyTitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: BkFontSize.small,
                        fontWeight: FontWeight.w600,
                        color: tokens['text']!,
                      ),
                    ),
                    const SizedBox(height: BkSpace.xs),
                    Text(
                      l10n.syncQueueEmptySubtitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: BkFontSize.caption + 1,
                        color: tokens['muted']!,
                      ),
                    ),
                  ],
                ),
              )
            else
              Column(
                children: [
                  for (var i = 0; i < state.pendingOperations.length; i++) ...[
                    if (i > 0) Divider(height: 1, color: tokens['border']!),
                    _buildQueueRow(
                      op: state.pendingOperations[i],
                      l10n: l10n,
                      tokens: tokens,
                      colorScheme: colorScheme,
                    ),
                  ],
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildQueueRow({
    required SyncOperation op,
    required AppLocalizations l10n,
    required Map<String, Color> tokens,
    required ColorScheme colorScheme,
  }) {
    final isDelete = op.operationType == SyncOperationType.delete;
    final entityLabel = _entityTypeLabel(l10n, op.entityType);
    final opLabel = _operationTypeLabel(l10n, op.operationType);
    final statusLabel = _operationStatusLabel(l10n, op.status);

    final (statusBg, statusFg) = switch (op.status) {
      SyncOperationStatus.failed => (
        tokens['dangerSurface']!,
        tokens['danger']!,
      ),
      SyncOperationStatus.conflict => (
        tokens['dangerSurface']!,
        tokens['danger']!,
      ),
      SyncOperationStatus.inProgress => (
        tokens['infoSurface']!,
        tokens['info']!,
      ),
      SyncOperationStatus.pending => (
        tokens['warningSurface']!,
        tokens['warning']!,
      ),
    };

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: BkSpace.sm + 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: isDelete
                  ? tokens['dangerSurface']!
                  : colorScheme.primary.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(BkRadius.sm),
            ),
            alignment: Alignment.center,
            child: Icon(
              isDelete
                  ? Icons.delete_outline_rounded
                  : Icons.cloud_upload_outlined,
              size: BkIconSize.small + 2,
              color: isDelete ? tokens['danger']! : colorScheme.primary,
            ),
          ),
          const SizedBox(width: BkSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$entityLabel · $opLabel (#${op.localEntityId})',
                  style: TextStyle(
                    fontSize: BkFontSize.small,
                    fontWeight: FontWeight.w600,
                    color: tokens['text']!,
                  ),
                ),
                const SizedBox(height: 2),
                if (op.lastError != null && op.lastError!.isNotEmpty)
                  Text(
                    op.lastError!,
                    style: TextStyle(
                      fontSize: BkFontSize.caption,
                      color: tokens['danger']!,
                    ),
                  )
                else
                  Text(
                    '${l10n.syncOperationStatusLabel}: $statusLabel',
                    style: TextStyle(
                      fontSize: BkFontSize.caption,
                      color: tokens['muted']!,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: BkSpace.sm),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: BkSpace.sm,
              vertical: 3,
            ),
            decoration: BoxDecoration(
              color: statusBg,
              borderRadius: BorderRadius.circular(BkRadius.pill),
              border: Border.all(
                color: statusFg.withValues(alpha: 0.30),
                width: BkBorderWidth.hairline,
              ),
            ),
            child: Text(
              statusLabel,
              style: TextStyle(
                fontSize: BkFontSize.caption,
                fontWeight: FontWeight.w600,
                color: statusFg,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _formatTimestamp(DateTime dateTime) {
    final local = dateTime.toLocal();
    final y = local.year.toString().padLeft(4, '0');
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    final h = local.hour.toString().padLeft(2, '0');
    final min = local.minute.toString().padLeft(2, '0');
    return '$y-$m-$d $h:$min';
  }

  static String _entityTypeLabel(AppLocalizations l10n, SyncEntityType type) {
    return switch (type) {
      SyncEntityType.department => l10n.syncEntityDepartment,
      SyncEntityType.category => l10n.syncEntityCategory,
      SyncEntityType.company => l10n.syncEntityCompany,
      SyncEntityType.unit => l10n.syncEntityUnit,
      SyncEntityType.item => l10n.syncEntityItem,
      SyncEntityType.barcode => l10n.syncEntityBarcode,
      SyncEntityType.barcodeLink => l10n.syncEntityBarcodeLink,
      SyncEntityType.warehouse => l10n.syncEntityWarehouse,
      SyncEntityType.supplier => l10n.syncEntitySupplier,
      SyncEntityType.purchaseInvoice => l10n.syncEntityPurchaseInvoice,
      SyncEntityType.sale => l10n.syncEntitySale,
    };
  }

  static String _operationTypeLabel(
    AppLocalizations l10n,
    SyncOperationType type,
  ) {
    return switch (type) {
      SyncOperationType.create => l10n.syncOpCreate,
      SyncOperationType.update => l10n.syncOpUpdate,
      SyncOperationType.delete => l10n.syncOpDelete,
    };
  }

  static String _operationStatusLabel(
    AppLocalizations l10n,
    SyncOperationStatus status,
  ) {
    return switch (status) {
      SyncOperationStatus.pending => l10n.syncOpStatusPending,
      SyncOperationStatus.inProgress => l10n.syncOpStatusInProgress,
      SyncOperationStatus.failed => l10n.syncOpStatusFailed,
      SyncOperationStatus.conflict => l10n.syncOpStatusConflict,
    };
  }
}

class _FluentSectionHeader extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final int count;
  final Map<String, Color> tokens;

  const _FluentSectionHeader({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.count,
    required this.tokens,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: iconBg,
            borderRadius: BorderRadius.circular(BkRadius.sm),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: BkIconSize.small + 2, color: iconColor),
        ),
        const SizedBox(width: BkSpace.sm),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: BkFontSize.body,
              fontWeight: FontWeight.w600,
              color: tokens['text']!,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: BkSpace.sm,
            vertical: 2,
          ),
          decoration: BoxDecoration(
            color: tokens['surfaceAlt']!,
            borderRadius: BorderRadius.circular(BkRadius.pill),
            border: Border.all(
              color: tokens['border']!,
              width: BkBorderWidth.hairline,
            ),
          ),
          child: Text(
            '$count',
            style: TextStyle(
              fontSize: BkFontSize.caption,
              fontWeight: FontWeight.w600,
              color: tokens['text']!,
            ),
          ),
        ),
      ],
    );
  }
}

class _FluentInfoBar extends StatelessWidget {
  final IconData icon;
  final String message;
  final Color backgroundColor;
  final Color foregroundColor;

  const _FluentInfoBar({
    super.key,
    required this.icon,
    required this.message,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(BkSpace.md),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(BkRadius.md),
        border: Border.all(
          color: foregroundColor.withValues(alpha: 0.35),
          width: BkBorderWidth.hairline,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: foregroundColor, size: BkIconSize.medium),
          const SizedBox(width: BkSpace.sm),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: foregroundColor,
                fontSize: BkFontSize.small,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FluentSyncMetricTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color accentColor;
  final Color accentSurface;
  final Map<String, Color> tokens;

  const _FluentSyncMetricTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.accentColor,
    required this.accentSurface,
    required this.tokens,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(BkSpace.md),
      decoration: BoxDecoration(
        color: tokens['surface']!,
        borderRadius: BorderRadius.circular(BkRadius.md),
        border: Border.all(
          color: tokens['border']!,
          width: BkBorderWidth.hairline,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: accentSurface,
              borderRadius: BorderRadius.circular(BkRadius.sm),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: BkIconSize.medium, color: accentColor),
          ),
          const SizedBox(width: BkSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: BkFontSize.body + 4,
                    fontWeight: FontWeight.w700,
                    color: tokens['text']!,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: BkFontSize.caption,
                    color: tokens['muted']!,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
