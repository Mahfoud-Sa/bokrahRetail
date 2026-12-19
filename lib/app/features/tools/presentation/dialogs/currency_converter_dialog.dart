import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/currencies/domain/entities/currency_entity.dart';
import 'package:bokrah_retailer/app/features/currencies/domain/usecases/currency_converter.dart';
import 'package:bokrah_retailer/app/features/currencies/presentation/cubits/currency_cubit.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/cubits/settings_cubit.dart';
import 'package:bokrah_retailer/app/features/tools/domain/calculators/accountant_calculators.dart';
import 'package:bokrah_retailer/app/features/tools/presentation/dialogs/accountant_tool_dialog_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Modal Currency Converter dialog backed by the store's configured currencies
/// ([CurrencyCubit]) with an optional custom exchange-rate override.
class CurrencyConverterDialog extends StatefulWidget {
  const CurrencyConverterDialog({super.key});

  @override
  State<CurrencyConverterDialog> createState() =>
      _CurrencyConverterDialogState();
}

class _CurrencyConverterDialogState extends State<CurrencyConverterDialog> {
  final TextEditingController _amountController = TextEditingController(
    text: '100',
  );
  final TextEditingController _customRateController = TextEditingController(
    text: '1',
  );
  String? _fromCode;
  String? _toCode;
  bool _useCustomRate = false;

  @override
  void dispose() {
    _amountController.dispose();
    _customRateController.dispose();
    super.dispose();
  }

  List<CurrencyEntity> _resolveCurrencies(BuildContext context) {
    try {
      final active = context.watch<CurrencyCubit>().state.activeCurrencies;
      if (active.isNotEmpty) return active;
    } catch (_) {}
    return CurrencyEntity.defaultCurrencies;
  }

  void _ensureSelections(List<CurrencyEntity> currencies) {
    final codes = currencies.map((c) => c.code).toList();
    if (_fromCode == null || !codes.contains(_fromCode)) {
      _fromCode = currencies.first.code;
    }
    if (_toCode == null || !codes.contains(_toCode)) {
      _toCode = currencies.length > 1
          ? currencies[1].code
          : currencies.first.code;
    }
  }

  /// Refreshes the custom-rate field with the store rate for the currently
  /// selected pair so a rate from a previous pair is never reused under the
  /// new pair's label.
  void _syncCustomRateFromPair(List<CurrencyEntity> currencies) {
    if (!_useCustomRate) return;
    final from =
        CurrencyConverter.findByCode(currencies, _fromCode!) ??
        currencies.first;
    final to =
        CurrencyConverter.findByCode(currencies, _toCode!) ?? currencies.first;
    _customRateController.text = CurrencyConverter.rateBetween(
      from: from,
      to: to,
    ).toStringAsFixed(4);
  }

