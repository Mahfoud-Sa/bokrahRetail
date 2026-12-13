import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Base entry rendered inside an [AppContextMenu] or [AppContextMenuButton].
sealed class AppContextMenuEntry {
  const AppContextMenuEntry();
}

/// Actionable command row inside a context menu.
final class AppContextMenuItem extends AppContextMenuEntry {
  final Key? key;
  final String label;
  final IconData? icon;
  final VoidCallback? onSelected;
  final bool enabled;
  final bool isDestructive;
  final bool isSelected;
  final String? shortcutLabel;

  const AppContextMenuItem({
    this.key,
    required this.label,
    this.icon,
    this.onSelected,
    this.enabled = true,
    this.isDestructive = false,
    this.isSelected = false,
    this.shortcutLabel,
  });

  bool get isInteractive => enabled && onSelected != null;
}

/// Visual separator between groups of context menu entries.
///
/// Consecutive, leading, and trailing dividers are automatically collapsed so
/// conditionally hidden permission-gated items never leave dangling separators.
final class AppContextMenuDivider extends AppContextMenuEntry {
  final Key? key;

  const AppContextMenuDivider({this.key});
}

/// Non-interactive section heading inside a context menu.
final class AppContextMenuHeader extends AppContextMenuEntry {
  final Key? key;
  final String label;

  const AppContextMenuHeader({this.key, required this.label});
}

/// Nested submenu entry inside a context menu.
final class AppContextMenuSubmenu extends AppContextMenuEntry {
  final Key? key;
  final String label;
  final IconData? icon;
  final List<AppContextMenuEntry> children;
  final bool enabled;

  const AppContextMenuSubmenu({
    this.key,
    required this.label,
    required this.children,
    this.icon,
    this.enabled = true,
  });
}

/// Desktop-first right-click / long-press / keyboard context menu wrapper.
///
/// Wraps [child] without altering its layout, opening a Material 3 [MenuAnchor]
/// at the pointer position on secondary click (Windows desktop) or long press
/// (touch fallback), and via `Shift+F10` or the Windows Context Menu key when
/// focused.
///
/// Styling uses [BkThemeTokens] so light, dark, and high-contrast themes as
/// well as Arabic RTL / English LTR directionality work automatically.
class AppContextMenu extends StatefulWidget {
  final Widget child;
  final List<AppContextMenuEntry> items;
  final Widget? header;
  final MenuController? controller;
  final bool enabled;
  final bool enableLongPress;
  final bool enableKeyboardShortcut;
  final HitTestBehavior behavior;
  final VoidCallback? onOpen;
  final VoidCallback? onClose;

  const AppContextMenu({
    super.key,
    required this.child,
    required this.items,
    this.header,
    this.controller,
    this.enabled = true,
    this.enableLongPress = true,
    this.enableKeyboardShortcut = true,
    this.behavior = HitTestBehavior.opaque,
    this.onOpen,
    this.onClose,
  });

  /// Shared [MenuStyle] used across [AppContextMenu], [AppContextMenuButton],
  /// and nested [AppContextMenuSubmenu] popups.
  static MenuStyle menuStyle(Map<String, Color> tokens) {
    return MenuStyle(
      backgroundColor: WidgetStatePropertyAll(tokens['surface']!),
      surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
      elevation: const WidgetStatePropertyAll(BkElevation.floating),
      minimumSize: const WidgetStatePropertyAll(Size(188, 0)),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(vertical: BkSpace.xs),
      ),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BkRadius.lg),
          side: BorderSide(
            color: tokens['border']!,
            width: BkBorderWidth.hairline,
          ),
        ),
      ),
    );
  }

  @override
  State<AppContextMenu> createState() => _AppContextMenuState();
}

class _AppContextMenuState extends State<AppContextMenu> {
  final MenuController _internalController = MenuController();

  MenuController get _controller => widget.controller ?? _internalController;

