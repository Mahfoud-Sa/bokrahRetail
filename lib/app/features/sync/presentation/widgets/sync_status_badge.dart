import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/sync/presentation/cubits/sync_state.dart';
import 'package:flutter/material.dart';

/// Visual presentation mode for [SyncStatusBadge].
enum SyncStatusDisplay {
  /// Full bordered status pill (default; used on SyncStatusPage and legacy callers).
  pill,

  /// Progressive-disclosure header indicator for the desktop TopBar.
  header,

  /// Compact icon-only indicator (36x36) for the mobile AppBar.
  compactIcon,
}

/// Compact, testable status indicator displaying the current store sync state.
class SyncStatusBadge extends StatelessWidget {
  final SyncState syncState;
  final VoidCallback? onTap;
  final SyncStatusDisplay display;

  const SyncStatusBadge({
    super.key,
    required this.syncState,
    this.onTap,
    this.display = SyncStatusDisplay.pill,
  });

  @override
  Widget build(BuildContext context) {
    // In header and mobile compact modes, guest read-only is omitted to avoid
    // duplicating guest identity alongside the account controls.
    if (syncState.phase == SyncPhase.guestReadOnly &&
        display != SyncStatusDisplay.pill) {
      return const SizedBox.shrink();
    }

    final tokens = BkThemeTokens.of(context);
    final l10n = AppLocalizations.of(context);
    final visual = _resolveVisual(tokens, l10n);

    return switch (display) {
      SyncStatusDisplay.pill => _buildPill(context, visual),
      SyncStatusDisplay.header => _buildHeader(context, tokens, visual),
      SyncStatusDisplay.compactIcon => _buildCompactIcon(context, visual),
    };
  }

  _SyncVisual _resolveVisual(
    Map<String, Color> tokens,
    AppLocalizations? l10n,
  ) {
    final syncedLabel = l10n?.syncStatusSynced ?? 'متزامن';
    final syncingLabel = l10n?.syncStatusSyncing ?? 'جاري المزامنة...';
    final offlineLabel = l10n?.syncStatusOffline ?? 'تعذر المزامنة';
    final pendingLabel = l10n?.syncStatusPending ?? 'قيد الانتظار';
    final conflictLabel = l10n?.syncStatusConflict ?? 'تعارض';
    final guestLabel = l10n?.syncStatusGuest ?? 'وضع الضيف';

    return switch (syncState.phase) {
      SyncPhase.syncing => _SyncVisual(
        bg: tokens['infoSurface']!,
        fg: tokens['info']!,
        icon: Icons.sync_rounded,
        label: syncingLabel,
        isSyncing: true,
        isProminent: false,
        isHealthy: false,
      ),
      SyncPhase.conflict => _SyncVisual(
        bg: tokens['dangerSurface']!,
        fg: tokens['danger']!,
        icon: Icons.warning_amber_rounded,
        label: '$conflictLabel (${syncState.conflictCount})',
        isSyncing: false,
        isProminent: true,
        isHealthy: false,
      ),
      SyncPhase.offlineOrError => _SyncVisual(
        bg: tokens['dangerSurface']!,
        fg: tokens['danger']!,
        icon: Icons.cloud_off_outlined,
        label: syncState.pendingCount > 0
            ? '$offlineLabel (${syncState.pendingCount})'
            : offlineLabel,
        isSyncing: false,
        isProminent: true,
        isHealthy: false,
      ),
      SyncPhase.guestReadOnly => _SyncVisual(
        bg: tokens['surfaceAlt']!,
        fg: tokens['muted']!,
        icon: Icons.visibility_outlined,
        label: guestLabel,
        isSyncing: false,
        isProminent: false,
        isHealthy: true,
      ),
      SyncPhase.synced || SyncPhase.idle =>
        syncState.pendingCount > 0
            ? _SyncVisual(
                bg: tokens['warningSurface']!,
                fg: tokens['warning']!,
                icon: Icons.cloud_upload_outlined,
                label: '$pendingLabel (${syncState.pendingCount})',
                isSyncing: false,
                isProminent: false,
                isHealthy: false,
              )
            : _SyncVisual(
                bg: tokens['successSurface']!,
                fg: tokens['success']!,
                icon: Icons.cloud_done_outlined,
                label: syncedLabel,
                isSyncing: false,
                isProminent: false,
                isHealthy: true,
              ),
    };
  }