  void _reset(List<CurrencyEntity> currencies) {
    setState(() {
      _amountController.text = '100';
      _useCustomRate = false;
      _fromCode = currencies.first.code;
      _toCode = currencies.length > 1
          ? currencies[1].code
          : currencies.first.code;
      _customRateController.text = '1';
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final currencies = _resolveCurrencies(context);
    _ensureSelections(currencies);

    var isArabic = false;
    try {
      isArabic =
          context.watch<SettingsCubit>().state.locale.languageCode == 'ar';
    } catch (_) {}

    final fromCurrency =
        CurrencyConverter.findByCode(currencies, _fromCode!) ??
        currencies.first;
    final toCurrency =
        CurrencyConverter.findByCode(currencies, _toCode!) ?? currencies.first;

    final storeRate = CurrencyConverter.rateBetween(
      from: fromCurrency,
      to: toCurrency,
    );
    final effectiveRate = _useCustomRate
        ? parseToolDouble(_customRateController.text, fallback: 0)
        : storeRate;

    final amount = parseToolDouble(_amountController.text);
    final converted = _useCustomRate
        ? AccountantCalculators.round2(
            amount * effectiveRate,
            decimals: toCurrency.decimalDigits,
          )
        : CurrencyConverter.convert(
            amount: amount,
            from: fromCurrency,
            to: toCurrency,
          );

    return AccountantToolDialogShell(
      dialogKey: const ValueKey('tool_dialog_currency_converter'),
      icon: Icons.currency_exchange_rounded,
      title: l10n.toolCurrencyConverter,
      subtitle: l10n.toolCurrencySubtitle,
      onReset: () => _reset(currencies),
      onCopyResult: () => copyToolResult(
        context,
        '${formatToolAmount(amount)} ${fromCurrency.code} = '
        '${converted.toStringAsFixed(toCurrency.decimalDigits)} ${toCurrency.code} '
        '(1 ${fromCurrency.code} = ${effectiveRate.toStringAsFixed(4)} ${toCurrency.code})',
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ToolNumberField(
            fieldKey: const ValueKey('currency_amount_field'),
            controller: _amountController,
            label: l10n.toolVatAmountLabel,
            suffixText: fromCurrency.localizedSymbol(isArabic),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: BkSpace.md),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  key: ValueKey('currency_from_${fromCurrency.code}'),
                  initialValue: fromCurrency.code,
                  isExpanded: true,
                  isDense: true,
                  decoration: InputDecoration(
                    labelText: l10n.toolCurrencyFrom,
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(BkRadius.md),
                    ),
                  ),
                  items: currencies
                      .map(
                        (c) => DropdownMenuItem<String>(
                          value: c.code,
                          child: Text(
                            '${c.code} — ${c.localizedName(isArabic)}',
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _fromCode = value;
                        _syncCustomRateFromPair(currencies);
                      });
                    }
                  },
                ),
              ),
              const SizedBox(width: BkSpace.xs),
              IconButton(
                tooltip: l10n.toolCurrencySwap,
                onPressed: () {
                  setState(() {
                    final tmp = _fromCode;
                    _fromCode = _toCode;
                    _toCode = tmp;
                    _syncCustomRateFromPair(currencies);
                  });
                },
                icon: const Icon(Icons.swap_horiz_rounded),
              ),
              const SizedBox(width: BkSpace.xs),
              Expanded(
                child: DropdownButtonFormField<String>(
                  key: ValueKey('currency_to_${toCurrency.code}'),
                  initialValue: toCurrency.code,
                  isExpanded: true,
                  isDense: true,
                  decoration: InputDecoration(
                    labelText: l10n.toolCurrencyTo,
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(BkRadius.md),
                    ),
                  ),
                  items: currencies
                      .map(
                        (c) => DropdownMenuItem<String>(
                          value: c.code,
                          child: Text(
                            '${c.code} — ${c.localizedName(isArabic)}',
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _toCode = value;
                        _syncCustomRateFromPair(currencies);
                      });
                    }
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: BkSpace.md),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text(l10n.toolCurrencyUseCustomRate),
            value: _useCustomRate,
            onChanged: (val) {
              setState(() {
                _useCustomRate = val;
                if (val) {
                  _customRateController.text = storeRate.toStringAsFixed(4);
                }
              });
            },
          ),
          if (_useCustomRate) ...[
            const SizedBox(height: BkSpace.xs),
            ToolNumberField(
              fieldKey: const ValueKey('currency_custom_rate_field'),
              controller: _customRateController,
              label:
                  '${l10n.toolCurrencyExchangeRate} (1 ${fromCurrency.code} → ${toCurrency.code})',
              onChanged: (_) => setState(() {}),
            ),
          ],
          const SizedBox(height: BkSpace.lg),
          ToolSummaryCard(
            child: Column(
              children: [
                ToolResultRow(
                  label: l10n.toolCurrencyExchangeRate,
                  value:
                      '1 ${fromCurrency.code} = ${effectiveRate.toStringAsFixed(4)} ${toCurrency.code}',
                ),
                const Divider(height: BkSpace.md),
                ToolResultRow(
                  label: l10n.toolCurrencyConvertedResult,
                  value:
                      '${converted.toStringAsFixed(toCurrency.decimalDigits)} ${toCurrency.localizedSymbol(isArabic)}',
                  emphasized: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