  void _openAtGlobalPosition(
    BuildContext anchorContext,
    Offset globalPosition,
  ) {
    final renderObject = anchorContext.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.hasSize) {
      _controller.open();
      return;
    }
    final localPosition = renderObject.globalToLocal(globalPosition);
    _controller.open(position: localPosition);
  }

  void _openFromKeyboard(BuildContext anchorContext) {
    final renderObject = anchorContext.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.hasSize) {
      _controller.open();
      return;
    }
    final center = Offset(
      renderObject.size.width / 2,
      renderObject.size.height / 2,
    );
    _controller.open(position: center);
  }

  @override
  Widget build(BuildContext context) {
    final sanitized = _sanitizeEntries(widget.items);
    final canOpen = widget.enabled && _hasActionableEntries(sanitized);

    if (!canOpen) {
      return widget.child;
    }

    final tokens = BkThemeTokens.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final menuStyle = AppContextMenu.menuStyle(tokens);

    return MenuAnchor(
      controller: _controller,
      style: menuStyle,
      onOpen: widget.onOpen,
      onClose: widget.onClose,
      menuChildren: [
        if (widget.header != null) ...[widget.header!, _buildDivider(tokens)],
        ..._buildMenuWidgets(
          context,
          entries: sanitized,
          tokens: tokens,
          colorScheme: colorScheme,
          menuStyle: menuStyle,
        ),
      ],
      builder: (anchorContext, controller, child) {
        Widget target = GestureDetector(
          behavior: widget.behavior,
          onSecondaryTapDown: (details) =>
              _openAtGlobalPosition(anchorContext, details.globalPosition),
          onLongPressStart: widget.enableLongPress
              ? (details) =>
                    _openAtGlobalPosition(anchorContext, details.globalPosition)
              : null,
          child: child,
        );

        if (widget.enableKeyboardShortcut) {
          target = Shortcuts(
            shortcuts: const <ShortcutActivator, Intent>{
              SingleActivator(LogicalKeyboardKey.contextMenu):
                  _OpenContextMenuIntent(),
              SingleActivator(LogicalKeyboardKey.f10, shift: true):
                  _OpenContextMenuIntent(),
            },
            child: Actions(
              actions: <Type, Action<Intent>>{
                _OpenContextMenuIntent: CallbackAction<_OpenContextMenuIntent>(
                  onInvoke: (_) {
                    _openFromKeyboard(anchorContext);
                    return null;
                  },
                ),
              },
              child: target,
            ),
          );
        }

        return target;
      },
      child: widget.child,
    );
  }
}

/// Companion overflow button (`⋮`) that opens the same [AppContextMenuEntry]
/// list via [MenuAnchor].
///
/// Pair with [AppContextMenu] on cards, table rows, or tree tiles to expose
/// right-click actions to mouse, touch, and keyboard users from a single action
/// list.
class AppContextMenuButton extends StatelessWidget {
  final List<AppContextMenuEntry> items;
  final Widget? header;
  final MenuController? controller;
  final IconData icon;
  final double iconSize;
  final double buttonSize;
  final String? tooltip;
  final bool enabled;
  final VoidCallback? onOpen;
  final VoidCallback? onClose;

  const AppContextMenuButton({
    super.key,
    required this.items,
    this.header,
    this.controller,
    this.icon = Icons.more_vert_rounded,
    this.iconSize = BkIconSize.medium,
    this.buttonSize = 32,
    this.tooltip,
    this.enabled = true,
    this.onOpen,
    this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final sanitized = _sanitizeEntries(items);
    final canOpen = enabled && _hasActionableEntries(sanitized);
    final tokens = BkThemeTokens.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final menuStyle = AppContextMenu.menuStyle(tokens);

    return MenuAnchor(
      controller: controller,
      alignmentOffset: const Offset(0, BkSpace.xs),
      style: menuStyle,
      onOpen: onOpen,
      onClose: onClose,
      menuChildren: [
        if (header != null) ...[header!, _buildDivider(tokens)],
        ..._buildMenuWidgets(
          context,
          entries: sanitized,
          tokens: tokens,
          colorScheme: colorScheme,
          menuStyle: menuStyle,
        ),
      ],
      builder: (context, menuController, _) {
        final button = SizedBox(
          width: buttonSize,
          height: buttonSize,
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(BkRadius.sm),
            child: InkWell(
              onTap: canOpen
                  ? () => menuController.isOpen
                        ? menuController.close()
                        : menuController.open()
                  : null,
              splashFactory: InkRipple.splashFactory,
              borderRadius: BorderRadius.circular(BkRadius.sm),
              hoverColor: tokens['text']!.withValues(alpha: 0.06),
              highlightColor: tokens['text']!.withValues(alpha: 0.10),
              child: Center(
                child: Icon(
                  icon,
                  size: iconSize,
                  color: canOpen
                      ? tokens['muted']!
                      : tokens['muted']!.withValues(alpha: 0.45),
                ),
              ),
            ),
          ),
        );

        if (tooltip != null && tooltip!.isNotEmpty) {
          return Tooltip(message: tooltip!, child: button);
        }
        return button;
      },
    );
  }
}

