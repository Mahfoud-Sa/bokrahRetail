import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/purchases/domain/entities/purchase_invoice_entity.dart';
import 'package:flutter/material.dart';

class PurchaseInvoiceDetailsDialog extends StatelessWidget {
  final PurchaseInvoiceEntity invoice;

  const PurchaseInvoiceDetailsDialog({super.key, required this.invoice});

  String _formatDate(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$y-$m-$d  $hh:$mm';
  }

  String _statusLabel(AppLocalizations l10n, PurchasePaymentStatus status) {
    switch (status) {
      case PurchasePaymentStatus.paid:
        return l10n.purchaseStatusPaid;
      case PurchasePaymentStatus.unpaid:
        return l10n.purchaseStatusUnpaid;
      case PurchasePaymentStatus.partial:
        return l10n.purchaseStatusPartial;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = BkThemeTokens.of(context);
    final l10n = AppLocalizations.of(context)!;

    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BkRadius.lg),
      ),
      title: Row(
        children: [
          Icon(Icons.inventory_outlined, color: theme.colorScheme.primary),
          const SizedBox(width: BkSpace.sm),
          Expanded(child: Text(l10n.purchaseDetailsTitle)),
        ],
      ),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _DetailRow(
                label: l10n.purchaseInvoiceNumberLabel,
                value: invoice.invoiceNumber,
                boldValue: true,
              ),
              if ((invoice.supplierInvoiceNumber ?? '').isNotEmpty)
                _DetailRow(
                  label: l10n.purchaseSupplierInvoiceNumber,
                  value: invoice.supplierInvoiceNumber!,
                ),
              _DetailRow(
                label: l10n.purchaseSupplierName,
                value: invoice.supplierName,
                boldValue: true,
              ),
              if ((invoice.supplierPhone ?? '').isNotEmpty)
                _DetailRow(
                  label: l10n.purchaseSupplierPhone,
                  value: invoice.supplierPhone!,
                ),
              _DetailRow(
                label: l10n.purchaseTargetWarehouse,
                value: invoice.warehouseName,
              ),
              _DetailRow(
                label: l10n.posReceiptDate,
                value: _formatDate(invoice.createdAt),
              ),
              _DetailRow(
                label: l10n.purchasePaymentStatus,
                value: _statusLabel(l10n, invoice.paymentStatus),
              ),
              const Divider(),

              ...invoice.items.map(
                (line) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              line.itemName,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              '${line.quantity}${line.unitDisplayLabel.isNotEmpty ? ' ${line.unitDisplayLabel}' : ''} × ${line.unitCost.toStringAsFixed(2)} ${invoice.currencyCode}'
                              '${line.unitSnapshot != null && line.unitSnapshot!.appliedConversionFactor != 1.0 ? '  (= ${line.effectiveBaseQuantityInt})' : ''}'
                              '${line.updatedSellPrice != null && line.updatedSellPrice! > 0 ? '  •  ${l10n.purchaseSellPriceLabel}: ${line.updatedSellPrice!.toStringAsFixed(2)}' : ''}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${line.lineTotal.toStringAsFixed(2)} ${invoice.currencyCode}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Divider(),

              _DetailRow(
                label: l10n.posSubtotal,
                value:
                    '${invoice.subtotal.toStringAsFixed(2)} ${invoice.currencyCode}',
              ),
              if (invoice.discount > 0)
                _DetailRow(
                  label: l10n.posDiscount,
                  value:
                      '-${invoice.discount.toStringAsFixed(2)} ${invoice.currencyCode}',
                  valueColor: tokens['success']!,
                ),
              if (invoice.taxAmount > 0)
                _DetailRow(
                  label:
                      '${l10n.posTax} (${invoice.taxRate.toStringAsFixed(invoice.taxRate % 1 == 0 ? 0 : 1)}%)',
                  value:
                      '${invoice.taxAmount.toStringAsFixed(2)} ${invoice.currencyCode}',
                ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    l10n.posGrandTotal,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '${invoice.total.toStringAsFixed(2)} ${invoice.currencyCode}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              if ((invoice.notes ?? '').isNotEmpty) ...[
                const Divider(),
                Text(
                  invoice.notes!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.close),
        ),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final bool boldValue;
  final Color? valueColor;

  const _DetailRow({
    required this.label,
    required this.value,
    this.boldValue = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: BkSpace.sm),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: boldValue ? FontWeight.bold : FontWeight.w500,
                color: valueColor ?? theme.colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
