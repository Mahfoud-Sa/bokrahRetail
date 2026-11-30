import 'package:flutter/material.dart';

import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/core/widgets/inputs/app_form_text_field.dart';

/// A preset retail color option with Arabic/English labels and a visual swatch.
class ItemColorPreset {
  final String labelAr;
  final String labelEn;
  final Color swatch;

  const ItemColorPreset({
    required this.labelAr,
    required this.labelEn,
    required this.swatch,
  });

  String labelForLocale(bool isArabic) => isArabic ? labelAr : labelEn;
}

/// Common retail product colors available for one-tap selection.
const List<ItemColorPreset> kItemColorPresets = [
  ItemColorPreset(labelAr: 'أسود', labelEn: 'Black', swatch: Color(0xFF1F2937)),
  ItemColorPreset(labelAr: 'أبيض', labelEn: 'White', swatch: Color(0xFFFFFFFF)),
  ItemColorPreset(labelAr: 'رمادي', labelEn: 'Gray', swatch: Color(0xFF9CA3AF)),
  ItemColorPreset(labelAr: 'فضي', labelEn: 'Silver', swatch: Color(0xFFD1D5DB)),
  ItemColorPreset(labelAr: 'أحمر', labelEn: 'Red', swatch: Color(0xFFDC2626)),
  ItemColorPreset(labelAr: 'أزرق', labelEn: 'Blue', swatch: Color(0xFF2563EB)),
  ItemColorPreset(labelAr: 'أخضر', labelEn: 'Green', swatch: Color(0xFF16A34A)),
  ItemColorPreset(
    labelAr: 'أصفر',
    labelEn: 'Yellow',
    swatch: Color(0xFFEAB308),
  ),
  ItemColorPreset(
    labelAr: 'برتقالي',
    labelEn: 'Orange',
    swatch: Color(0xFFEA580C),
  ),
  ItemColorPreset(labelAr: 'بني', labelEn: 'Brown', swatch: Color(0xFF78350F)),
  ItemColorPreset(labelAr: 'ذهبي', labelEn: 'Gold', swatch: Color(0xFFD97706)),
  ItemColorPreset(labelAr: 'وردي', labelEn: 'Pink', swatch: Color(0xFFEC4899)),
  ItemColorPreset(
    labelAr: 'بنفسجي',
    labelEn: 'Purple',
    swatch: Color(0xFF7C3AED),
  ),
];

/// Resolves a visual [Color] swatch for a stored color name (AR/EN or `#RRGGBB`).
/// Returns `null` when the name is a custom color without a known swatch.
Color? resolveItemColorSwatch(String rawName) {
  final normalized = rawName.trim().toLowerCase();
  if (normalized.isEmpty) return null;

  for (final preset in kItemColorPresets) {
    if (preset.labelAr == rawName.trim() ||
        preset.labelEn.toLowerCase() == normalized) {
      return preset.swatch;
    }
  }

  // Support optional hex strings like #FF5500 or FF5500
  final hex = normalized.startsWith('#') ? normalized.substring(1) : normalized;
  if (hex.length == 6 && RegExp(r'^[0-9a-f]{6}$').hasMatch(hex)) {
    final parsed = int.tryParse('FF$hex', radix: 16);
    if (parsed != null) return Color(parsed);
  }
  return null;
}

/// Small circular color swatch dot used across item cards, details, and forms.
class ItemColorDot extends StatelessWidget {
  final Color? color;
  final double size;

  const ItemColorDot({super.key, this.color, this.size = 12});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (color == null) {
      return Icon(
        Icons.palette_outlined,
        size: size + 2,
        color: theme.colorScheme.primary,
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.6),
          width: 1,
        ),
      ),
    );
  }
}

/// Reusable multi-color input section for adding/removing multiple item colors.
/// Supports both one-tap common color presets and custom color names.
class ItemColorsSection extends StatefulWidget {
  final List<String> colors;
  final ValueChanged<List<String>> onColorsChanged;

  const ItemColorsSection({
    super.key,
    required this.colors,
    required this.onColorsChanged,
  });

  @override
  State<ItemColorsSection> createState() => _ItemColorsSectionState();
}

class _ItemColorsSectionState extends State<ItemColorsSection> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool _containsColor(String candidate) {
    final normalized = candidate.trim().toLowerCase();
    return widget.colors.any((c) => c.trim().toLowerCase() == normalized);
  }

  bool _isPresetSelected(ItemColorPreset preset) {
    return _containsColor(preset.labelAr) || _containsColor(preset.labelEn);
  }

  void _addCustomColor() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    if (!_containsColor(text)) {
      widget.onColorsChanged([...widget.colors, text]);
    }
    _controller.clear();
  }

  void _togglePreset(ItemColorPreset preset, bool isArabic) {
    if (_isPresetSelected(preset)) {
      final updated = widget.colors
          .where(
            (c) =>
                c.trim().toLowerCase() != preset.labelAr.toLowerCase() &&
                c.trim().toLowerCase() != preset.labelEn.toLowerCase(),
          )
          .toList();
      widget.onColorsChanged(updated);
    } else {
      widget.onColorsChanged([
        ...widget.colors,
        preset.labelForLocale(isArabic),
      ]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final isArabic =
        (l10n?.localeName ?? Localizations.maybeLocaleOf(context)?.languageCode)
            ?.startsWith('en') !=
        true;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Custom color input row
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _addCustomColor(),
                decoration: buildAppInputDecoration(
                  label: l10n?.itemColorsAddLabel ?? 'أضف لوناً جديداً',
                  icon: Icons.palette_outlined,
                  hintText:
                      l10n?.itemColorsAddHint ?? 'مثال: أسود، فضي، أزرق داكن',
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              height: 52,
              child: FilledButton.tonalIcon(
                onPressed: _addCustomColor,
                icon: const Icon(Icons.add, size: 18),
                label: Text(l10n?.itemColorsAddButton ?? 'إضافة'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Quick-pick preset colors
        Text(
          l10n?.itemColorsPresetsLabel ?? 'ألوان شائعة:',
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: kItemColorPresets.map((preset) {
            final selected = _isPresetSelected(preset);
            return FilterChip(
              selected: selected,
              showCheckmark: false,
              avatar: ItemColorDot(color: preset.swatch, size: 14),
              label: Text(
                preset.labelForLocale(isArabic),
                style: const TextStyle(fontSize: 12),
              ),
              onSelected: (_) => _togglePreset(preset, isArabic),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),

        // Selected colors list
        if (widget.colors.isEmpty)
          Text(
            l10n?.itemColorsEmpty ?? 'لا توجد ألوان مضافة بعد',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          )
        else ...[
          Text(
            l10n?.itemColorsSelectedLabel ?? 'الألوان المختارة:',
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: widget.colors.map((colorName) {
              return Chip(
                avatar: ItemColorDot(
                  color: resolveItemColorSwatch(colorName),
                  size: 14,
                ),
                label: Text(colorName, style: const TextStyle(fontSize: 12)),
                deleteIcon: const Icon(Icons.close, size: 16),
                onDeleted: () {
                  final updated = List<String>.from(widget.colors)
                    ..remove(colorName);
                  widget.onColorsChanged(updated);
                },
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
              );
            }).toList(),
          ),
        ],
      ],
    );
  }
}
