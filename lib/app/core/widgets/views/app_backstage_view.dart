import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/config/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Base entry displayed in the navigation rail of an [AppBackstageView].
sealed class AppBackstageEntry {
  const AppBackstageEntry();
}

/// A selectable navigation tab that displays its [contentBuilder] inside the
/// main content pane of [AppBackstageView].
final class AppBackstageTab extends AppBackstageEntry {
  final Key? key;
  final String id;
  final String label;
  final IconData icon;
  final IconData? selectedIcon;
  final WidgetBuilder contentBuilder;
  final Widget? badge;
  final bool enabled;

  const AppBackstageTab({
    this.key,
    required this.id,
    required this.label,
    required this.icon,
    this.selectedIcon,
    required this.contentBuilder,
    this.badge,
    this.enabled = true,
  });
}

/// A direct command button inside the [AppBackstageView] navigation rail
/// (e.g., Sign Out, Add Store, Sign In).
final class AppBackstageAction extends AppBackstageEntry {
  final Key? key;
  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final bool closeBeforeAction;
  final bool isDestructive;
  final bool isHighlighted;
  final Widget? badge;
  final bool enabled;

  const AppBackstageAction({
    this.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.closeBeforeAction = true,
    this.isDestructive = false,
    this.isHighlighted = false,
    this.badge,
    this.enabled = true,
  });
}

/// Visual separator between groups of entries in the navigation rail.
///
/// Leading, trailing, and consecutive dividers are automatically collapsed so
/// conditionally hidden role/tier entries never leave dangling separators.
final class AppBackstageDivider extends AppBackstageEntry {
  final Key? key;

  const AppBackstageDivider({this.key});
}

/// Non-interactive group heading inside the navigation rail.
final class AppBackstageSectionHeader extends AppBackstageEntry {
  final Key? key;
  final String label;

  const AppBackstageSectionHeader({this.key, required this.label});
}

/// Inherited controller exposed to content panes mounted inside
/// [AppBackstageView], allowing inner widgets to switch tabs or close the
/// Backstage overlay without tight coupling.
class AppBackstageScope extends InheritedWidget {
  final String? activeTabId;
  final ValueChanged<String> selectTab;
  final VoidCallback close;

  const AppBackstageScope({
    super.key,
    required this.activeTabId,
    required this.selectTab,
    required this.close,
    required super.child,
  });

  static AppBackstageScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<AppBackstageScope>();
  }

  static AppBackstageScope of(BuildContext context) {
    final scope = maybeOf(context);
    assert(scope != null, 'No AppBackstageScope found in context.');
    return scope!;
  }

  @override
  bool updateShouldNotify(AppBackstageScope oldWidget) {
    return activeTabId != oldWidget.activeTabId;
  }
}

/// Presents a full-workspace Microsoft Office Backstage View overlay over the
/// current screen while keeping the underlying workspace alive in memory
/// (`maintainState: true`).
///
/// Mirrors automatically in Arabic RTL (rail on right, slides from right) and
/// English LTR (rail on left, slides from left), and reacts live to theme and
/// locale changes without dismissing.
Future<T?> showAppBackstageView<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool useRootNavigator = false,
}) {
  final callerDirection = Directionality.maybeOf(context);
  return Navigator.of(context, rootNavigator: useRootNavigator).push<T>(
    PageRouteBuilder<T>(
      opaque: false,
      maintainState: true,
      barrierDismissible: false,
      transitionDuration: const Duration(milliseconds: 220),
      reverseTransitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (routeContext, animation, secondaryAnimation) {
        final locale = Localizations.maybeLocaleOf(routeContext);
        final direction = locale != null
            ? (locale.languageCode == 'ar'
                  ? TextDirection.rtl
                  : TextDirection.ltr)
            : (callerDirection ?? TextDirection.ltr);

        return Directionality(
          textDirection: direction,
          child: builder(routeContext),
        );
      },
      transitionsBuilder: (routeContext, animation, secondaryAnimation, child) {
        final locale = Localizations.maybeLocaleOf(routeContext);
        final isRtl = locale != null
            ? locale.languageCode == 'ar'
            : (callerDirection == TextDirection.rtl);
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        final slideOffset = Tween<Offset>(
          begin: Offset(isRtl ? 0.05 : -0.05, 0),
          end: Offset.zero,
        ).animate(curved);

        return FadeTransition(
          opacity: curved,
          child: SlideTransition(position: slideOffset, child: child),
        );
      },
    ),
  );
}

