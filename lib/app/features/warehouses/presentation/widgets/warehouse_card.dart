import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/warehouses/domain/entities/warehouse_entity.dart';
import 'package:flutter/material.dart';

/// Displays a single defined warehouse with its type, status, contact details,
/// and admin management actions.
class WarehouseCard extends StatelessWidget {
  final WarehouseEntity warehouse;
  final bool canManage;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onSetDefault;

  const WarehouseCard({
    super.key,
    required this.warehouse,
    this.canManage = true,
    this.onTap,
    this.onEdit,
    this.onDelete,
    this.onSetDefault,
  });

  String _typeLabel(AppLocalizations l10n, WarehouseType type) {
    return switch (type) {
      WarehouseType.main => l10n.warehouseTypeMain,
      WarehouseType.branch => l10n.warehouseTypeBranch,
      WarehouseType.pos => l10n.warehouseTypePos,
      WarehouseType.storage => l10n.warehouseTypeStorage,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = BkThemeTokens.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      elevation: BkElevation.flat,
      margin: const EdgeInsetsDirectional.only(bottom: BkSpace.sm),
      color: tokens['surface']!,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BkRadius.lg),
        side: BorderSide(
          color: warehouse.isDefault
              ? colorScheme.primary.withValues(alpha: 0.45)
              : tokens['border']!,
          width: warehouse.isDefault ? 1.5 : BkBorderWidth.hairline,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(BkRadius.lg),
        splashFactory: InkRipple.splashFactory,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(BkSpace.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: tokens['surfaceAlt']!,
                      borderRadius: BorderRadius.circular(BkRadius.md),
                    ),
                    child: Icon(
                      Icons.warehouse_outlined,
                      size: BkIconSize.medium,
                      color: warehouse.isActive
                          ? colorScheme.primary
                          : tokens['muted']!,
                    ),
                  ),
                  const SizedBox(width: BkSpace.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: BkSpace.sm,
                          runSpacing: BkSpace.xs,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              warehouse.name,
                              style: TextStyle(
                                fontSize: BkFontSize.body,
                                fontWeight: FontWeight.w700,
                                color: tokens['text']!,
                              ),
                            ),
                            if (warehouse.code.isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: BkSpace.sm,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: tokens['surfaceAlt']!,
                                  borderRadius: BorderRadius.circular(
                                    BkRadius.sm,
                                  ),
                                ),
                                child: Text(
                                  warehouse.code,
                                  style: TextStyle(
                                    fontSize: BkFontSize.caption,
                                    fontWeight: FontWeight.w600,
                                    color: tokens['muted']!,
                                  ),
                                ),
                              ),
                            BkBadge(
                              label: _typeLabel(l10n, warehouse.type),
                              tone: BkTone.info,
                            ),
                            if (warehouse.isDefault)
                              BkBadge(
                                label: l10n.warehouseDefaultBadge,
                                tone: BkTone.warning,
                              ),
                            BkBadge(
                              label: warehouse.isActive
                                  ? l10n.warehouseActiveStatus
                                  : l10n.warehouseInactiveStatus,
                              tone: warehouse.isActive
                                  ? BkTone.success
                                  : BkTone.neutral,
                            ),
                          ],
                        ),
                        if (warehouse.address.isNotEmpty ||
                            warehouse.managerName.isNotEmpty ||
                            warehouse.phone.isNotEmpty) ...[
                          const SizedBox(height: BkSpace.sm),
                          Wrap(
                            spacing: BkSpace.lg,
                            runSpacing: BkSpace.xs,
                            children: [
                              if (warehouse.managerName.isNotEmpty)
                                _MetaItem(
                                  icon: Icons.person_outline,
                                  text: warehouse.managerName,
                                  color: tokens['muted']!,
                                ),
                              if (warehouse.phone.isNotEmpty)
                                _MetaItem(
                                  icon: Icons.phone_outlined,
                                  text: warehouse.phone,
                                  color: tokens['muted']!,
                                ),
                              if (warehouse.address.isNotEmpty)
                                _MetaItem(
                                  icon: Icons.location_on_outlined,
                                  text: warehouse.address,
                                  color: tokens['muted']!,
                                ),
                            ],
                          ),
                        ],
                        if (warehouse.notes.isNotEmpty) ...[
                          const SizedBox(height: BkSpace.xs),
                          Text(
                            warehouse.notes,
                            style: TextStyle(
                              fontSize: BkFontSize.caption,
                              color: tokens['muted']!,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (canManage) ...[
                    const SizedBox(width: BkSpace.sm),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (!warehouse.isDefault && onSetDefault != null)
                          IconButton(
                            tooltip: l10n.setAsDefaultWarehouse,
                            icon: Icon(
                              Icons.star_outline_rounded,
                              size: BkIconSize.medium,
                              color: tokens['warning']!,
                            ),
                            onPressed: onSetDefault,
                          ),
                        if (onEdit != null)
                          IconButton(
                            tooltip: l10n.editWarehouse,
                            icon: Icon(
                              Icons.edit_outlined,
                              size: BkIconSize.medium,
                              color: colorScheme.primary,
                            ),
                            onPressed: onEdit,
                          ),
                        if (onDelete != null)
                          IconButton(
                            tooltip: l10n.deleteWarehouse,
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              size: BkIconSize.medium,
                              color: tokens['danger']!,
                            ),
                            onPressed: onDelete,
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;

  const _MetaItem({
    required this.icon,
    required this.text,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: BkIconSize.small - 1, color: color),
        const SizedBox(width: BkSpace.xs),
        Flexible(
          child: Text(
            text,
            style: TextStyle(fontSize: BkFontSize.caption, color: color),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
