import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/currencies/domain/entities/currency_entity.dart';
import 'package:bokrah_retailer/app/features/currencies/domain/usecases/currency_converter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Reusable sticky invoice summary and action bar pinned to the bottom of
/// invoice creation screens (Purchase Invoices, Sales Invoices, Returns, etc.).
class InvoiceStickyFooter extends StatelessWidget {
  final double subtotal;
  final double discount;
  final double taxAmount;
  final double total;
  final TextEditingController discountController;
  final bool applyTax;
  final double taxRate;
  final String currencyCode;
  final List<CurrencyEntity> currencies;
  final bool isSaving;
  final bool canSave;
  final bool showTax;
  final String? saveLabel;
  final String shortcutBadge;
  final ValueChanged<bool> onApplyTaxChanged;
  final VoidCallback onDiscountChanged;
  final VoidCallback onSave;

  const InvoiceStickyFooter({
    super.key,
    required this.subtotal,
    required this.discount,
    required this.taxAmount,
    required this.total,
    required this.discountController,
    required this.applyTax,
    required this.taxRate,
    required this.currencyCode,
    required this.currencies,
    required this.isSaving,
    required this.canSave,
    required this.onApplyTaxChanged,
    required this.onDiscountChanged,
    required this.onSave,
    this.showTax = true,
    this.saveLabel,
    this.shortcutBadge = 'Ctrl+S',
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = BkThemeTokens.of(context);
    final l10n = AppLocalizations.of(context)!;

    final primaryCurrency = CurrencyConverter.resolvePrimary(currencies);
    final showEquivalent =
        primaryCurrency.code.toUpperCase() != currencyCode.toUpperCase() &&
        total > 0;
    final equivalentAmount = showEquivalent
        ? CurrencyConverter.convertByCode(
            amount: total,
            fromCode: currencyCode,
            toCode: primaryCurrency.code,
            currencies: currencies,
          )
        : 0.0;

    final formattedTaxRate = taxRate.toStringAsFixed(taxRate % 1 == 0 ? 0 : 1);

    return Material(
      elevation: 8,
      color: theme.colorScheme.surface,
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: theme.dividerColor, width: 1.2),
          ),
        ),
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: BkSpace.md,
          vertical: BkSpace.sm + 2,
        ),
        child: SafeArea(
          top: false,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: BkSpace.md,
            runSpacing: BkSpace.sm,
            children: [
              // Start cluster: Subtotal, Discount, Tax
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: BkSpace.md,
                runSpacing: BkSpace.sm,
                children: [
                  _InvoiceMetricItem(
                    label: l10n.posSubtotal,
                    value: '${subtotal.toStringAsFixed(2)} $currencyCode',
                  ),
                  SizedBox(
                    width: 150,
                    child: TextField(
                      controller: discountController,
                      enabled: !isSaving,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'^\d*\.?\d{0,2}'),
                        ),
                      ],
                      decoration: InputDecoration(
                        isDense: true,
                        labelText: l10n.posDiscount,
                        suffixText: currencyCode,
                        contentPadding: const EdgeInsetsDirectional.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(BkRadius.sm),
                        ),
                      ),
                      onChanged: (_) => onDiscountChanged(),
                    ),
                  ),
                  if (showTax)
                    FilterChip(
                      selected: applyTax,
                      onSelected: isSaving ? null : onApplyTaxChanged,
                      label: Text(
                        applyTax && taxAmount > 0
                            ? '${l10n.posTax} ($formattedTaxRate%): ${taxAmount.toStringAsFixed(2)}'
                            : '${l10n.purchaseApplyTax} ($formattedTaxRate%)',
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  if (discount > 0)
                    _InvoiceMetricItem(
                      label: l10n.posDiscount,
                      value: '-${discount.toStringAsFixed(2)} $currencyCode',
                      valueColor: tokens['success'],
                    ),
                ],
              ),

              // End cluster: Grand Total + Save button
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        l10n.posGrandTotal,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        '${total.toStringAsFixed(2)} $currencyCode',
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (showEquivalent)
                        Text(
                          '${l10n.currencyEquivalentLabel}: ${equivalentAmount.toStringAsFixed(primaryCurrency.decimalDigits)} ${primaryCurrency.code}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: BkSpace.md),
                  FilledButton.icon(
                    onPressed: (isSaving || !canSave) ? null : onSave,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: 20,
                        vertical: 14,
                      ),
                    ),
                    icon: isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(saveLabel ?? l10n.purchaseSaveInvoice),
                        if (shortcutBadge.isNotEmpty) ...[
                          const SizedBox(width: BkSpace.xs),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.onPrimary.withValues(
                                alpha: 0.18,
                              ),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              shortcutBadge,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InvoiceMetricItem extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _InvoiceMetricItem({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        Text(
          value,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}
