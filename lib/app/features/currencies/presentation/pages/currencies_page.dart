import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/currencies/domain/entities/currency_entity.dart';
import 'package:bokrah_retailer/app/features/currencies/domain/usecases/currency_converter.dart';
import 'package:bokrah_retailer/app/features/currencies/presentation/cubits/currency_cubit.dart';
import 'package:bokrah_retailer/app/features/currencies/presentation/cubits/currency_state.dart';
import 'package:bokrah_retailer/app/features/store/presentation/cubits/store_cubit.dart';
import 'package:bokrah_retailer/app/features/store/presentation/cubits/store_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Currencies & Exchange Rates management screen.
///
/// Ships with two main currencies:
/// - **Yemeni Riyal (`YER`)** — default primary currency
/// - **Saudi Riyal (`SAR`)** — secondary main currency
///
/// Operators can switch the primary currency, edit exchange rates, test
/// conversions with the quick converter, or add additional currencies.
class CurrenciesPage extends StatefulWidget {
  final bool showAppBar;

  const CurrenciesPage({super.key, this.showAppBar = true});

  @override
  State<CurrenciesPage> createState() => _CurrenciesPageState();
}

class _CurrenciesPageState extends State<CurrenciesPage> {
  final TextEditingController _converterAmountController =
      TextEditingController(text: '100');
  String _fromCode = 'SAR';
  String _toCode = 'YER';

  @override
  void dispose() {
    _converterAmountController.dispose();
    super.dispose();
  }

