import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Descriptor for a single tab inside [FluentRegionTabBar].
class FluentRegionTabItem {
  final String id;
  final String label;
  final IconData icon;
  final IconData? selectedIcon;
  final int? badgeCount;

  const FluentRegionTabItem({
    required this.id,
    required this.label,
    required this.icon,
    this.selectedIcon,
    this.badgeCount,
  });
}

/// Microsoft Fluent 2 horizontal Region Tabs (`TabList`) control.
///
/// Features Fluent 2 subtle hover states, width reservation to prevent text
/// jitter when switching bold states, animated 3px rounded brand accent
/// indicator pill, optional compact count badges, RTL/LTR keyboard arrow
/// navigation, mouse-wheel horizontal scrolling, and overflow scroll buttons
/// for desktop workspaces.
class FluentRegionTabBar extends StatefulWidget {
  final List<FluentRegionTabItem> tabs;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const FluentRegionTabBar({
    super.key,
    required this.tabs,
    required this.selectedIndex,
    required this.onSelected,
  }) : assert(tabs.length > 0),
       assert(selectedIndex >= 0 && selectedIndex < tabs.length);

  @override
  State<FluentRegionTabBar> createState() => _FluentRegionTabBarState();
}

class _FluentRegionTabBarState extends State<FluentRegionTabBar> {
  final ScrollController _scrollController = ScrollController();
  late List<GlobalKey> _tabKeys;
  bool _canScrollStart = false;
  bool _canScrollEnd = false;

  @override
  void initState() {
    super.initState();
    _tabKeys = List<GlobalKey>.generate(widget.tabs.length, (_) => GlobalKey());
    _scrollController.addListener(_updateScrollHints);
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateScrollHints());
  }

  @override
  void didUpdateWidget(covariant FluentRegionTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tabs.length != widget.tabs.length) {
      _tabKeys = List<GlobalKey>.generate(
        widget.tabs.length,
        (_) => GlobalKey(),
      );
    }
    if (oldWidget.selectedIndex != widget.selectedIndex) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _ensureTabVisible(widget.selectedIndex);
        _updateScrollHints();
      });
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_updateScrollHints);
    _scrollController.dispose();
    super.dispose();
  }

  void _updateScrollHints() {
    if (!mounted || !_scrollController.hasClients) return;
    final pos = _scrollController.position;
    final canStart = pos.pixels > 2;
    final canEnd = pos.pixels < pos.maxScrollExtent - 2;
    if (canStart != _canScrollStart || canEnd != _canScrollEnd) {
      setState(() {
        _canScrollStart = canStart;
        _canScrollEnd = canEnd;
      });
    }
  }

  void _scrollBy(double delta) {
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    final target = (pos.pixels + delta).clamp(0.0, pos.maxScrollExtent);
    _scrollController.animateTo(
      target,
      duration: const Duration(milliseconds: 180),
      curve: BkEasing.standard,
    );
  }

  void _ensureTabVisible(int index) {
    if (!mounted || index < 0 || index >= _tabKeys.length) return;
    final ctx = _tabKeys[index].currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        alignment: 0.5,
        duration: const Duration(milliseconds: 180),
        curve: BkEasing.standard,
      );
    }
  }

  void _stepSelection(BuildContext context, int logicalDelta) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final delta = isRtl ? -logicalDelta : logicalDelta;
    final next = (widget.selectedIndex + delta).clamp(
      0,
      widget.tabs.length - 1,
    );
    if (next != widget.selectedIndex) {
      widget.onSelected(next);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = BkThemeTokens.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
            _stepSelection(context, 1),
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
            _stepSelection(context, -1),
      },
      child: NotificationListener<ScrollMetricsNotification>(
        onNotification: (_) {
          WidgetsBinding.instance.addPostFrameCallback(
            (_) => _updateScrollHints(),
          );
          return false;
        },
        child: Listener(
          onPointerSignal: (event) {
            if (event is PointerScrollEvent && _scrollController.hasClients) {
              final delta = event.scrollDelta.dy != 0
                  ? event.scrollDelta.dy
                  : event.scrollDelta.dx;
              final pos = _scrollController.position;
              final target = (pos.pixels + delta).clamp(
                0.0,
                pos.maxScrollExtent,
              );
              _scrollController.jumpTo(target);
            }
          },
          child: Container(
            key: const ValueKey('fluent_region_tab_bar'),
            height: 46,
            decoration: BoxDecoration(
              color: tokens['surface']!,
              border: Border(
                bottom: BorderSide(
                  color: tokens['border']!,
                  width: BkBorderWidth.hairline,
                ),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_canScrollStart)
                  _FluentScrollArrow(
                    key: const ValueKey('fluent_region_scroll_start'),
                    icon: isRtl
                        ? Icons.chevron_right_rounded
                        : Icons.chevron_left_rounded,
                    tokens: tokens,
                    onTap: () => _scrollBy(-180),
                  ),
                Expanded(
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: BkSpace.sm,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < widget.tabs.length; i++) ...[
                          _FluentRegionTabButton(
                            key: _tabKeys[i],
                            item: widget.tabs[i],
                            isSelected: i == widget.selectedIndex,
                            tokens: tokens,
                            colorScheme: colorScheme,
                            onTap: () => widget.onSelected(i),
                          ),
                          if (i < widget.tabs.length - 1)
                            const SizedBox(width: 2),
                        ],
                      ],
                    ),
                  ),
                ),
                if (_canScrollEnd)
                  _FluentScrollArrow(
                    key: const ValueKey('fluent_region_scroll_end'),
                    icon: isRtl
                        ? Icons.chevron_left_rounded
                        : Icons.chevron_right_rounded,
                    tokens: tokens,
                    onTap: () => _scrollBy(180),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FluentScrollArrow extends StatefulWidget {
  final IconData icon;
  final Map<String, Color> tokens;
  final VoidCallback onTap;

  const _FluentScrollArrow({
    super.key,
    required this.icon,
    required this.tokens,
    required this.onTap,
  });

  @override
  State<_FluentScrollArrow> createState() => _FluentScrollArrowState();
}

class _FluentScrollArrowState extends State<_FluentScrollArrow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          width: 28,
          alignment: Alignment.center,
          color: _hovered
              ? widget.tokens['surfaceAlt']!
              : widget.tokens['surface']!,
          child: Icon(
            widget.icon,
            size: BkIconSize.small + 2,
            color: _hovered ? widget.tokens['text']! : widget.tokens['muted']!,
          ),
        ),
      ),
    );
  }
}

