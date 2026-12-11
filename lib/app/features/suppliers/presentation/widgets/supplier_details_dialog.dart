import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/purchases/domain/entities/purchase_invoice_entity.dart';
import 'package:bokrah_retailer/app/features/purchases/presentation/widgets/purchase_invoice_details_dialog.dart';
import 'package:bokrah_retailer/app/features/suppliers/domain/entities/supplier_entity.dart';
import 'package:flutter/material.dart';

class SupplierDetailsDialog extends StatelessWidget {
  final SupplierEntity supplier;
  final List<PurchaseInvoiceEntity> invoices;
  final bool canManage;
  final VoidCallback? onEdit;
  final VoidCallback? onToggleStatus;
  final VoidCallback? onDelete;

  const SupplierDetailsDialog({
    super.key,
    required this.supplier,
    this.invoices = const [],
    this.canManage = false,
    this.onEdit,
    this.onToggleStatus,
    this.onDelete,
  });

  String _invoiceStatusLabel(
    AppLocalizations l10n,
    PurchasePaymentStatus status,
  ) {
    switch (status) {
      case PurchasePaymentStatus.paid:
        return l10n.purchaseStatusPaid;
      case PurchasePaymentStatus.unpaid:
        return l10n.purchaseStatusUnpaid;
      case PurchasePaymentStatus.partial:
        return l10n.purchaseStatusPartial;
    }
  }

