import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/sales/domain/entities/cart_item_entity.dart';
import 'package:bokrah_retailer/app/features/sales/domain/usecases/pos_calculator.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class PosCartPanel extends StatefulWidget {
  final List<CartItemEntity> cartItems;
  final PosTotals totals;
  final double discount;
  final String currencyCode;
  final bool isSubmitting;
  final void Function(int itemId) onIncrement;
  final void Function(int itemId) onDecrement;
  final void Function(int itemId) onRemove;
  final VoidCallback onClearCart;
  final ValueChanged<double> onDiscountChanged;
  final VoidCallback onCheckout;

  const PosCartPanel({
    super.key,
    required this.cartItems,
    required this.totals,
    required this.discount,
    required this.currencyCode,
    required this.isSubmitting,
    required this.onIncrement,
    required this.onDecrement,
    required this.onRemove,
    required this.onClearCart,
    required this.onDiscountChanged,
    required this.onCheckout,
  });

  @override
  State<PosCartPanel> createState() => _PosCartPanelState();
}

class _PosCartPanelState extends State<PosCartPanel> {
  late final TextEditingController _discountController;

  @override
  void initState() {
    super.initState();
    _discountController = TextEditingController(
      text: widget.discount > 0 ? widget.discount.toStringAsFixed(2) : '',
    );
  }

  @override
  void didUpdateWidget(covariant PosCartPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.discount == 0.0 &&
        oldWidget.discount != 0.0 &&
        _discountController.text.isNotEmpty) {
      _discountController.clear();
    }
  }

  @override
  void dispose() {
    _discountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = BkThemeTokens.of(context);
    final l10n = AppLocalizations.of(context)!;

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(BkRadius.lg),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        children: [
          // Cart Header
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: BkSpace.md,
              vertical: BkSpace.sm,
            ),
            child: Row(
              children: [
                Icon(
                  Icons.shopping_cart_outlined,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: BkSpace.sm),
                Expanded(
                  child: Text(
                    l10n.posCartTitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (widget.totals.totalQuantity > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(BkRadius.lg),
                    ),
                    child: Text(
                      '${widget.totals.totalQuantity}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                if (widget.cartItems.isNotEmpty) ...[
                  const SizedBox(width: BkSpace.xs),
                  IconButton(
                    tooltip: l10n.posClearCart,
                    onPressed: widget.isSubmitting ? null : widget.onClearCart,
                    icon: Icon(
                      Icons.delete_sweep_outlined,
                      color: tokens['danger']!,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const Divider(height: 1),

          // Cart Lines
          Expanded(
            child: widget.cartItems.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(BkSpace.lg),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.point_of_sale_outlined,
                            size: 48,
                            color: theme.colorScheme.onSurfaceVariant
                                .withValues(alpha: 0.5),
                          ),
                          const SizedBox(height: BkSpace.sm),
                          Text(
                            l10n.posEmptyCartTitle,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: BkSpace.xs),
                          Text(
                            l10n.posEmptyCartSubtitle,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(BkSpace.sm),
                    itemCount: widget.cartItems.length,
                    separatorBuilder: (_, _) => const Divider(height: 12),
                    itemBuilder: (context, index) {
                      final entry = widget.cartItems[index];
                      return _CartLineRow(
                        entry: entry,
                        currencyCode: widget.currencyCode,
                        disabled: widget.isSubmitting,
                        onIncrement: () => widget.onIncrement(entry.itemId),
                        onDecrement: () => widget.onDecrement(entry.itemId),
                        onRemove: () => widget.onRemove(entry.itemId),
                      );
                    },
                  ),
          ),

          const Divider(height: 1),

          // Totals & Checkout Footer
          Padding(
            padding: const EdgeInsets.all(BkSpace.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.cartItems.isNotEmpty) ...[
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.posDiscount,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                      SizedBox(
                        width: 120,
                        child: TextField(
                          controller: _discountController,
                          enabled: !widget.isSubmitting,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'^\d*\.?\d{0,2}'),
                            ),
                          ],
                          textAlign: TextAlign.end,
                          decoration: InputDecoration(
                            isDense: true,
                            hintText: l10n.posDiscountHint,
                            suffixText: widget.currencyCode,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(BkRadius.sm),
                            ),
                          ),
                          onChanged: (raw) {
                            final parsed = double.tryParse(raw.trim()) ?? 0.0;
                            widget.onDiscountChanged(parsed);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: BkSpace.sm),
                ],
                _SummaryRow(
                  label: l10n.posSubtotal,
                  value:
                      '${widget.totals.subtotal.toStringAsFixed(2)} ${widget.currencyCode}',
                ),
                if (widget.totals.discount > 0) ...[
                  const SizedBox(height: 4),
                  _SummaryRow(
                    label: l10n.posDiscount,
                    value:
                        '-${widget.totals.discount.toStringAsFixed(2)} ${widget.currencyCode}',
                    valueColor: tokens['success']!,
                  ),
                ],
                if (widget.totals.taxRate > 0) ...[
                  const SizedBox(height: 4),
                  _SummaryRow(
                    label:
                        '${l10n.posTax} (${widget.totals.taxRate.toStringAsFixed(widget.totals.taxRate % 1 == 0 ? 0 : 1)}%)',
                    value:
                        '${widget.totals.taxAmount.toStringAsFixed(2)} ${widget.currencyCode}',
                  ),
                ],
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: BkSpace.sm),
                  child: Divider(height: 1),
                ),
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
                      '${widget.totals.total.toStringAsFixed(2)} ${widget.currencyCode}',
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: BkSpace.md),
                FilledButton.icon(
                  onPressed: widget.cartItems.isEmpty || widget.isSubmitting
                      ? null
                      : widget.onCheckout,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  icon: widget.isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.payments_outlined),
                  label: Text(l10n.posCheckout),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CartLineRow extends StatelessWidget {
  final CartItemEntity entry;
  final String currencyCode;
  final bool disabled;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onRemove;

  const _CartLineRow({
    required this.entry,
    required this.currencyCode,
    required this.disabled,
    required this.onIncrement,
    required this.onDecrement,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = BkThemeTokens.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                entry.item.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${entry.unitPrice.toStringAsFixed(2)} $currencyCode',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              visualDensity: VisualDensity.compact,
              onPressed: disabled ? null : onDecrement,
              icon: const Icon(Icons.remove_circle_outline, size: 20),
            ),
            SizedBox(
              width: 28,
              child: Text(
                '${entry.quantity}',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              onPressed: (disabled || !entry.canIncrement) ? null : onIncrement,
              icon: const Icon(Icons.add_circle_outline, size: 20),
            ),
          ],
        ),
        const SizedBox(width: BkSpace.xs),
        SizedBox(
          width: 72,
          child: Text(
            entry.lineTotal.toStringAsFixed(2),
            textAlign: TextAlign.end,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: disabled ? null : onRemove,
          icon: Icon(Icons.close, size: 18, color: tokens['danger']!),
        ),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _SummaryRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        Text(
          value,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}
