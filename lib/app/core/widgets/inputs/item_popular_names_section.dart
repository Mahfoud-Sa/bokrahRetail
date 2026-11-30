import 'package:flutter/material.dart';

import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/core/widgets/inputs/app_form_text_field.dart';

/// Reusable input section allowing users to add and remove multiple
/// popular / public names (aliases) for an item.
class ItemPopularNamesSection extends StatefulWidget {
  final List<String> popularNames;
  final ValueChanged<List<String>> onPopularNamesChanged;

  const ItemPopularNamesSection({
    super.key,
    required this.popularNames,
    required this.onPopularNamesChanged,
  });

  @override
  State<ItemPopularNamesSection> createState() =>
      _ItemPopularNamesSectionState();
}

class _ItemPopularNamesSectionState extends State<ItemPopularNamesSection> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _addPopularName() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    final alreadyExists = widget.popularNames.any(
      (existing) => existing.trim().toLowerCase() == text.toLowerCase(),
    );
    if (!alreadyExists) {
      widget.onPopularNamesChanged([...widget.popularNames, text]);
    }
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _addPopularName(),
                decoration: buildAppInputDecoration(
                  label: l10n?.itemPopularNamesAddLabel ?? 'أضف اسماً شعبياً',
                  icon: Icons.label_outline,
                  hintText:
                      l10n?.itemPopularNamesAddHint ??
                      'مثال: شاحن أصلي، وصلة تايب سي، كابل سريع',
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              height: 52,
              child: FilledButton.tonalIcon(
                onPressed: _addPopularName,
                icon: const Icon(Icons.add, size: 18),
                label: Text(l10n?.itemPopularNamesAddButton ?? 'إضافة'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (widget.popularNames.isEmpty)
          Text(
            l10n?.itemPopularNamesEmpty ?? 'لا توجد أسماء شعبية مضافة بعد',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          )
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: widget.popularNames.map((popularName) {
              return Chip(
                avatar: Icon(
                  Icons.label_outline,
                  size: 16,
                  color: theme.colorScheme.primary,
                ),
                label: Text(popularName, style: const TextStyle(fontSize: 12)),
                deleteIcon: const Icon(Icons.close, size: 16),
                onDeleted: () {
                  final updated = List<String>.from(widget.popularNames)
                    ..remove(popularName);
                  widget.onPopularNamesChanged(updated);
                },
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
              );
            }).toList(),
          ),
      ],
    );
  }
}