class _OpenContextMenuIntent extends Intent {
  const _OpenContextMenuIntent();
}

/// Collapses consecutive dividers, strips leading/trailing dividers, and
/// sanitizes nested submenu children recursively.
List<AppContextMenuEntry> _sanitizeEntries(List<AppContextMenuEntry> entries) {
  final result = <AppContextMenuEntry>[];

  for (final entry in entries) {
    switch (entry) {
      case AppContextMenuDivider():
        if (result.isEmpty || result.last is AppContextMenuDivider) {
          continue;
        }
        result.add(entry);
      case AppContextMenuSubmenu():
        final sanitizedChildren = _sanitizeEntries(entry.children);
        result.add(
          AppContextMenuSubmenu(
            key: entry.key,
            label: entry.label,
            icon: entry.icon,
            children: sanitizedChildren,
            enabled: entry.enabled && _hasActionableEntries(sanitizedChildren),
          ),
        );
      case AppContextMenuItem():
      case AppContextMenuHeader():
        result.add(entry);
    }
  }

  while (result.isNotEmpty && result.last is AppContextMenuDivider) {
    result.removeLast();
  }

  return result;
}

bool _hasActionableEntries(List<AppContextMenuEntry> entries) {
  for (final entry in entries) {
    if (entry is AppContextMenuItem || entry is AppContextMenuSubmenu) {
      return true;
    }
  }
  return false;
}

List<Widget> _buildMenuWidgets(
  BuildContext context, {
  required List<AppContextMenuEntry> entries,
  required Map<String, Color> tokens,
  required ColorScheme colorScheme,
  required MenuStyle menuStyle,
}) {
  return [
    for (final entry in entries)
      switch (entry) {
        AppContextMenuDivider() => _buildDivider(tokens, key: entry.key),
        AppContextMenuHeader() => _buildHeader(entry, tokens),
        AppContextMenuItem() => _buildMenuItem(
          entry: entry,
          tokens: tokens,
          colorScheme: colorScheme,
        ),
        AppContextMenuSubmenu() => _buildSubmenu(
          context,
          entry: entry,
          tokens: tokens,
          colorScheme: colorScheme,
          menuStyle: menuStyle,
        ),
      },
  ];
}

Widget _buildDivider(Map<String, Color> tokens, {Key? key}) {
  return Padding(
    key: key,
    padding: const EdgeInsets.symmetric(vertical: BkSpace.xs),
    child: Divider(
      height: 1,
      thickness: BkBorderWidth.hairline,
      color: tokens['border']!,
    ),
  );
}

Widget _buildHeader(AppContextMenuHeader entry, Map<String, Color> tokens) {
  return Padding(
    key: entry.key,
    padding: const EdgeInsetsDirectional.fromSTEB(
      BkSpace.md,
      BkSpace.sm,
      BkSpace.md,
      BkSpace.xs,
    ),
    child: Text(
      entry.label,
      style: TextStyle(
        fontSize: BkFontSize.caption,
        fontWeight: FontWeight.w700,
        color: tokens['muted']!,
      ),
    ),
  );
}

Widget _buildMenuItem({
  required AppContextMenuItem entry,
  required Map<String, Color> tokens,
  required ColorScheme colorScheme,
}) {
  final interactive = entry.isInteractive;
  final Color activeForeground;
  if (entry.isDestructive) {
    activeForeground = tokens['danger']!;
  } else if (entry.isSelected) {
    activeForeground = colorScheme.primary;
  } else {
    activeForeground = tokens['text']!;
  }

  final disabledForeground = entry.isDestructive
      ? tokens['danger']!.withValues(alpha: 0.45)
      : tokens['muted']!.withValues(alpha: 0.55);

  final effectiveForeground = interactive
      ? activeForeground
      : disabledForeground;

  Widget? trailing;
  if (entry.isSelected && entry.shortcutLabel != null) {
    trailing = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _ContextMenuShortcutBadge(label: entry.shortcutLabel!, tokens: tokens),
        const SizedBox(width: BkSpace.sm),
        Icon(
          Icons.check_rounded,
          size: BkIconSize.small,
          color: effectiveForeground,
        ),
      ],
    );
  } else if (entry.shortcutLabel != null) {
    trailing = _ContextMenuShortcutBadge(
      label: entry.shortcutLabel!,
      tokens: tokens,
    );
  } else if (entry.isSelected) {
    trailing = Icon(
      Icons.check_rounded,
      size: BkIconSize.small,
      color: effectiveForeground,
    );
  }

  return MenuItemButton(
    key: entry.key,
    style: _itemButtonStyle(
      tokens: tokens,
      foreground: activeForeground,
      disabledForeground: disabledForeground,
      isDestructive: entry.isDestructive,
    ),
    leadingIcon: entry.icon != null
        ? Icon(
            entry.icon,
            size: BkIconSize.small + 2,
            color: effectiveForeground,
          )
        : null,
    trailingIcon: trailing,
    onPressed: interactive ? entry.onSelected : null,
    child: Text(
      entry.label,
      style: TextStyle(
        fontSize: BkFontSize.small,
        fontWeight: entry.isSelected ? FontWeight.w600 : FontWeight.w400,
        color: effectiveForeground,
      ),
    ),
  );
}

