import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/suppliers/domain/entities/supplier_entity.dart';
import 'package:flutter/material.dart';

class SupplierCard extends StatelessWidget {
  final SupplierEntity supplier;
  final int invoicesCount;
  final bool canManage;
  final VoidCallback onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onToggleStatus;
  final VoidCallback? onDelete;

  const SupplierCard({
    super.key,
    required this.supplier,
    this.invoicesCount = 0,
    this.canManage = false,
    required this.onTap,
    this.onEdit,
    this.onToggleStatus,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = BkThemeTokens.of(context);
    final l10n = AppLocalizations.of(context)!;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final primaryName = supplier.localizedName(isArabic);
    final secondaryName = supplier.secondaryName(isArabic);

    final statusColor = supplier.isActive
        ? (tokens['success'] ?? theme.colorScheme.primary)
        : theme.colorScheme.outline;

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BkRadius.lg),
        side: BorderSide(color: theme.dividerColor),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(BkRadius.lg),
        child: Padding(
          padding: const EdgeInsetsDirectional.all(BkSpace.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: theme.colorScheme.primaryContainer,
                    foregroundColor: theme.colorScheme.onPrimaryContainer,
                    child: const Icon(Icons.local_shipping_outlined, size: 20),
                  ),
                  const SizedBox(width: BkSpace.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          primaryName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (secondaryName != null)
                          Text(
                            secondaryName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: BkSpace.xs),
                  _StatusChip(
                    label: supplier.isActive
                        ? l10n.supplierStatusActive
                        : l10n.supplierStatusInactive,
                    color: statusColor,
                  ),
                ],
              ),
              const SizedBox(height: BkSpace.sm),
              Wrap(
                spacing: BkSpace.xs,
                runSpacing: BkSpace.xs,
                children: [
                  if (supplier.code != null)
                    _MetaTag(icon: Icons.tag_outlined, label: supplier.code!),
                  _MetaTag(
                    icon: Icons.receipt_long_outlined,
                    label: '$invoicesCount',
                  ),
                ],
              ),
              const SizedBox(height: BkSpace.sm),
              if (supplier.contactPerson != null)
                _InfoRow(
                  icon: Icons.person_outline,
                  text: supplier.contactPerson!,
                ),
              if (supplier.phone != null)
                _InfoRow(icon: Icons.phone_outlined, text: supplier.phone!),
              if (supplier.email != null)
                _InfoRow(icon: Icons.email_outlined, text: supplier.email!),
              if (supplier.taxNumber != null)
                _InfoRow(
                  icon: Icons.badge_outlined,
                  text: '${l10n.supplierTaxNumber}: ${supplier.taxNumber!}',
                ),
              const Spacer(),
              const Divider(height: BkSpace.md),
              Row(
                children: [
                  TextButton.icon(
                    onPressed: onTap,
                    icon: const Icon(Icons.visibility_outlined, size: 16),
                    label: Text(l10n.purchaseViewDetails),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                  const Spacer(),
                  if (canManage) ...[
                    IconButton(
                      tooltip: l10n.supplierEditTitle,
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      visualDensity: VisualDensity.compact,
                      onPressed: onEdit,
                    ),
                    IconButton(
                      tooltip: supplier.isActive
                          ? l10n.supplierDeactivate
                          : l10n.supplierActivate,
                      icon: Icon(
                        supplier.isActive
                            ? Icons.pause_circle_outline
                            : Icons.play_circle_outline,
                        size: 18,
                      ),
                      visualDensity: VisualDensity.compact,
                      onPressed: onToggleStatus,
                    ),
                    IconButton(
                      tooltip: l10n.delete,
                      icon: Icon(
                        Icons.delete_outline,
                        size: 18,
                        color: theme.colorScheme.error,
                      ),
                      visualDensity: VisualDensity.compact,
                      onPressed: onDelete,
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

class _StatusChip extends StatelessWidget {
  final String label;
  final Color color;

  const _StatusChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: BkSpace.sm,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(BkRadius.pill),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _MetaTag extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MetaTag({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: BkSpace.sm,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(BkRadius.sm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 4),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 4),
      child: Row(
        children: [
          Icon(icon, size: 14, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}