/// Microsoft Office Backstage View shell for Bokrah Retail full-workspace
/// overlays (ADR-0010).
///
/// - **Desktop (`>= compactBreakpoint`):** Two-pane layout with a directional
///   start brand rail (Deep Cobalt in light/dark; surface + high-contrast
///   border in high-contrast mode), circular Back button + `Esc` keycap,
///   optional [railHeader], scrollable [entries], pinned [footerEntries], and
///   a spacious content pane on the remaining surface.
/// - **Compact (`< compactBreakpoint`):** Top Backstage bar with circular
///   Back button and active tab title, horizontal scrollable navigation pills
///   for tabs and actions, and full-width content pane.
class AppBackstageView extends StatefulWidget {
  final List<AppBackstageEntry> entries;
  final List<AppBackstageEntry> footerEntries;
  final String? initialTabId;
  final Widget? railHeader;
  final String? backLabel;
  final String? backTooltip;
  final VoidCallback? onClose;
  final ValueChanged<String>? onTabChanged;
  final double railWidth;
  final double compactBreakpoint;

  const AppBackstageView({
    super.key,
    required this.entries,
    this.footerEntries = const [],
    this.initialTabId,
    this.railHeader,
    this.backLabel,
    this.backTooltip,
    this.onClose,
    this.onTabChanged,
    this.railWidth = 264,
    this.compactBreakpoint = 800,
  });

  @override
  State<AppBackstageView> createState() => _AppBackstageViewState();
}

class _AppBackstageViewState extends State<AppBackstageView> {
  String? _selectedTabId;

  List<AppBackstageTab> get _allTabs => [
    for (final entry in [...widget.entries, ...widget.footerEntries])
      if (entry is AppBackstageTab) entry,
  ];

  @override
  void initState() {
    super.initState();
    _selectedTabId = _resolveValidTabId(widget.initialTabId);
  }

  @override
  void didUpdateWidget(covariant AppBackstageView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final resolved = _resolveValidTabId(_selectedTabId);
    if (resolved != _selectedTabId) {
      _selectedTabId = resolved;
    }
  }

  String? _resolveValidTabId(String? candidate) {
    final tabs = _allTabs;
    if (tabs.isEmpty) return null;
    if (candidate != null) {
      for (final tab in tabs) {
        if (tab.id == candidate && tab.enabled) {
          return tab.id;
        }
      }
    }
    for (final tab in tabs) {
      if (tab.enabled) return tab.id;
    }
    return tabs.first.id;
  }

  AppBackstageTab? get _activeTab {
    final tabs = _allTabs;
    if (tabs.isEmpty) return null;
    final id = _resolveValidTabId(_selectedTabId);
    for (final tab in tabs) {
      if (tab.id == id) return tab;
    }
    return tabs.first;
  }

  void _selectTab(String tabId) {
    final resolved = _resolveValidTabId(tabId);
    if (resolved == null || resolved == _selectedTabId) return;
    setState(() => _selectedTabId = resolved);
    widget.onTabChanged?.call(resolved);
  }

  void _handleClose() {
    if (widget.onClose != null) {
      widget.onClose!();
      return;
    }
    Navigator.of(context).maybePop();
  }

  void _handleAction(AppBackstageAction action) {
    if (!action.enabled) return;
    if (action.closeBeforeAction) {
      _handleClose();
    }
    action.onPressed();
  }