  Widget _buildPill(BuildContext context, _SyncVisual visual) {
    return InkWell(
      onTap: onTap,
      splashFactory: InkRipple.splashFactory,
      borderRadius: BorderRadius.circular(BkRadius.pill),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: BkSpace.md,
          vertical: BkSpace.xs + 2,
        ),
        decoration: BoxDecoration(
          color: visual.bg,
          borderRadius: BorderRadius.circular(BkRadius.pill),
          border: Border.all(
            color: visual.fg.withValues(alpha: 0.3),
            width: BkBorderWidth.hairline,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(visual.icon, size: BkIconSize.small, color: visual.fg),
            const SizedBox(width: BkSpace.xs + 2),
            Text(
              visual.label,
              style: TextStyle(
                color: visual.fg,
                fontSize: BkFontSize.caption,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    Map<String, Color> tokens,
    _SyncVisual visual,
  ) {
    // Healthy state: quiet borderless dot + muted label, hover reveals surfaceAlt.
    if (visual.isHealthy) {
      return Tooltip(
        message: visual.label,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(BkRadius.md),
          child: InkWell(
            onTap: onTap,
            splashFactory: InkRipple.splashFactory,
            borderRadius: BorderRadius.circular(BkRadius.md),
            hoverColor: tokens['surfaceAlt']!,
            child: SizedBox(
              height: 36,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: BkSpace.sm),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: visual.fg,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: BkSpace.xs + 2),
                    Text(
                      visual.label,
                      style: TextStyle(
                        color: tokens['muted']!,
                        fontSize: BkFontSize.caption,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    // Syncing, pending, offline, or conflict: progressive elevation in emphasis.
    final bgColor = visual.isProminent
        ? visual.bg
        : visual.bg.withValues(alpha: 0.75);

    return Tooltip(
      message: visual.label,
      child: Material(
        color: bgColor,
        borderRadius: BorderRadius.circular(BkRadius.md),
        child: InkWell(
          onTap: onTap,
          splashFactory: InkRipple.splashFactory,
          borderRadius: BorderRadius.circular(BkRadius.md),
          child: Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: BkSpace.md),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(BkRadius.md),
              border: visual.isProminent
                  ? Border.all(
                      color: visual.fg.withValues(alpha: 0.35),
                      width: BkBorderWidth.hairline,
                    )
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (visual.isSyncing)
                  SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: visual.fg,
                    ),
                  )
                else
                  Icon(visual.icon, size: BkIconSize.small, color: visual.fg),
                const SizedBox(width: BkSpace.xs + 2),
                Text(
                  visual.label,
                  style: TextStyle(
                    color: visual.fg,
                    fontSize: BkFontSize.caption,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCompactIcon(BuildContext context, _SyncVisual visual) {
    return Tooltip(
      message: visual.label,
      child: SizedBox(
        width: 36,
        height: 36,
        child: Material(
          color: visual.isProminent ? visual.bg : Colors.transparent,
          borderRadius: BorderRadius.circular(BkRadius.md),
          child: InkWell(
            onTap: onTap,
            splashFactory: InkRipple.splashFactory,
            borderRadius: BorderRadius.circular(BkRadius.md),
            child: Center(
              child: visual.isSyncing
                  ? SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: visual.fg,
                      ),
                    )
                  : Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Icon(
                          visual.icon,
                          size: BkIconSize.medium,
                          color: visual.isHealthy
                              ? Theme.of(context).colorScheme.onSurfaceVariant
                              : visual.fg,
                        ),
                        PositionedDirectional(
                          end: -2,
                          top: -2,
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: visual.fg,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SyncVisual {
  final Color bg;
  final Color fg;
  final IconData icon;
  final String label;
  final bool isSyncing;
  final bool isProminent;
  final bool isHealthy;

  const _SyncVisual({
    required this.bg,
    required this.fg,
    required this.icon,
    required this.label,
    required this.isSyncing,
    required this.isProminent,
    required this.isHealthy,
  });
}
