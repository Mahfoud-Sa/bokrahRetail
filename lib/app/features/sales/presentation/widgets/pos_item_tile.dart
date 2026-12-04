import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/core/widgets/widgets.dart';
import 'package:bokrah_retailer/app/features/items/domain/entities/item_entity.dart';
import 'package:flutter/material.dart';

class PosItemTile extends StatelessWidget {
  final ItemEntity item;
  final int quantityInCart;
  final String currencyCode;
  final VoidCallback onTap;

  const PosItemTile({
    super.key,
    required this.item,
    required this.quantityInCart,
    required this.currencyCode,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = BkThemeTokens.of(context);
    final l10n = AppLocalizations.of(context)!;

    final isOutOfStock = item.quantity <= 0;
    final isLowStock = !isOutOfStock && item.quantity <= 5;
    final stockColor = isOutOfStock
        ? tokens['danger']!
        : (isLowStock ? tokens['warning']! : tokens['success']!);
    final stockLabel = isOutOfStock
        ? l10n.warehouseOutOfStock
        : '${item.quantity} ${l10n.posStockLeft}';

    final subtitleParts = <String>[
      if ((item.brand ?? '').trim().isNotEmpty) item.brand!.trim(),
      if ((item.effectiveCompany ?? '').trim().isNotEmpty &&
          item.effectiveCompany!.trim() != item.brand?.trim())
        item.effectiveCompany!.trim(),
    ];

    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(BkRadius.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(BkRadius.md),
        child: Opacity(
          opacity: isOutOfStock ? 0.62 : 1.0,
          child: Container(
            padding: const EdgeInsets.all(BkSpace.md),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(BkRadius.md),
              border: Border.all(
                color: quantityInCart > 0
                    ? theme.colorScheme.primary
                    : theme.dividerColor,
                width: quantityInCart > 0 ? 1.8 : 1.0,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(BkRadius.sm),
                      child: ItemImageView(
                        source: item.effectiveMainImage,
                        width: 48,
                        height: 48,
                        fallback: Container(
                          width: 48,
                          height: 48,
                          color: theme.colorScheme.primary.withValues(
                            alpha: 0.08,
                          ),
                          child: Icon(
                            Icons.inventory_2_outlined,
                            color: theme.colorScheme.primary,
                            size: 22,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: BkSpace.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (subtitleParts.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              subtitleParts.join(' · '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (quantityInCart > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary,
                          borderRadius: BorderRadius.circular(BkRadius.lg),
                        ),
                        child: Text(
                          '×$quantityInCart',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onPrimary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
                const Spacer(),
                const SizedBox(height: BkSpace.sm),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        '${item.sellPrice.toStringAsFixed(2)} $currencyCode',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: BkSpace.xs),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: stockColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(BkRadius.sm),
                      ),
                      child: Text(
                        stockLabel,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: stockColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
