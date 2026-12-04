import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/sales/domain/usecases/pos_calculator.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class PosCheckoutInput {
  final double amountReceived;
  final String? customerName;
  final String? notes;

  const PosCheckoutInput({
    required this.amountReceived,
    this.customerName,
    this.notes,
  });
}

class PosCheckoutDialog extends StatefulWidget {
  final PosTotals totals;
  final String currencyCode;

  const PosCheckoutDialog({
    super.key,
    required this.totals,
    required this.currencyCode,
  });

  @override
  State<PosCheckoutDialog> createState() => _PosCheckoutDialogState();
}

class _PosCheckoutDialogState extends State<PosCheckoutDialog> {
  late final TextEditingController _amountController;
  final TextEditingController _customerController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  late final List<double> _quickAmounts;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController(
      text: widget.totals.total.toStringAsFixed(2),
    );
    _quickAmounts = PosCalculator.suggestCashAmounts(widget.totals.total);
  }

  @override
  void dispose() {
    _amountController.dispose();
    _customerController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  double get _amountReceived =>
      double.tryParse(_amountController.text.trim()) ?? 0.0;

  double get _changeDue => PosCalculator.calculateChange(
    total: widget.totals.total,
    amountReceived: _amountReceived,
  );

  bool get _canSubmit => _changeDue >= -0.001;

  void _selectQuickAmount(double amount) {
    setState(() {
      _amountController.text = amount.toStringAsFixed(2);
    });
  }

  void _submit() {
    if (!_canSubmit) return;
    Navigator.of(context).pop(
      PosCheckoutInput(
        amountReceived: PosCalculator.roundMoney(_amountReceived),
        customerName: _customerController.text.trim().isEmpty
            ? null
            : _customerController.text.trim(),
        notes: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = BkThemeTokens.of(context);
    final l10n = AppLocalizations.of(context)!;

    final change = _changeDue;
    final isShort = change < -0.001;

    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BkRadius.lg),
      ),
      title: Row(
        children: [
          Icon(Icons.payments_outlined, color: theme.colorScheme.primary),
          const SizedBox(width: BkSpace.sm),
          Expanded(child: Text(l10n.posCheckoutTitle)),
          Chip(
            label: Text(l10n.posPaymentCash),
            avatar: const Icon(Icons.money_outlined, size: 16),
          ),
        ],
      ),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Grand Total Banner
              Container(
                padding: const EdgeInsets.all(BkSpace.md),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(BkRadius.md),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      l10n.posGrandTotal,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '${widget.totals.total.toStringAsFixed(2)} ${widget.currencyCode}',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: BkSpace.md),

              // Quick Cash Amounts
              if (_quickAmounts.isNotEmpty) ...[
                Wrap(
                  spacing: BkSpace.xs,
                  runSpacing: BkSpace.xs,
                  children: _quickAmounts.asMap().entries.map((entry) {
                    final isExact = entry.key == 0;
                    final amount = entry.value;
                    final selected = (_amountReceived - amount).abs() < 0.005;
                    return ChoiceChip(
                      selected: selected,
                      label: Text(
                        isExact
                            ? '${l10n.posExactAmount} (${amount.toStringAsFixed(2)})'
                            : amount.toStringAsFixed(2),
                      ),
                      onSelected: (_) => _selectQuickAmount(amount),
                    );
                  }).toList(),
                ),
                const SizedBox(height: BkSpace.md),
              ],

              // Cash Received Field
              TextField(
                controller: _amountController,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                ],
                decoration: InputDecoration(
                  labelText: l10n.posAmountReceived,
                  suffixText: widget.currencyCode,
                  prefixIcon: const Icon(Icons.attach_money_outlined),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(BkRadius.sm),
                  ),
                ),
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: BkSpace.sm),

              // Change Due / Amount Short Indicator
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: BkSpace.md,
                  vertical: BkSpace.sm,
                ),
                decoration: BoxDecoration(
                  color: (isShort ? tokens['danger']! : tokens['success']!)
                      .withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(BkRadius.sm),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isShort ? l10n.posAmountShort : l10n.posChangeDue,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: isShort ? tokens['danger']! : tokens['success']!,
                      ),
                    ),
                    Text(
                      '${change.abs().toStringAsFixed(2)} ${widget.currencyCode}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: isShort ? tokens['danger']! : tokens['success']!,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: BkSpace.md),

              // Optional Customer Name
              TextField(
                controller: _customerController,
                decoration: InputDecoration(
                  labelText: l10n.posCustomerNameOptional,
                  prefixIcon: const Icon(Icons.person_outline),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(BkRadius.sm),
                  ),
                ),
              ),
              const SizedBox(height: BkSpace.sm),

              // Optional Notes
              TextField(
                controller: _notesController,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: l10n.posNotesOptional,
                  prefixIcon: const Icon(Icons.notes_outlined),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(BkRadius.sm),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton.icon(
          onPressed: _canSubmit ? _submit : null,
          icon: const Icon(Icons.check_circle_outline),
          label: Text(l10n.posCompleteSale),
        ),
      ],
    );
  }
}