  bool _isHighContrast(BuildContext context) {
    final tokenExt = Theme.of(context).extension<BkThemeTokens>();
    return tokenExt?.mode == 'highContrast' ||
        MediaQuery.highContrastOf(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BkThemeTokens.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final isHighContrast = _isHighContrast(context);
    final palette = _BackstageRailPalette.resolve(
      tokens: tokens,
      colorScheme: colorScheme,
      isHighContrast: isHighContrast,
    );

    final mainEntries = _sanitizeEntries(widget.entries);
    final footerEntries = _sanitizeEntries(widget.footerEntries);
    final activeTab = _activeTab;
    final backLabel = widget.backLabel ?? l10n?.backstageBackShort ?? 'Back';
    final backTooltip =
        widget.backTooltip ??
        l10n?.backstageBackToWorkspace ??
        'Back to Workspace';

    final contentPane = Container(
      key: const ValueKey('app_backstage_content_pane'),
      color: tokens['background']!,
      child: activeTab != null
          ? KeyedSubtree(
              key: ValueKey('backstage_content_${activeTab.id}'),
              child: Builder(builder: activeTab.contentBuilder),
            )
          : const SizedBox.shrink(),
    );

    return AppBackstageScope(
      activeTabId: activeTab?.id,
      selectTab: _selectTab,
      close: _handleClose,
      child: CallbackShortcuts(
        bindings: <ShortcutActivator, VoidCallback>{
          const SingleActivator(LogicalKeyboardKey.escape): _handleClose,
        },
        child: Focus(
          autofocus: true,
          child: Scaffold(
            key: const ValueKey('app_backstage_view'),
            backgroundColor: tokens['background']!,
            body: SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isCompact =
                      constraints.maxWidth < widget.compactBreakpoint;
                  if (isCompact) {
                    return _buildCompactLayout(
                      palette: palette,
                      tokens: tokens,
                      mainEntries: mainEntries,
                      footerEntries: footerEntries,
                      activeTab: activeTab,
                      backTooltip: backTooltip,
                      contentPane: contentPane,
                    );
                  }
                  return _buildDesktopLayout(
                    palette: palette,
                    tokens: tokens,
                    mainEntries: mainEntries,
                    footerEntries: footerEntries,
                    activeTab: activeTab,
                    backLabel: backLabel,
                    backTooltip: backTooltip,
                    contentPane: contentPane,
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDesktopLayout({
    required _BackstageRailPalette palette,
    required Map<String, Color> tokens,
    required List<AppBackstageEntry> mainEntries,
    required List<AppBackstageEntry> footerEntries,
    required AppBackstageTab? activeTab,
    required String backLabel,
    required String backTooltip,
    required Widget contentPane,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Directional-start Office Backstage navigation rail
        Container(
          key: const ValueKey('app_backstage_rail'),
          width: widget.railWidth,
          decoration: BoxDecoration(
            color: palette.background,
            border: BorderDirectional(
              end: BorderSide(
                color: palette.edgeBorder,
                width: palette.isHighContrast ? 1.5 : BkBorderWidth.hairline,
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Signature Office circular Back button + Esc hint
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  BkSpace.md,
                  BkSpace.lg,
                  BkSpace.md,
                  BkSpace.md,
                ),
                child: Row(
                  children: [
                    _BackstageBackButton(
                      tooltip: '$backTooltip (Esc)',
                      palette: palette,
                      onPressed: _handleClose,
                    ),
                    const SizedBox(width: BkSpace.sm + 2),
                    Expanded(
                      child: Text(
                        backLabel,
                        style: TextStyle(
                          fontSize: BkFontSize.body,
                          fontWeight: FontWeight.w600,
                          color: palette.foreground,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: palette.keycapBackground,
                          borderRadius: BorderRadius.circular(BkRadius.sm),
                          border: Border.all(
                            color: palette.divider,
                            width: BkBorderWidth.hairline,
                          ),
                        ),
                        child: Text(
                          'Esc',
                          style: TextStyle(
                            fontSize: BkFontSize.caption - 1,
                            fontWeight: FontWeight.w600,
                            color: palette.mutedForeground,
                            height: 1.1,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              if (widget.railHeader != null) ...[
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    BkSpace.md,
                    0,
                    BkSpace.md,
                    BkSpace.md,
                  ),
                  child: widget.railHeader!,
                ),
              ],

              Divider(
                height: 1,
                thickness: BkBorderWidth.hairline,
                color: palette.divider,
              ),

              // Main scrollable tabs & actions
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(vertical: BkSpace.sm),
                  children: [
                    for (final entry in mainEntries)
                      _buildDesktopEntry(
                        entry: entry,
                        activeTabId: activeTab?.id,
                        palette: palette,
                      ),
                  ],
                ),
              ),

              // Footer-pinned actions (e.g., Sign Out / Sign In)
              if (footerEntries.isNotEmpty) ...[
                Divider(
                  height: 1,
                  thickness: BkBorderWidth.hairline,
                  color: palette.divider,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: BkSpace.sm),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final entry in footerEntries)
                        _buildDesktopEntry(
                          entry: entry,
                          activeTabId: activeTab?.id,
                          palette: palette,
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),

        // Main spacious content canvas
        Expanded(child: contentPane),
      ],
    );
  }

  Widget _buildDesktopEntry({
    required AppBackstageEntry entry,
    required String? activeTabId,
    required _BackstageRailPalette palette,
  }) {
    return switch (entry) {
      AppBackstageDivider() => Padding(
        key: entry.key,
        padding: const EdgeInsets.symmetric(
          horizontal: BkSpace.md,
          vertical: BkSpace.xs + 2,
        ),
        child: Divider(
          height: 1,
          thickness: BkBorderWidth.hairline,
          color: palette.divider,
        ),
      ),
      AppBackstageSectionHeader() => Padding(
        key: entry.key,
        padding: const EdgeInsetsDirectional.fromSTEB(
          BkSpace.lg,
          BkSpace.md,
          BkSpace.lg,
          BkSpace.xs,
        ),
        child: Text(
          entry.label,
          style: TextStyle(
            fontSize: BkFontSize.caption,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
            color: palette.sectionHeader,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      AppBackstageTab() => _BackstageRailItem(
        key: entry.key,
        icon: activeTabId == entry.id
            ? (entry.selectedIcon ?? entry.icon)
            : entry.icon,
        label: entry.label,
        isSelected: activeTabId == entry.id,
        enabled: entry.enabled,
        badge: entry.badge,
        palette: palette,
        onTap: entry.enabled ? () => _selectTab(entry.id) : null,
      ),
      AppBackstageAction() => _BackstageRailItem(
        key: entry.key,
        icon: entry.icon,
        label: entry.label,
        isSelected: false,
        isDestructive: entry.isDestructive,
        isHighlighted: entry.isHighlighted,
        enabled: entry.enabled,
        badge: entry.badge,
        palette: palette,
        onTap: entry.enabled ? () => _handleAction(entry) : null,
      ),
    };
  }

  Widget _buildCompactLayout({
    required _BackstageRailPalette palette,
    required Map<String, Color> tokens,
    required List<AppBackstageEntry> mainEntries,
    required List<AppBackstageEntry> footerEntries,
    required AppBackstageTab? activeTab,
    required String backTooltip,
    required Widget contentPane,
  }) {
    final mainCompactItems = <AppBackstageEntry>[
      for (final entry in mainEntries)
        if (entry is AppBackstageTab || entry is AppBackstageAction) entry,
    ];
    final footerCompactItems = <AppBackstageEntry>[
      for (final entry in footerEntries)
        if (entry is AppBackstageTab || entry is AppBackstageAction) entry,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Top Backstage header bar
        Container(
          key: const ValueKey('app_backstage_compact_header'),
          height: 56,
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: BkSpace.md,
          ),
          decoration: BoxDecoration(
            color: palette.background,
            border: Border(
              bottom: BorderSide(
                color: palette.divider,
                width: BkBorderWidth.hairline,
              ),
            ),
          ),
          child: Row(
            children: [
              _BackstageBackButton(
                tooltip: '$backTooltip (Esc)',
                palette: palette,
                onPressed: _handleClose,
              ),
              const SizedBox(width: BkSpace.sm + 2),
              if (activeTab != null) ...[
                Icon(
                  activeTab.selectedIcon ?? activeTab.icon,
                  size: BkIconSize.medium,
                  color: palette.foreground,
                ),
                const SizedBox(width: BkSpace.sm),
                Expanded(
                  child: Text(
                    activeTab.label,
                    style: TextStyle(
                      fontSize: BkFontSize.body,
                      fontWeight: FontWeight.w700,
                      color: palette.foreground,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ] else
                const Spacer(),
            ],
          ),
        ),

        // Horizontal scrollable strip for primary tabs
        if (mainCompactItems.isNotEmpty)
          Container(
            color: palette.background,
            padding: const EdgeInsetsDirectional.fromSTEB(
              BkSpace.sm,
              BkSpace.xs + 2,
              BkSpace.sm,
              BkSpace.sm,
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var i = 0; i < mainCompactItems.length; i++) ...[
                    if (i > 0) const SizedBox(width: BkSpace.xs + 2),
                    _buildCompactChip(
                      entry: mainCompactItems[i],
                      activeTabId: activeTab?.id,
                      palette: palette,
                    ),
                  ],
                ],
              ),
            ),
          ),

        Divider(
          height: 1,
          thickness: BkBorderWidth.hairline,
          color: tokens['border']!,
        ),

        Expanded(child: contentPane),

        // Pinned footer action bar (mirrors desktop pinned footer)
        if (footerCompactItems.isNotEmpty) ...[
          Divider(
            height: 1,
            thickness: BkBorderWidth.hairline,
            color: tokens['border']!,
          ),
          Container(
            key: const ValueKey('app_backstage_compact_footer'),
            color: tokens['surface']!,
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: BkSpace.md,
              vertical: BkSpace.sm,
            ),
            child: Wrap(
              spacing: BkSpace.sm,
              runSpacing: BkSpace.xs + 2,
              children: [
                for (final entry in footerCompactItems)
                  _buildCompactFooterItem(
                    entry: entry,
                    activeTabId: activeTab?.id,
                    tokens: tokens,
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildCompactFooterItem({
    required AppBackstageEntry entry,
    required String? activeTabId,
    required Map<String, Color> tokens,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    if (entry is AppBackstageAction) {
      if (entry.isHighlighted) {
        return FilledButton.icon(
          key: entry.key,
          onPressed: entry.enabled ? () => _handleAction(entry) : null,
          icon: Icon(entry.icon, size: BkIconSize.small + 2),
          label: Text(entry.label),
        );
      }
      if (entry.isDestructive) {
        return OutlinedButton.icon(
          key: entry.key,
          style: OutlinedButton.styleFrom(
            foregroundColor: tokens['danger']!,
            side: BorderSide(color: tokens['danger']!.withValues(alpha: 0.45)),
          ),
          onPressed: entry.enabled ? () => _handleAction(entry) : null,
          icon: Icon(entry.icon, size: BkIconSize.small + 2),
          label: Text(entry.label),
        );
      }
      return OutlinedButton.icon(
        key: entry.key,
        onPressed: entry.enabled ? () => _handleAction(entry) : null,
        icon: Icon(entry.icon, size: BkIconSize.small + 2),
        label: Text(entry.label),
      );
    }

    if (entry is AppBackstageTab) {
      final selected = activeTabId == entry.id;
      return OutlinedButton.icon(
        key: entry.key,
        style: selected
            ? OutlinedButton.styleFrom(
                foregroundColor: colorScheme.primary,
                side: BorderSide(color: colorScheme.primary),
              )
            : null,
        onPressed: entry.enabled ? () => _selectTab(entry.id) : null,
        icon: Icon(entry.icon, size: BkIconSize.small + 2),
        label: Text(entry.label),
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildCompactChip({
    required AppBackstageEntry entry,
    required String? activeTabId,
    required _BackstageRailPalette palette,
  }) {
    if (entry is AppBackstageTab) {
      final selected = activeTabId == entry.id;
      final bg = selected ? palette.selectedBackground : palette.chipBackground;
      final fg = selected ? palette.selectedForeground : palette.foreground;
      return Material(
        key: entry.key,
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BkRadius.pill),
          side: BorderSide(
            color: selected ? palette.activeIndicator : palette.divider,
            width: selected ? 1.2 : BkBorderWidth.hairline,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(BkRadius.pill),
          splashFactory: InkRipple.splashFactory,
          onTap: entry.enabled ? () => _selectTab(entry.id) : null,
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: BkSpace.md,
              vertical: BkSpace.xs + 3,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  selected ? (entry.selectedIcon ?? entry.icon) : entry.icon,
                  size: BkIconSize.small + 1,
                  color: fg,
                ),
                const SizedBox(width: BkSpace.xs + 2),
                Text(
                  entry.label,
                  style: TextStyle(
                    fontSize: BkFontSize.small,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: fg,
                  ),
                ),
                if (entry.badge != null) ...[
                  const SizedBox(width: BkSpace.xs + 2),
                  entry.badge!,
                ],
              ],
            ),
          ),
        ),
      );
    }

    if (entry is AppBackstageAction) {
      final fg = entry.isDestructive
          ? palette.destructiveForeground
          : (entry.isHighlighted
                ? palette.highlightedForeground
                : palette.foreground);
      final bg = entry.isDestructive
          ? palette.destructiveSurface
          : (entry.isHighlighted
                ? palette.highlightedBackground
                : palette.chipBackground);
      return Material(
        key: entry.key,
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BkRadius.pill),
          side: BorderSide(
            color: entry.isHighlighted
                ? palette.activeIndicator
                : palette.divider,
            width: BkBorderWidth.hairline,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(BkRadius.pill),
          splashFactory: InkRipple.splashFactory,
          onTap: entry.enabled ? () => _handleAction(entry) : null,
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: BkSpace.md,
              vertical: BkSpace.xs + 3,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(entry.icon, size: BkIconSize.small + 1, color: fg),
                const SizedBox(width: BkSpace.xs + 2),
                Text(
                  entry.label,
                  style: TextStyle(
                    fontSize: BkFontSize.small,
                    fontWeight: FontWeight.w600,
                    color: fg,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return const SizedBox.shrink();
  }
}

/// Collapses consecutive dividers and strips leading/trailing dividers so
/// conditionally hidden role or tier items never leave dangling separators.
List<AppBackstageEntry> _sanitizeEntries(List<AppBackstageEntry> entries) {
  final result = <AppBackstageEntry>[];

  for (final entry in entries) {
    if (entry is AppBackstageDivider) {
      if (result.isEmpty || result.last is AppBackstageDivider) {
        continue;
      }
      result.add(entry);
    } else {
      result.add(entry);
    }
  }

  while (result.isNotEmpty && result.last is AppBackstageDivider) {
    result.removeLast();
  }

  return result;
}

class _BackstageRailPalette {
  final bool isHighContrast;
  final Color background;
  final Color foreground;
  final Color mutedForeground;
  final Color sectionHeader;
  final Color selectedBackground;
  final Color selectedForeground;
  final Color activeIndicator;
  final Color hoverBackground;
  final Color divider;
  final Color edgeBorder;
  final Color keycapBackground;
  final Color chipBackground;
  final Color destructiveForeground;
  final Color destructiveSurface;
  final Color highlightedBackground;
  final Color highlightedForeground;

  const _BackstageRailPalette({
    required this.isHighContrast,
    required this.background,
    required this.foreground,
    required this.mutedForeground,
    required this.sectionHeader,
    required this.selectedBackground,
    required this.selectedForeground,
    required this.activeIndicator,
    required this.hoverBackground,
    required this.divider,
    required this.edgeBorder,
    required this.keycapBackground,
    required this.chipBackground,
    required this.destructiveForeground,
    required this.destructiveSurface,
    required this.highlightedBackground,
    required this.highlightedForeground,
  });

  factory _BackstageRailPalette.resolve({
    required Map<String, Color> tokens,
    required ColorScheme colorScheme,
    required bool isHighContrast,
  }) {
    if (isHighContrast) {
      return _BackstageRailPalette(
        isHighContrast: true,
        background: tokens['surface']!,
        foreground: tokens['text']!,
        mutedForeground: tokens['muted']!,
        sectionHeader: tokens['muted']!,
        selectedBackground: colorScheme.primary,
        selectedForeground: colorScheme.onPrimary,
        activeIndicator: colorScheme.secondary,
        hoverBackground: tokens['surfaceAlt']!,
        divider: tokens['border']!,
        edgeBorder: tokens['border']!,
        keycapBackground: tokens['surfaceAlt']!,
        chipBackground: tokens['surfaceAlt']!,
        destructiveForeground: tokens['danger']!,
        destructiveSurface: tokens['dangerSurface']!,
        highlightedBackground: tokens['infoSurface']!,
        highlightedForeground: colorScheme.primary,
      );
    }

    return _BackstageRailPalette(
      isHighContrast: false,
      background: AppTheme.sidebarBackground,
      foreground: Colors.white,
      mutedForeground: Colors.white.withValues(alpha: 0.78),
      sectionHeader: AppTheme.darkPrimaryAction,
      selectedBackground: AppTheme.actionBlue,
      selectedForeground: Colors.white,
      activeIndicator: AppTheme.warmOrange,
      hoverBackground: AppTheme.sidebarHover,
      divider: AppTheme.sidebarBorder,
      edgeBorder: AppTheme.sidebarBorder,
      keycapBackground: Colors.white.withValues(alpha: 0.10),
      chipBackground: Colors.white.withValues(alpha: 0.08),
      destructiveForeground: const Color(0xFFFFB4B4),
      destructiveSurface: const Color(0x2EFF6B6B),
      highlightedBackground: AppTheme.warmOrange.withValues(alpha: 0.20),
      highlightedForeground: AppTheme.paleOrange,
    );
  }
}

class _BackstageBackButton extends StatelessWidget {
  final String tooltip;
  final _BackstageRailPalette palette;
  final VoidCallback onPressed;

  const _BackstageBackButton({
    required this.tooltip,
    required this.palette,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: SizedBox(
        width: 36,
        height: 36,
        child: Material(
          color: Colors.transparent,
          shape: CircleBorder(
            side: BorderSide(
              color: palette.foreground.withValues(alpha: 0.65),
              width: 1.5,
            ),
          ),
          child: InkWell(
            key: const ValueKey('backstage_back_button'),
            customBorder: const CircleBorder(),
            splashFactory: InkRipple.splashFactory,
            hoverColor: palette.hoverBackground,
            onTap: onPressed,
            child: Center(
              child: Icon(
                Icons.arrow_back_rounded,
                size: BkIconSize.medium,
                color: palette.foreground,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BackstageRailItem extends StatefulWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final bool isDestructive;
  final bool isHighlighted;
  final bool enabled;
  final Widget? badge;
  final _BackstageRailPalette palette;
  final VoidCallback? onTap;

  const _BackstageRailItem({
    super.key,
    required this.icon,
    required this.label,
    required this.isSelected,
    this.isDestructive = false,
    this.isHighlighted = false,
    this.enabled = true,
    this.badge,
    required this.palette,
    this.onTap,
  });

  @override
  State<_BackstageRailItem> createState() => _BackstageRailItemState();
}

class _BackstageRailItemState extends State<_BackstageRailItem> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;

    final Color bg;
    if (widget.isSelected) {
      bg = palette.selectedBackground;
    } else if (_isHovered && widget.enabled) {
      bg = widget.isDestructive
          ? palette.destructiveSurface
          : palette.hoverBackground;
    } else if (widget.isHighlighted) {
      bg = palette.highlightedBackground;
    } else {
      bg = Colors.transparent;
    }

    final Color fg;
    if (!widget.enabled) {
      fg = palette.mutedForeground.withValues(alpha: 0.5);
    } else if (widget.isSelected) {
      fg = palette.selectedForeground;
    } else if (widget.isDestructive) {
      fg = palette.destructiveForeground;
    } else if (widget.isHighlighted) {
      fg = palette.highlightedForeground;
    } else {
      fg = palette.foreground.withValues(alpha: 0.92);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      child: MouseRegion(
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        child: Material(
          color: bg,
          borderRadius: BorderRadius.circular(BkRadius.md),
          child: InkWell(
            borderRadius: BorderRadius.circular(BkRadius.md),
            splashFactory: InkRipple.splashFactory,
            hoverColor: Colors.transparent,
            onTap: widget.enabled ? widget.onTap : null,
            child: Container(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(BkRadius.md),
                border: widget.isHighlighted && !widget.isSelected
                    ? Border.all(
                        color: palette.activeIndicator.withValues(alpha: 0.5),
                        width: BkBorderWidth.hairline,
                      )
                    : null,
              ),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 140),
                    width: 3.5,
                    height: widget.isSelected ? 18 : 0,
                    decoration: BoxDecoration(
                      color: widget.isSelected
                          ? palette.activeIndicator
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(BkRadius.pill),
                    ),
                  ),
                  SizedBox(width: widget.isSelected ? 8.5 : 0),
                  Icon(widget.icon, size: BkIconSize.medium, color: fg),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      widget.label,
                      style: TextStyle(
                        fontSize: BkFontSize.body - 0.5,
                        fontWeight: (widget.isSelected || widget.isHighlighted)
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: fg,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (widget.badge != null) ...[
                    const SizedBox(width: BkSpace.xs + 2),
                    widget.badge!,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