Widget _buildSubmenu(
  BuildContext context, {
  required AppContextMenuSubmenu entry,
  required Map<String, Color> tokens,
  required ColorScheme colorScheme,
  required MenuStyle menuStyle,
}) {
  final canOpenSubmenu = entry.enabled && entry.children.isNotEmpty;
  final disabledForeground = tokens['muted']!.withValues(alpha: 0.55);

  if (!canOpenSubmenu) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    return MenuItemButton(
      key: entry.key,
      style: _itemButtonStyle(
        tokens: tokens,
        foreground: tokens['text']!,
        disabledForeground: disabledForeground,
        isDestructive: false,
      ),
      leadingIcon: entry.icon != null
          ? Icon(
              entry.icon,
              size: BkIconSize.small + 2,
              color: disabledForeground,
            )
          : null,
      trailingIcon: Icon(
        isRtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
        size: BkIconSize.small + 2,
        color: disabledForeground,
      ),
      onPressed: null,
      child: Text(
        entry.label,
        style: TextStyle(fontSize: BkFontSize.small, color: disabledForeground),
      ),
    );
  }

  return SubmenuButton(
    key: entry.key,
    style: _itemButtonStyle(
      tokens: tokens,
      foreground: tokens['text']!,
      disabledForeground: disabledForeground,
      isDestructive: false,
    ),
    menuStyle: menuStyle,
    leadingIcon: entry.icon != null
        ? Icon(entry.icon, size: BkIconSize.small + 2, color: tokens['text']!)
        : null,
    menuChildren: _buildMenuWidgets(
      context,
      entries: entry.children,
      tokens: tokens,
      colorScheme: colorScheme,
      menuStyle: menuStyle,
    ),
    child: Text(
      entry.label,
      style: TextStyle(fontSize: BkFontSize.small, color: tokens['text']!),
    ),
  );
}

ButtonStyle _itemButtonStyle({
  required Map<String, Color> tokens,
  required Color foreground,
  required Color disabledForeground,
  required bool isDestructive,
}) {
  return ButtonStyle(
    padding: const WidgetStatePropertyAll(
      EdgeInsetsDirectional.symmetric(
        horizontal: BkSpace.md,
        vertical: BkSpace.sm,
      ),
    ),
    minimumSize: const WidgetStatePropertyAll(Size(0, 36)),
    foregroundColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.disabled)) {
        return disabledForeground;
      }
      return foreground;
    }),
    overlayColor: WidgetStateProperty.resolveWith((states) {
      if (isDestructive) {
        if (states.contains(WidgetState.pressed)) {
          return tokens['danger']!.withValues(alpha: 0.16);
        }
        if (states.contains(WidgetState.hovered) ||
            states.contains(WidgetState.focused)) {
          return tokens['dangerSurface']!;
        }
        return Colors.transparent;
      }
      if (states.contains(WidgetState.pressed)) {
        return tokens['text']!.withValues(alpha: 0.10);
      }
      if (states.contains(WidgetState.hovered) ||
          states.contains(WidgetState.focused)) {
        return tokens['surfaceAlt']!;
      }
      return Colors.transparent;
    }),
  );
}

class _ContextMenuShortcutBadge extends StatelessWidget {
  final String label;
  final Map<String, Color> tokens;

  const _ContextMenuShortcutBadge({required this.label, required this.tokens});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: tokens['surfaceAlt']!,
          borderRadius: BorderRadius.circular(BkRadius.sm),
          border: Border.all(
            color: tokens['border']!,
            width: BkBorderWidth.hairline,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: BkFontSize.caption,
            fontWeight: FontWeight.w600,
            color: tokens['muted']!,
            height: 1.1,
          ),
        ),
      ),
    );
  }
}
