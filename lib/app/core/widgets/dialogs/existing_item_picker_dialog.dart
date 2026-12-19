import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:flutter/material.dart';

import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/items/domain/entities/item_entity.dart';

/// Searchable picker dialog that lets the user choose an existing catalog
/// [ItemEntity] to clone/import into the Add Item form.
class ExistingItemPickerDialog extends StatefulWidget {
  final List<ItemEntity> items;

  const ExistingItemPickerDialog({super.key, required this.items});

  static Future<ItemEntity?> show(
    BuildContext context, {
    required List<ItemEntity> items,
  }) {
    return showDialog<ItemEntity>(
      context: context,
      builder: (_) => ExistingItemPickerDialog(items: items),
    );
  }

  @override
  State<ExistingItemPickerDialog> createState() =>
      _ExistingItemPickerDialogState();
}

class _ExistingItemPickerDialogState extends State<ExistingItemPickerDialog> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<ItemEntity> get _filtered {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return widget.items;
    return widget.items
        .where((item) {
          return item.name.toLowerCase().contains(q) ||
              (item.effectiveSubname?.toLowerCase().contains(q) ?? false) ||
              (item.brand?.toLowerCase().contains(q) ?? false) ||
              item.barcodes.any((b) => b.toLowerCase().contains(q));
        })
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final filtered = _filtered;

    return AlertDialog(
      key: const ValueKey('existing_item_picker_dialog'),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BkRadius.lg),
      ),
      title: Row(
        children: [
          Icon(Icons.copy_all_outlined, color: colors.primary),
          const SizedBox(width: BkSpace.sm),
          Expanded(child: Text(l10n.itemImportExistingTitle)),
        ],
      ),
      content: SizedBox(
        width: 540,
        height: 400,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              key: const ValueKey('existing_item_picker_search'),
              controller: _searchController,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: l10n.itemImportExistingSearchHint,
                prefixIcon: const Icon(Icons.search, size: 20),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(BkRadius.md),
                ),
                isDense: true,
              ),
            ),
            const SizedBox(height: BkSpace.sm),
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Text(
                        l10n.itemImportExistingEmpty,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    )
                  : ListView.separated(
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (ctx, index) {
                        final item = filtered[index];
                        final details = <String>[
                          if (item.effectiveSubname != null &&
                              item.effectiveSubname!.isNotEmpty)
                            item.effectiveSubname!,
                          if (item.brand != null && item.brand!.isNotEmpty)
                            item.brand!,
                          item.baseUnitName,
                        ].join(' • ');

                        return ListTile(
                          leading: Icon(
                            Icons.inventory_2_outlined,
                            color: colors.primary,
                          ),
                          title: Text(
                            item.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: details.isNotEmpty
                              ? Text(
                                  details,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                )
                              : null,
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => Navigator.of(context).pop(item),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
      ],
    );
  }
}
