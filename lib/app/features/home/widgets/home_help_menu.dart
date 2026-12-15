import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/onboarding/onboarding.dart';
import 'package:flutter/material.dart';

/// Top-bar Help menu anchored next to Notifications in [HomeDesktopTopBar].
///
/// Opens a compact [MenuAnchor] dropdown with quick access to the
/// [AppOnboardingDialog] and [KeyboardShortcutsDialog].
class HomeHelpMenu extends StatelessWidget {
  final VoidCallback onOpenKeyboardShortcuts;
  final VoidCallback? onOpenOnboarding;

  const HomeHelpMenu({
    super.key,
    required this.onOpenKeyboardShortcuts,
    this.onOpenOnboarding,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = BkThemeTokens.of(context);

    return MenuAnchor(
      alignmentOffset: const Offset(0, 6),
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(tokens['surface']!),
        elevation: const WidgetStatePropertyAll(BkElevation.floating),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(BkRadius.lg),
            side: BorderSide(
              color: tokens['border']!,
              width: BkBorderWidth.hairline,
            ),
          ),
        ),
      ),
      menuChildren: [
        MenuItemButton(
          key: const ValueKey('help_menu_onboarding_item'),
          leadingIcon: const Icon(
            Icons.rocket_launch_outlined,
            size: BkIconSize.small + 2,
          ),
          onPressed: onOpenOnboarding ?? () => showAppOnboardingDialog(context),
          child: Text(l10n.helpMenuOnboarding),
        ),
        MenuItemButton(
          key: const ValueKey('help_menu_keyboard_shortcuts_item'),
          leadingIcon: const Icon(
            Icons.keyboard_outlined,
            size: BkIconSize.small + 2,
          ),
          trailingIcon: _KeyCap(label: 'F1', tokens: tokens),
          onPressed: onOpenKeyboardShortcuts,
          child: Text(l10n.keyboardShortcuts),
        ),
      ],
      builder: (context, controller, child) {
        return Tooltip(
          message: l10n.helpMenuTooltip,
          child: SizedBox(
            width: 36,
            height: 36,
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(BkRadius.md),
              child: InkWell(
                key: const ValueKey('header_help_menu_trigger'),
                onTap: () =>
                    controller.isOpen ? controller.close() : controller.open(),
                splashFactory: InkRipple.splashFactory,
                borderRadius: BorderRadius.circular(BkRadius.md),
                hoverColor: tokens['surfaceAlt']!,
                child: Icon(
                  Icons.help_outline_rounded,
                  size: BkIconSize.medium,
                  color: tokens['text']!,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Opens the [KeyboardShortcutsDialog] respecting the ambient [Directionality].
Future<void> showKeyboardShortcutsDialog(BuildContext context) {
  final direction = Directionality.of(context);
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => Directionality(
      textDirection: direction,
      child: const KeyboardShortcutsDialog(),
    ),
  );
}

/// Reusable keyboard shortcuts list grouped by category.
///
/// Rendered inside both [KeyboardShortcutsDialog] (`F1`) and the
/// Office Backstage Help & Shortcuts pane.
class KeyboardShortcutsContent extends StatelessWidget {
  const KeyboardShortcutsContent({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = BkThemeTokens.of(context);

    final groups = <_ShortcutGroup>[
      _ShortcutGroup(
        title: l10n.shortcutsGroupGeneral,
        items: [
          _ShortcutEntry(
            keys: const ['F1'],
            description: l10n.shortcutOpenShortcuts,
          ),
          _ShortcutEntry(
            keys: const ['Ctrl', ','],
            description: l10n.shortcutOpenSettings,
          ),
          _ShortcutEntry(
            keys: const ['Ctrl', 'B'],
            description: l10n.shortcutToggleSidebar,
          ),
          _ShortcutEntry(
            keys: const ['Esc'],
            description: l10n.shortcutCloseDialog,
          ),
          _ShortcutEntry(
            keys: const ['Tab'],
            description: l10n.shortcutNextField,
          ),
          _ShortcutEntry(
            keys: const ['Shift', 'Tab'],
            description: l10n.shortcutPrevField,
          ),
        ],
      ),
      _ShortcutGroup(
        title: l10n.shortcutsGroupNavigation,
        items: [
          _ShortcutEntry(
            keys: const ['Alt', '1'],
            description: l10n.shortcutGoDashboard,
          ),
          _ShortcutEntry(
            keys: const ['Alt', '2'],
            description: l10n.shortcutGoPos,
          ),
          _ShortcutEntry(
            keys: const ['Alt', '3'],
            description: l10n.shortcutGoItems,
          ),
          _ShortcutEntry(
            keys: const ['Alt', '4'],
            description: l10n.shortcutGoPurchases,
          ),
        ],
      ),
    ];

    return Column(
      key: const ValueKey('keyboard_shortcuts_content'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < groups.length; i++) ...[
          if (i > 0) const SizedBox(height: BkSpace.lg),
          _ShortcutSection(group: groups[i], tokens: tokens),
        ],
      ],
    );
  }
}

/// Modal dialog listing the application's keyboard shortcuts grouped by category.
class KeyboardShortcutsDialog extends StatelessWidget {
  const KeyboardShortcutsDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = BkThemeTokens.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    return Dialog(
      key: const ValueKey('keyboard_shortcuts_dialog'),
      backgroundColor: tokens['surface']!,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BkRadius.lg),
        side: BorderSide(
          color: tokens['border']!,
          width: BkBorderWidth.hairline,
        ),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520, maxHeight: 560),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                BkSpace.lg,
                BkSpace.md,
                BkSpace.sm,
                BkSpace.md,
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: colorScheme.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(BkRadius.md),
                    ),
                    child: Icon(
                      Icons.keyboard_outlined,
                      size: BkIconSize.medium,
                      color: colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: BkSpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l10n.keyboardShortcuts,
                          style: TextStyle(
                            fontSize: BkFontSize.body,
                            fontWeight: FontWeight.w700,
                            color: tokens['text']!,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.keyboardShortcutsSubtitle,
                          style: TextStyle(
                            fontSize: BkFontSize.caption,
                            color: tokens['muted']!,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    key: const ValueKey('keyboard_shortcuts_close_button'),
                    tooltip: l10n.close,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(
                      Icons.close_rounded,
                      size: BkIconSize.medium,
                      color: tokens['muted']!,
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: tokens['border']!),

            // Shortcuts list
            const Flexible(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(BkSpace.lg),
                child: KeyboardShortcutsContent(),
              ),
            ),

            Divider(height: 1, color: tokens['border']!),
            // Footer
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: BkSpace.lg,
                vertical: BkSpace.sm,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(l10n.close),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShortcutGroup {
  final String title;
  final List<_ShortcutEntry> items;

  const _ShortcutGroup({required this.title, required this.items});
}

class _ShortcutEntry {
  final List<String> keys;
  final String description;

  const _ShortcutEntry({required this.keys, required this.description});
}

class _ShortcutSection extends StatelessWidget {
  final _ShortcutGroup group;
  final Map<String, Color> tokens;

  const _ShortcutSection({required this.group, required this.tokens});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          group.title,
          style: TextStyle(
            fontSize: BkFontSize.caption,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
            color: tokens['muted']!,
          ),
        ),
        const SizedBox(height: BkSpace.sm),
        Container(
          decoration: BoxDecoration(
            color: tokens['surfaceAlt']!,
            borderRadius: BorderRadius.circular(BkRadius.md),
            border: Border.all(
              color: tokens['border']!,
              width: BkBorderWidth.hairline,
            ),
          ),
          child: Column(
            children: [
              for (var i = 0; i < group.items.length; i++) ...[
                if (i > 0) Divider(height: 1, color: tokens['border']!),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: BkSpace.md,
                    vertical: BkSpace.sm + 2,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          group.items[i].description,
                          style: TextStyle(
                            fontSize: BkFontSize.small,
                            color: tokens['text']!,
                          ),
                        ),
                      ),
                      const SizedBox(width: BkSpace.md),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (
                              var k = 0;
                              k < group.items[i].keys.length;
                              k++
                            ) ...[
                              if (k > 0)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  child: Text(
                                    '+',
                                    style: TextStyle(
                                      fontSize: BkFontSize.caption,
                                      color: tokens['muted']!,
                                    ),
                                  ),
                                ),
                              _KeyCap(
                                label: group.items[i].keys[k],
                                tokens: tokens,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _KeyCap extends StatelessWidget {
  final String label;
  final Map<String, Color> tokens;

  const _KeyCap({required this.label, required this.tokens});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 26),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: tokens['surface']!,
        borderRadius: BorderRadius.circular(BkRadius.sm),
        border: Border.all(
          color: tokens['border']!,
          width: BkBorderWidth.hairline,
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        label,
        style: TextStyle(
          fontSize: BkFontSize.caption,
          fontWeight: FontWeight.w600,
          color: tokens['text']!,
          height: 1.1,
        ),
      ),
    );
  }
}