class _FluentRegionTabButton extends StatefulWidget {
  final FluentRegionTabItem item;
  final bool isSelected;
  final Map<String, Color> tokens;
  final ColorScheme colorScheme;
  final VoidCallback onTap;

  const _FluentRegionTabButton({
    super.key,
    required this.item,
    required this.isSelected,
    required this.tokens,
    required this.colorScheme,
    required this.onTap,
  });

  @override
  State<_FluentRegionTabButton> createState() => _FluentRegionTabButtonState();
}

class _FluentRegionTabButtonState extends State<_FluentRegionTabButton> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final tokens = widget.tokens;
    final primary = widget.colorScheme.primary;
    final isSelected = widget.isSelected;

    final Color bgColor;
    if (isSelected) {
      bgColor = _hovered
          ? primary.withValues(alpha: 0.12)
          : primary.withValues(alpha: 0.06);
    } else if (_hovered) {
      bgColor = tokens['surfaceAlt']!;
    } else {
      bgColor = Colors.transparent;
    }

    final Color iconColor = isSelected
        ? primary
        : (_hovered ? tokens['text']! : tokens['muted']!);
    final Color labelColor = isSelected || _hovered
        ? tokens['text']!
        : tokens['muted']!;

    final iconData = isSelected
        ? (widget.item.selectedIcon ?? widget.item.icon)
        : widget.item.icon;

    return Semantics(
      selected: isSelected,
      button: true,
      label: widget.item.label,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: Focus(
          onFocusChange: (value) => setState(() => _focused = value),
          child: GestureDetector(
            key: ValueKey('fluent_region_tab_${widget.item.id}'),
            behavior: HitTestBehavior.opaque,
            onTap: widget.onTap,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    curve: BkEasing.standard,
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: 10,
                      vertical: BkSpace.xs,
                    ),
                    decoration: BoxDecoration(
                      color: bgColor,
                      borderRadius: BorderRadius.circular(BkRadius.sm),
                      border: _focused
                          ? Border.all(
                              color: tokens['focus']!,
                              width: BkBorderWidth.strong,
                            )
                          : null,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          iconData,
                          size: BkIconSize.small,
                          color: iconColor,
                        ),
                        const SizedBox(width: 5),
                        // Reserve bold width so selecting a tab never shifts siblings.
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            Opacity(
                              opacity: 0,
                              child: Text(
                                widget.item.label,
                                maxLines: 1,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Text(
                              widget.item.label,
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: labelColor,
                              ),
                            ),
                          ],
                        ),
                        if (widget.item.badgeCount != null) ...[
                          const SizedBox(width: 5),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            curve: BkEasing.standard,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? primary.withValues(alpha: 0.14)
                                  : tokens['surfaceAlt']!,
                              borderRadius: BorderRadius.circular(
                                BkRadius.pill,
                              ),
                            ),
                            child: Text(
                              '${widget.item.badgeCount}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: isSelected ? primary : tokens['muted']!,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                // Fluent 2 signature rounded bottom indicator pill.
                Positioned(
                  left: 10,
                  right: 10,
                  bottom: 0,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 160),
                    curve: BkEasing.standard,
                    opacity: isSelected ? 1.0 : 0.0,
                    child: AnimatedScale(
                      duration: const Duration(milliseconds: 180),
                      curve: BkEasing.standard,
                      scale: isSelected ? 1.0 : 0.5,
                      child: Container(
                        height: 3,
                        decoration: BoxDecoration(
                          color: primary,
                          borderRadius: BorderRadius.circular(BkRadius.pill),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