  Future<void> _setPrimary(
    BuildContext context,
    CurrencyEntity currency,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final currencyCubit = context.read<CurrencyCubit>();
    StoreCubit? storeCubit;
    try {
      storeCubit = context.read<StoreCubit>();
    } catch (_) {}

    final ok = await currencyCubit.setPrimaryCurrency(currency.code);
    if (!context.mounted) return;

    if (ok && storeCubit != null) {
      final storeState = storeCubit.state;
      if (storeState is StoreLoaded &&
          storeState.store.currency.toUpperCase() != currency.code) {
        await storeCubit.updateStore(
          storeState.store.copyWith(currency: currency.code),
        );
      }
    }

    if (!context.mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.currencyPrimaryUpdatedSuccess)),
      );
    }
  }

  Future<void> _showEditRateDialog(
    BuildContext context,
    CurrencyEntity currency,
    CurrencyEntity primaryCurrency,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final controller = TextEditingController(
      text: _formatRateNumber(currency.exchangeRateToBase),
    );
    String? errorText;

    final newRate = await showDialog<double>(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: Text(
                '${l10n.currencyEditRate} (${currency.localizedName(isArabic)})',
              ),
              content: SizedBox(
                width: 380,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '1 ${currency.code} = ? ${primaryCurrency.code}',
                      style: Theme.of(ctx).textTheme.titleSmall?.copyWith(
                            color: Theme.of(ctx).colorScheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: controller,
                      autofocus: true,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                      ],
                      decoration: InputDecoration(
                        labelText: l10n.currencyRateToBaseLabel,
                        suffixText: primaryCurrency.localizedSymbol(isArabic),
                        errorText: errorText,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(),
                  child: Text(l10n.cancel),
                ),
                FilledButton(
                  onPressed: () {
                    final parsed = double.tryParse(controller.text.trim());
                    if (parsed == null || parsed <= 0) {
                      setDialogState(() {
                        errorText = l10n.currencyInvalidRateError;
                      });
                      return;
                    }
                    Navigator.of(dialogCtx).pop(parsed);
                  },
                  child: Text(l10n.save),
                ),
              ],
            );
          },
        );
      },
    );

    controller.dispose();
    if (newRate == null || !context.mounted) return;

    final ok = await context.read<CurrencyCubit>().updateExchangeRate(
          currency.code,
          newRate,
        );
    if (!context.mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.currencyRateUpdatedSuccess)),
      );
    }
  }

  Future<void> _showAddCurrencyDialog(
    BuildContext context,
    CurrencyEntity primaryCurrency,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final codeCtrl = TextEditingController();
    final nameArCtrl = TextEditingController();
    final nameEnCtrl = TextEditingController();
    final symbolArCtrl = TextEditingController();
    final symbolEnCtrl = TextEditingController();
    final rateCtrl = TextEditingController(text: '1');
    String? errorText;

    final created = await showDialog<CurrencyEntity>(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: Text(l10n.currencyAddTitle),
              content: SizedBox(
                width: 440,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: codeCtrl,
                        textCapitalization: TextCapitalization.characters,
                        maxLength: 5,
                        decoration: InputDecoration(
                          labelText: l10n.currencyCodeLabel,
                          hintText: 'USD',
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: nameArCtrl,
                              decoration: InputDecoration(
                                labelText: l10n.currencyNameArLabel,
                                hintText: 'دولار أمريكي',
                                border: const OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: nameEnCtrl,
                              decoration: InputDecoration(
                                labelText: l10n.currencyNameEnLabel,
                                hintText: 'US Dollar',
                                border: const OutlineInputBorder(),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: symbolArCtrl,
                              decoration: InputDecoration(
                                labelText: l10n.currencySymbolArLabel,
                                hintText: r'$',
                                border: const OutlineInputBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: symbolEnCtrl,
                              decoration: InputDecoration(
                                labelText: l10n.currencySymbolEnLabel,
                                hintText: 'USD',
                                border: const OutlineInputBorder(),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: rateCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                        ],
                        decoration: InputDecoration(
                          labelText: l10n.currencyRateToBaseLabel,
                          suffixText: primaryCurrency.localizedSymbol(isArabic),
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      if (errorText != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          errorText!,
                          style: TextStyle(
                            color: Theme.of(ctx).colorScheme.error,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(),
                  child: Text(l10n.cancel),
                ),
                FilledButton(
                  onPressed: () {
                    final code = codeCtrl.text.trim().toUpperCase();
                    if (code.length < 2) {
                      setDialogState(() {
                        errorText = l10n.currencyInvalidCodeError;
                      });
                      return;
                    }
                    final rate = double.tryParse(rateCtrl.text.trim());
                    if (rate == null || rate <= 0) {
                      setDialogState(() {
                        errorText = l10n.currencyInvalidRateError;
                      });
                      return;
                    }
                    final nameAr = nameArCtrl.text.trim().isNotEmpty
                        ? nameArCtrl.text.trim()
                        : code;
                    final nameEn = nameEnCtrl.text.trim().isNotEmpty
                        ? nameEnCtrl.text.trim()
                        : code;
                    final symbolAr = symbolArCtrl.text.trim().isNotEmpty
                        ? symbolArCtrl.text.trim()
                        : code;
                    final symbolEn = symbolEnCtrl.text.trim().isNotEmpty
                        ? symbolEnCtrl.text.trim()
                        : code;

                    Navigator.of(dialogCtx).pop(
                      CurrencyEntity(
                        code: code,
                        nameAr: nameAr,
                        nameEn: nameEn,
                        symbolAr: symbolAr,
                        symbolEn: symbolEn,
                        exchangeRateToBase: rate,
                      ),
                    );
                  },
                  child: Text(l10n.save),
                ),
              ],
            );
          },
        );
      },
    );

    codeCtrl.dispose();
    nameArCtrl.dispose();
    nameEnCtrl.dispose();
    symbolArCtrl.dispose();
    symbolEnCtrl.dispose();
    rateCtrl.dispose();

    if (created == null || !context.mounted) return;
    final ok = await context.read<CurrencyCubit>().addCurrency(created);
    if (!context.mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.currencySavedSuccess)),
      );
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    CurrencyEntity currency,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(l10n.currencyDeleteConfirm),
        content: Text('${currency.nameAr} (${currency.code})'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogCtx).colorScheme.error,
            ),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await context.read<CurrencyCubit>().deleteCurrency(currency.code);
    }
  }

  static String _formatRateNumber(double rate) {
    if (rate == rate.roundToDouble()) {
      return rate.toStringAsFixed(2);
    }
    if (rate >= 1) {
      return rate.toStringAsFixed(2);
    }
    return rate.toStringAsFixed(6).replaceFirst(RegExp(r'0+$'), '');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final theme = Theme.of(context);

    final body = BlocBuilder<CurrencyCubit, CurrencyState>(
      builder: (context, state) {
        final primary = state.primaryCurrency;
        final currencies = state.currencies;

        // Keep converter dropdowns valid if currencies list changes.
        final codes = currencies.map((c) => c.code).toList();
        final validFrom = codes.contains(_fromCode)
            ? _fromCode
            : (codes.contains('SAR') ? 'SAR' : primary.code);
        final validTo = codes.contains(_toCode)
            ? _toCode
            : (codes.contains('YER') ? 'YER' : primary.code);

        final sar = state.findByCode('SAR');
        final yer = state.findByCode('YER');
        final sarToYerRate = (sar != null && yer != null)
            ? CurrencyConverter.rateBetween(from: sar, to: yer)
            : null;

        return SingleChildScrollView(
          padding: const EdgeInsetsDirectional.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeader(context, l10n, theme, primary),
                  const SizedBox(height: 20),
                  _buildSummaryStrip(
                    context,
                    l10n: l10n,
                    isArabic: isArabic,
                    theme: theme,
                    primary: primary,
                    activeCount: state.activeCurrencies.length,
                    totalCount: currencies.length,
                    sarToYerRate: sarToYerRate,
                  ),
                  const SizedBox(height: 20),
                  _buildQuickConverterCard(
                    context,
                    l10n: l10n,
                    isArabic: isArabic,
                    theme: theme,
                    currencies: currencies,
                    fromCode: validFrom,
                    toCode: validTo,
                  ),
                  const SizedBox(height: 24),
                  ...currencies.map(
                    (currency) => Padding(
                      padding: const EdgeInsetsDirectional.only(bottom: 12),
                      child: _buildCurrencyCard(
                        context,
                        l10n: l10n,
                        isArabic: isArabic,
                        theme: theme,
                        currency: currency,
                        primary: primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    if (!widget.showAppBar) {
      return body;
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.currenciesTitle)),
      body: body,
    );
  }

  Widget _buildHeader(
    BuildContext context,
    AppLocalizations l10n,
    ThemeData theme,
    CurrencyEntity primary,
  ) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      runSpacing: 12,
      spacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.currenciesTitle,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              l10n.currenciesSubtitle,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: () =>
                  context.read<CurrencyCubit>().resetToDefaults(),
              icon: const Icon(Icons.restart_alt_rounded, size: 18),
              label: Text(l10n.currencyResetDefaults),
            ),
            FilledButton.icon(
              onPressed: () => _showAddCurrencyDialog(context, primary),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(l10n.currencyAddButton),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSummaryStrip(
    BuildContext context, {
    required AppLocalizations l10n,
    required bool isArabic,
    required ThemeData theme,
    required CurrencyEntity primary,
    required int activeCount,
    required int totalCount,
    required double? sarToYerRate,
  }) {
    return Wrap(
      spacing: 16,
      runSpacing: 12,
      children: [
        _SummaryMetricCard(
          icon: Icons.star_rounded,
          label: l10n.currencyPrimaryLabel,
          value: '${primary.localizedName(isArabic)} (${primary.code})',
          accent: theme.colorScheme.primary,
        ),
        _SummaryMetricCard(
          icon: Icons.currency_exchange_rounded,
          label: l10n.currencyExchangeRateLabel,
          value: sarToYerRate != null
              ? '1 SAR = ${_formatRateNumber(sarToYerRate)} YER'
              : '1 ${primary.code}',
          accent: theme.colorScheme.tertiary,
        ),
        _SummaryMetricCard(
          icon: Icons.check_circle_outline_rounded,
          label: l10n.currencyActiveCountLabel,
          value: '$activeCount / $totalCount',
          accent: theme.colorScheme.secondary,
        ),
      ],
    );
  }

  Widget _buildQuickConverterCard(
    BuildContext context, {
    required AppLocalizations l10n,
    required bool isArabic,
    required ThemeData theme,
    required List<CurrencyEntity> currencies,
    required String fromCode,
    required String toCode,
  }) {
    final amount = double.tryParse(_converterAmountController.text.trim()) ?? 0;
    final converted = CurrencyConverter.convertByCode(
      amount: amount,
      fromCode: fromCode,
      toCode: toCode,
      currencies: currencies,
    );
    final formattedResult = CurrencyConverter.format(
      amount: converted,
      currencyCode: toCode,
      currencies: currencies,
      isArabic: isArabic,
    );

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.calculate_outlined,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  l10n.currencyConverterTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 180,
                  child: TextField(
                    controller: _converterAmountController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                    ],
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: l10n.currencyAmountLabel,
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                SizedBox(
                  width: 210,
                  child: DropdownButtonFormField<String>(
                    initialValue: fromCode,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: l10n.currencyFromLabel,
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: currencies
                        .map(
                          (c) => DropdownMenuItem(
                            value: c.code,
                            child: Text(
                              '${c.localizedName(isArabic)} (${c.code})',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _fromCode = v);
                    },
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: l10n.currencyExchangeRateLabel,
                  onPressed: () {
                    setState(() {
                      final prevFrom = fromCode;
                      _fromCode = toCode;
                      _toCode = prevFrom;
                    });
                  },
                  icon: const Icon(Icons.swap_horiz_rounded),
                ),
                SizedBox(
                  width: 210,
                  child: DropdownButtonFormField<String>(
                    initialValue: toCode,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: l10n.currencyToLabel,
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: currencies
                        .map(
                          (c) => DropdownMenuItem(
                            value: c.code,
                            child: Text(
                              '${c.localizedName(isArabic)} (${c.code})',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _toCode = v);
                    },
                  ),
                ),
                Container(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.currencyConvertedResult,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onPrimaryContainer,
                        ),
                      ),
                      Text(
                        formattedResult,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCurrencyCard(
    BuildContext context, {
    required AppLocalizations l10n,
    required bool isArabic,
    required ThemeData theme,
    required CurrencyEntity currency,
    required CurrencyEntity primary,
  }) {
    final isPrimary = currency.isPrimary;
    final rateText = isPrimary
        ? '1 ${currency.code} (${l10n.currencyPrimaryLabel})'
        : '1 ${currency.code} = ${_formatRateNumber(currency.exchangeRateToBase)} ${primary.code}';

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isPrimary
              ? theme.colorScheme.primary
              : theme.colorScheme.outlineVariant,
          width: isPrimary ? 1.5 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.all(16),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          runSpacing: 12,
          spacing: 16,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isPrimary
                        ? theme.colorScheme.primaryContainer
                        : theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    currency.code,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: isPrimary
                          ? theme.colorScheme.onPrimaryContainer
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          currency.localizedName(isArabic),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (isPrimary)
                          Chip(
                            label: Text(l10n.currencyPrimaryLabel),
                            visualDensity: VisualDensity.compact,
                            backgroundColor: theme.colorScheme.primaryContainer,
                            labelStyle: TextStyle(
                              color: theme.colorScheme.onPrimaryContainer,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          )
                        else if (currency.isSystemDefault)
                          Chip(
                            label: Text(l10n.currencyMainBadge),
                            visualDensity: VisualDensity.compact,
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${currency.nameAr} • ${currency.nameEn} (${currency.localizedSymbol(isArabic)})',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      rateText,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (!isPrimary)
                  OutlinedButton.icon(
                    onPressed: () =>
                        _showEditRateDialog(context, currency, primary),
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: Text(l10n.currencyEditRate),
                  ),
                if (!isPrimary)
                  FilledButton.tonalIcon(
                    onPressed: () => _setPrimary(context, currency),
                    icon: const Icon(Icons.star_outline_rounded, size: 16),
                    label: Text(l10n.currencySetPrimary),
                  ),
                if (!isPrimary)
                  Switch(
                    value: currency.isActive,
                    onChanged: (_) => context
                        .read<CurrencyCubit>()
                        .toggleCurrencyActive(currency.code),
                  ),
                if (!currency.isSystemDefault && !isPrimary)
                  IconButton(
                    tooltip: l10n.delete,
                    color: theme.colorScheme.error,
                    onPressed: () => _confirmDelete(context, currency),
                    icon: const Icon(Icons.delete_outline_rounded),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryMetricCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color accent;

  const _SummaryMetricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      constraints: const BoxConstraints(minWidth: 220),
      padding: const EdgeInsetsDirectional.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: accent, size: 22),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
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
        ],
      ),
    );
  }
}
