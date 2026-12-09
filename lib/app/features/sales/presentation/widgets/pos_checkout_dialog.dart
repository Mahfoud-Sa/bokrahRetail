import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/currencies/domain/entities/currency_entity.dart';
import 'package:bokrah_retailer/app/features/currencies/domain/usecases/currency_converter.dart';
import 'package:bokrah_retailer/app/features/sales/domain/usecases/pos_calculator.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class PosCheckoutInput {
  /// Amount received normalized to the cart's base currency.
  final double amountReceived;

  /// Currency code in which the customer actually tendered cash (e.g. `YER` or `SAR`).
  final String? paymentCurrencyCode;

  /// Amount tendered in [paymentCurrencyCode].
  final double? tenderedAmount;

  final String? customerName;
  final String? notes;

  const PosCheckoutInput({
    required this.amountReceived,
    this.paymentCurrencyCode,
    this.tenderedAmount,
    this.customerName,
    this.notes,
  });
}

class PosCheckoutDialog extends StatefulWidget {
  final PosTotals totals;
  final String currencyCode;
  final List<CurrencyEntity> currencies;

  const PosCheckoutDialog({
    super.key,
    required this.totals,
    required this.currencyCode,
    this.currencies = CurrencyEntity.defaultCurrencies,
  });

  @override
  State<PosCheckoutDialog> createState() => _PosCheckoutDialogState();
}

class _PosCheckoutDialogState extends State<PosCheckoutDialog> {
  late final TextEditingController _amountController;
  final TextEditingController _customerController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  late String _selectedCurrencyCode;
  late List<double> _quickAmounts;

  List<CurrencyEntity> get _availableCurrencies {
    final active = widget.currencies.where((c) => c.isActive).toList();
    if (active.isEmpty) return CurrencyEntity.defaultCurrencies;
    return active;
  }

  double get _totalInSelectedCurrency {
    if (_selectedCurrencyCode.toUpperCase() ==
        widget.currencyCode.toUpperCase()) {
      return widget.totals.total;
    }
    return CurrencyConverter.convertByCode(
      amount: widget.totals.total,
      fromCode: widget.currencyCode,
      toCode: _selectedCurrencyCode,
      currencies: widget.currencies,
    );
  }

  @override
  void initState() {
    super.initState();
    final codes = _availableCurrencies.map((c) => c.code.toUpperCase()).toSet();
    _selectedCurrencyCode = codes.contains(widget.currencyCode.toUpperCase())
        ? widget.currencyCode.toUpperCase()
        : _availableCurrencies.first.code;

    final initialTotal = _totalInSelectedCurrency;
    _amountController = TextEditingController(
      text: initialTotal.toStringAsFixed(2),
    );
    _quickAmounts = PosCalculator.suggestCashAmounts(initialTotal);
  }

  @override
  void dispose() {
    _amountController.dispose();
    _customerController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _onCurrencyChanged(String code) {
    if (code == _selectedCurrencyCode) return;
    setState(() {
      _selectedCurrencyCode = code;
      final convertedTotal = _totalInSelectedCurrency;
      _amountController.text = convertedTotal.toStringAsFixed(2);
      _quickAmounts = PosCalculator.suggestCashAmounts(convertedTotal);
    });
  }

  double get _amountReceived =>
      double.tryParse(_amountController.text.trim()) ?? 0.0;

  double get _changeDue => PosCalculator.calculateChange(
        total: _totalInSelectedCurrency,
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
    final tendered = PosCalculator.roundMoney(_amountReceived);
    final isConverted =
        _selectedCurrencyCode.toUpperCase() !=
        widget.currencyCode.toUpperCase();

    final baseAmountReceived = isConverted
        ? CurrencyConverter.convertByCode(
            amount: tendered,
            fromCode: _selectedCurrencyCode,
            toCode: widget.currencyCode,
            currencies: widget.currencies,
          )
        : tendered;

    // Ensure rounding never causes baseAmountReceived to fall below total when
    // the customer paid exact converted amount.
    final safeBaseReceived = baseAmountReceived < widget.totals.total
        ? widget.totals.total
        : baseAmountReceived;

    final userNotes = _notesController.text.trim();
    final paymentTag = isConverted
        ? '[${tendered.toStringAsFixed(2)} $_selectedCurrencyCode]'
        : null;
    final combinedNotes = [
      if (paymentTag != null) paymentTag,
      if (userNotes.isNotEmpty) userNotes,
    ].join(' ');

    Navigator.of(context).pop(
      PosCheckoutInput(
        amountReceived: PosCalculator.roundMoney(safeBaseReceived),
        paymentCurrencyCode: _selectedCurrencyCode,
        tenderedAmount: tendered,
        customerName: _customerController.text.trim().isEmpty
            ? null
            : _customerController.text.trim(),
        notes: combinedNotes.isEmpty ? null : combinedNotes,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = BkThemeTokens.of(context);
    final l10n = AppLocalizations.of(context)!;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    final displayTotal = _totalInSelectedCurrency;
    final isConverted =
        _selectedCurrencyCode.toUpperCase() !=
        widget.currencyCode.toUpperCase();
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
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Currency Switcher (YER / SAR / Active Currencies)
              if (_availableCurrencies.length > 1) ...[
                Text(
                  l10n.currencySelectLabel,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: BkSpace.xs),
                Wrap(
                  spacing: BkSpace.xs,
                  runSpacing: BkSpace.xs,
                  children: _availableCurrencies.map((currency) {
                    final selected =
                        currency.code.toUpperCase() ==
                        _selectedCurrencyCode.toUpperCase();
                    return ChoiceChip(
                      selected: selected,
                      avatar: Icon(
                        Icons.currency_exchange_rounded,
                        size: 16,
                        color: selected
                            ? theme.colorScheme.onPrimaryContainer
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                      label: Text(
                        '${currency.localizedName(isArabic)} (${currency.code})',
                      ),
                      onSelected: (_) => _onCurrencyChanged(currency.code),
                    );
                  }).toList(),
                ),
                const SizedBox(height: BkSpace.md),
              ],

              // Grand Total Banner
              Container(
                padding: const EdgeInsets.all(BkSpace.md),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(BkRadius.md),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          l10n.posGrandTotal,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '${displayTotal.toStringAsFixed(2)} $_selectedCurrencyCode',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    if (isConverted) ...[
                      const SizedBox(height: 4),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: Text(
                          '${l10n.currencyEquivalentLabel}: ${widget.totals.total.toStringAsFixed(2)} ${widget.currencyCode}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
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
                  suffixText: _selectedCurrencyCode,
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
                      '${change.abs().toStringAsFixed(2)} $_selectedCurrencyCode',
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
