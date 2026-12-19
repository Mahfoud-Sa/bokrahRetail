import 'package:flutter/material.dart';

/// Responsive section navigation for the item editor workspace.
///
/// Wide layouts use a compact navigation rail. Narrow layouts use a dropdown
/// so the form remains usable when the application window is resized.
class ItemEditorSectionNavigation extends StatelessWidget {
  final int selectedIndex;
  final List<String> labels;
  final List<IconData> icons;
  final ValueChanged<int> onSelected;
  final bool compact;

  const ItemEditorSectionNavigation({
    super.key,
    required this.selectedIndex,
    required this.labels,
    required this.icons,
    required this.onSelected,
    this.compact = false,
  }) : assert(labels.length == icons.length);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (compact) {
      return DropdownButtonFormField<int>(
        key: const ValueKey('item_editor_section_dropdown'),
        initialValue: selectedIndex,
        isExpanded: true,
        decoration: const InputDecoration(
          border: OutlineInputBorder(),
          contentPadding: EdgeInsetsDirectional.symmetric(
            horizontal: 12,
            vertical: 8,
          ),
        ),
        items: List.generate(
          labels.length,
          (index) => DropdownMenuItem(
            value: index,
            child: Row(
              children: [
                Icon(icons[index], size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    labels[index],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
        onChanged: (value) {
          if (value != null) onSelected(value);
        },
      );
    }

    return NavigationRail(
      key: const ValueKey('item_editor_section_navigation'),
      selectedIndex: selectedIndex,
      onDestinationSelected: onSelected,
      labelType: NavigationRailLabelType.all,
      backgroundColor: theme.colorScheme.surface,
      destinations: List.generate(
        labels.length,
        (index) => NavigationRailDestination(
          icon: Icon(icons[index]),
          label: Text(labels[index]),
        ),
      ),
    );
  }
}
