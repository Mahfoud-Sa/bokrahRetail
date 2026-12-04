import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/sales/domain/entities/sale_entity.dart';
import 'package:bokrah_retailer/app/features/store/data/models/store_entity.dart';
import 'package:flutter/material.dart';

class SaleReceiptDialog extends StatelessWidget {
  final SaleEntity sale;
  final StoreEntity? store;
  final bool showNewSaleAction;

  const SaleReceiptDialog({
    super.key,
    required this.sale,
    this.store,
    this.showNewSaleAction = false,
  });

  String _formatTimestamp(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$y-$m-$d  $hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = BkThemeTokens.of(context);
    final l10n = AppLocalizations.of(context)!;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    final primaryStoreName = store != null
        ? (isArabic
              ? (store!.nameAr.isNotEmpty ? store!.nameAr : store!.nameEn)
              : (store!.nameEn.isNotEmpty ? store!.nameEn : store!.nameAr))
        : '';

    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BkRadius.lg),
      ),
      titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      title: Row(
        children: [
          Icon(Icons.receipt_long_outlined, color: theme.colorScheme.primary),
          const SizedBox(width: BkSpace.sm),
          Expanded(
            child: Text(
              l10n.posReceiptTitle,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (primaryStoreName.isNotEmpty) ...[
                Text(
                  primaryStoreName,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (store!.taxNumber.trim().isNotEmpty)
                  Text(
                    '${l10n.posReceiptTaxNumber}: ${store!.taxNumber}',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                if (store!.commercialRegistration.trim().isNotEmpty)
                  Text(
                    '${l10n.posReceiptCrNumber}: ${store!.commercialRegistration}',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                const SizedBox(height: BkSpace.sm),
              ],
              const Divider(),
              _ReceiptMetaRow(
                label: l10n.posReceiptNumber,
                value: sale.receiptNumber,
                boldValue: true,
              ),
              _ReceiptMetaRow(
                label: l10n.posReceiptDate,
                value: _formatTimestamp(sale.createdAt),
              ),
              if ((sale.cashierName ?? '').isNotEmpty)
                _ReceiptMetaRow(
                  label: l10n.posReceiptCashier,
                  value: sale.cashierName!,
                ),
              if ((sale.customerName ?? '').isNotEmpty)
                _ReceiptMetaRow(
                  label: l10n.posReceiptCustomer,
                  value: sale.customerName!,
                ),
              const Divider(),

              // Line Items
              ...sale.items.map(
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
                              '${line.quantity} × ${line.unitPrice.toStringAsFixed(2)} ${sale.currencyCode}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${line.lineTotal.toStringAsFixed(2)} ${sale.currencyCode}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Divider(),

              // Totals
              _ReceiptMetaRow(
                label: l10n.posSubtotal,
                value:
                    '${sale.subtotal.toStringAsFixed(2)} ${sale.currencyCode}',
              ),
              if (sale.discount > 0)
                _ReceiptMetaRow(
                  label: l10n.posDiscount,
                  value:
                      '-${sale.discount.toStringAsFixed(2)} ${sale.currencyCode}',
                  valueColor: tokens['success']!,
                ),
              if (sale.taxAmount > 0)
                _ReceiptMetaRow(
                  label:
                      '${l10n.posTax} (${sale.taxRate.toStringAsFixed(sale.taxRate % 1 == 0 ? 0 : 1)}%)',
                  value:
                      '${sale.taxAmount.toStringAsFixed(2)} ${sale.currencyCode}',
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
                    '${sale.total.toStringAsFixed(2)} ${sale.currencyCode}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const Divider(),

              // Payment Info
              _ReceiptMetaRow(
                label: l10n.posPaymentMethod,
                value: l10n.posPaymentCash,
              ),
              _ReceiptMetaRow(
                label: l10n.posAmountReceived,
                value:
                    '${sale.amountReceived.toStringAsFixed(2)} ${sale.currencyCode}',
              ),
              _ReceiptMetaRow(
                label: l10n.posChangeDue,
                value:
                    '${sale.changeDue.toStringAsFixed(2)} ${sale.currencyCode}',
                boldValue: true,
              ),

              if ((sale.notes ?? '').isNotEmpty) ...[
                const Divider(),
                Text(
                  sale.notes!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],

              if (store != null &&
                  store!.receiptFooterNote.trim().isNotEmpty) ...[
                const Divider(),
                Text(
                  store!.receiptFooterNote,
                  textAlign: TextAlign.center,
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
          child: Text(showNewSaleAction ? l10n.posReceiptNewSale : l10n.close),
        ),
      ],
    );
  }
}

class _ReceiptMetaRow extends StatelessWidget {
  final String label;
  final String value;
  final bool boldValue;
  final Color? valueColor;

  const _ReceiptMetaRow({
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