  String _formatDate(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = BkThemeTokens.of(context);
    final l10n = AppLocalizations.of(context)!;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final primaryName = supplier.localizedName(isArabic);
    final secondaryName = supplier.secondaryName(isArabic);

    final totalPurchases = invoices.fold<double>(
      0,
      (sum, inv) => sum + inv.total,
    );
    final unpaidCount = invoices
        .where((inv) => inv.paymentStatus != PurchasePaymentStatus.paid)
        .length;

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BkRadius.lg),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720, maxHeight: 760),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                BkSpace.lg,
                BkSpace.md,
                BkSpace.md,
                BkSpace.sm,
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: theme.colorScheme.primaryContainer,
                    foregroundColor: theme.colorScheme.onPrimaryContainer,
                    child: const Icon(Icons.local_shipping_outlined),
                  ),
                  const SizedBox(width: BkSpace.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          primaryName,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (secondaryName != null)
                          Text(
                            secondaryName,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Chip(
                    label: Text(
                      supplier.isActive
                          ? l10n.supplierStatusActive
                          : l10n.supplierStatusInactive,
                    ),
                    backgroundColor: supplier.isActive
                        ? (tokens['success'] ?? theme.colorScheme.primary)
                              .withValues(alpha: 0.14)
                        : theme.colorScheme.surfaceContainerHighest,
                    side: BorderSide.none,
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                    tooltip: l10n.close,
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsetsDirectional.all(BkSpace.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Profile details grid
                    Wrap(
                      spacing: BkSpace.md,
                      runSpacing: BkSpace.sm,
                      children: [
                        if (supplier.code != null)
                          _DetailTile(
                            icon: Icons.tag_outlined,
                            label: l10n.supplierCode,
                            value: supplier.code!,
                          ),
                        if (supplier.contactPerson != null)
                          _DetailTile(
                            icon: Icons.person_outline,
                            label: l10n.supplierContactPerson,
                            value: supplier.contactPerson!,
                          ),
                        if (supplier.phone != null)
                          _DetailTile(
                            icon: Icons.phone_outlined,
                            label: l10n.supplierPhone,
                            value: supplier.phone!,
                          ),
                        if (supplier.email != null)
                          _DetailTile(
                            icon: Icons.email_outlined,
                            label: l10n.supplierEmail,
                            value: supplier.email!,
                          ),
                        if (supplier.taxNumber != null)
                          _DetailTile(
                            icon: Icons.badge_outlined,
                            label: l10n.supplierTaxNumber,
                            value: supplier.taxNumber!,
                          ),
                        if (supplier.commercialRegistration != null)
                          _DetailTile(
                            icon: Icons.assignment_outlined,
                            label: l10n.supplierCommercialReg,
                            value: supplier.commercialRegistration!,
                          ),
                        if (supplier.address != null)
                          _DetailTile(
                            icon: Icons.location_on_outlined,
                            label: l10n.supplierAddress,
                            value: supplier.address!,
                          ),
                      ],
                    ),
                    if (supplier.notes != null) ...[
                      const SizedBox(height: BkSpace.md),
                      Container(
                        padding: const EdgeInsetsDirectional.all(BkSpace.sm),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHighest
                              .withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(BkRadius.sm),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.notes_outlined,
                              size: 16,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: BkSpace.sm),
                            Expanded(
                              child: Text(
                                supplier.notes!,
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: BkSpace.lg),
                    // Purchase history summary
                    Text(
                      l10n.supplierPurchaseHistoryTitle,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: BkSpace.sm),
                    Row(
                      children: [
                        Expanded(
                          child: _SummaryBox(
                            label: l10n.purchaseTotalInvoices,
                            value: '${invoices.length}',
                          ),
                        ),
                        const SizedBox(width: BkSpace.sm),
                        Expanded(
                          child: _SummaryBox(
                            label: l10n.supplierTotalPurchases,
                            value: totalPurchases.toStringAsFixed(2),
                          ),
                        ),
                        const SizedBox(width: BkSpace.sm),
                        Expanded(
                          child: _SummaryBox(
                            label: l10n.supplierUnpaidInvoices,
                            value: '$unpaidCount',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: BkSpace.md),
                    if (invoices.isEmpty)
                      Container(
                        padding: const EdgeInsetsDirectional.all(BkSpace.md),
                        decoration: BoxDecoration(
                          border: Border.all(color: theme.dividerColor),
                          borderRadius: BorderRadius.circular(BkRadius.md),
                        ),
                        child: Text(
                          l10n.supplierNoPurchaseHistory,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: invoices.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: BkSpace.xs),
                        itemBuilder: (context, index) {
                          final invoice = invoices[index];
                          return ListTile(
                            dense: true,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(BkRadius.sm),
                              side: BorderSide(color: theme.dividerColor),
                            ),
                            leading: const Icon(Icons.receipt_long_outlined),
                            title: Text(
                              invoice.invoiceNumber,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              '${_formatDate(invoice.createdAt)} · ${invoice.warehouseName} · ${_invoiceStatusLabel(l10n, invoice.paymentStatus)}',
                            ),
                            trailing: Text(
                              '${invoice.total.toStringAsFixed(2)} ${invoice.currencyCode}',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            onTap: () {
                              showDialog<void>(
                                context: context,
                                builder: (_) => PurchaseInvoiceDetailsDialog(
                                  invoice: invoice,
                                ),
                              );
                            },
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: BkSpace.lg,
                vertical: BkSpace.md,
              ),
              child: Wrap(
                spacing: BkSpace.sm,
                runSpacing: BkSpace.sm,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (canManage)
                    Wrap(
                      spacing: BkSpace.xs,
                      runSpacing: BkSpace.xs,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () {
                            Navigator.of(context).pop();
                            onEdit?.call();
                          },
                          icon: const Icon(Icons.edit_outlined, size: 16),
                          label: Text(l10n.supplierEditTitle),
                        ),
                        TextButton.icon(
                          onPressed: () {
                            Navigator.of(context).pop();
                            onToggleStatus?.call();
                          },
                          icon: Icon(
                            supplier.isActive
                                ? Icons.pause_circle_outline
                                : Icons.play_circle_outline,
                            size: 16,
                          ),
                          label: Text(
                            supplier.isActive
                                ? l10n.supplierDeactivate
                                : l10n.supplierActivate,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () {
                            Navigator.of(context).pop();
                            onDelete?.call();
                          },
                          style: TextButton.styleFrom(
                            foregroundColor: theme.colorScheme.error,
                          ),
                          icon: const Icon(Icons.delete_outline, size: 16),
                          label: Text(l10n.delete),
                        ),
                      ],
                    ),
                  FilledButton(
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

class _DetailTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 200,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                Text(
                  value,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryBox extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryBox({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsetsDirectional.all(BkSpace.sm),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(
          alpha: 0.45,
        ),
        borderRadius: BorderRadius.circular(BkRadius.sm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
