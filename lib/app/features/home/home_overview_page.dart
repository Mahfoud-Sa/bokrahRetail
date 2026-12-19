import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/home/dashboard_cubit.dart';
import 'package:bokrah_retailer/app/features/home/data/services/today_information_service.dart';
import 'package:bokrah_retailer/app/features/home/presentation/cubits/today_information_cubit.dart';
import 'package:bokrah_retailer/app/features/currencies/presentation/cubits/currency_cubit.dart';
import 'package:bokrah_retailer/app/features/items/data/services/items_service.dart';
import 'package:bokrah_retailer/app/features/purchases/domain/usecases/purchase_invoice_usecases.dart';
import 'package:bokrah_retailer/app/features/sales/domain/usecases/sale_usecases.dart';
import 'package:bokrah_retailer/app/features/store/data/models/store_entity.dart';
import 'package:bokrah_retailer/app/features/store/presentation/cubits/store_cubit.dart';
import 'package:bokrah_retailer/app/features/store/presentation/cubits/store_state.dart';
import 'package:bokrah_retailer/app/features/home/widgets/home_calendar_table.dart';
import 'package:bokrah_retailer/app/initialzation_dependencies.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

/// Main landing page with a daily operational snapshot.
class HomeOverviewPage extends StatelessWidget {
  final ValueChanged<int> onNavigate;

  const HomeOverviewPage({super.key, required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    final storeState = singelton<StoreCubit>().state;
    final StoreEntity? store = storeState is StoreLoaded
        ? storeState.store
        : null;
    final countryCode = store == null
        ? null
        : TodayInformationService.countryCodeFor(store.country);
    return BlocProvider(
      create: (_) => DashboardCubit(
        getSales: singelton<GetAllSalesUseCase>(),
        getPurchases: singelton<GetAllPurchaseInvoicesUseCase>(),
        itemsService: singelton<ItemsService>(),
      )..load(),
      child: BlocProvider(
        create: (_) =>
            TodayInformationCubit(service: TodayInformationService())..load(
              latitude: store?.latitude,
              longitude: store?.longitude,
              countryCode: countryCode,
            ),
        child: _HomeOverviewContent(onNavigate: onNavigate, store: store),
      ),
    );
  }
}

class _HomeOverviewContent extends StatelessWidget {
  final ValueChanged<int> onNavigate;
  final StoreEntity? store;

  const _HomeOverviewContent({required this.onNavigate, required this.store});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final locale = Localizations.localeOf(context).languageCode;
    final currentStore = store;
    final countryCode = currentStore == null
        ? null
        : TodayInformationService.countryCodeFor(currentStore.country);

    return BlocBuilder<DashboardCubit, DashboardState>(
      builder: (context, state) {
        if (state is DashboardLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (state is DashboardError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(l10n.dashboardLoadFailed),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () => context.read<DashboardCubit>().load(),
                  icon: const Icon(Icons.refresh),
                  label: Text(l10n.retry),
                ),
              ],
            ),
          );
        }
        if (state is! DashboardLoaded) return const SizedBox.shrink();

        final today = DateTime.now();
        final dateLabel = DateFormat.yMMMMEEEEd(locale).format(today);
        final operations = state.recentOperations;
        final alerts = state.currentStockAlerts;
        final dailyNote = state.hasOutOfStockItems
            ? l10n.dashboardNoteOutOfStock(state.outOfStockItemsCount)
            : state.hasLowStockItems
            ? l10n.dashboardNoteLowStock(state.lowStockItemsCount)
            : l10n.dashboardNoteHealthyStock;

        return LayoutBuilder(
          builder: (context, constraints) {
            final twoColumns = constraints.maxWidth >= 900;
            final alertsSection = _HomeSection(
              title: l10n.dashboardStockAlerts,
              icon: Icons.notifications_active_outlined,
              child: alerts.isEmpty
                  ? Text(l10n.dashboardNoCurrentAlerts)
                  : Column(
                      children: alerts.map((item) {
                        final isOut = item.quantity <= 0;
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          leading: Icon(
                            isOut
                                ? Icons.error_outline
                                : Icons.warning_amber_outlined,
                            color: isOut ? colors.error : colors.tertiary,
                          ),
                          title: Text(item.name),
                          subtitle: Text(
                            isOut
                                ? l10n.dashboardOutOfStockAlert
                                : l10n.dashboardLowStockAlert(item.quantity),
                          ),
                        );
                      }).toList(),
                    ),
            );
            final operationsSection = _HomeSection(
              title: l10n.dashboardRecentOperations,
              icon: Icons.history,
              child: operations.isEmpty
                  ? Text(l10n.dashboardNoRecentOperations)
                  : Column(
                      children: operations.map((operation) {
                        final dateText = DateFormat(
                          'y-MM-dd  HH:mm',
                          locale,
                        ).format(operation.date);
                        final party = operation.counterparty?.isNotEmpty == true
                            ? operation.counterparty!
                            : l10n.dashboardWalkInCustomer;
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          leading: Icon(
                            operation.isSale
                                ? Icons.point_of_sale_outlined
                                : Icons.shopping_bag_outlined,
                            color: operation.isSale
                                ? colors.primary
                                : colors.tertiary,
                          ),
                          title: Text(
                            operation.isSale
                                ? l10n.dashboardSaleOperation(
                                    operation.reference,
                                  )
                                : l10n.dashboardPurchaseOperation(
                                    operation.reference,
                                  ),
                          ),
                          subtitle: Text('$party · $dateText'),
                          trailing: Text(
                            '${NumberFormat('#,##0.##').format(operation.total)} ${operation.currencyCode}',
                            style: theme.textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
            );
            final publicInformationSection = _PublicInformationSection(
              store: store,
            );

            return SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.homePageTitle,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              l10n.homePageSubtitle,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: l10n.dashboardRefresh,
                        onPressed: () {
                          context.read<DashboardCubit>().load();
                          context.read<TodayInformationCubit>().load(
                            latitude: store?.latitude,
                            longitude: store?.longitude,
                            countryCode: countryCode,
                          );
                        },
                        icon: const Icon(Icons.refresh),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${l10n.dashboardDateLabel} · $dateLabel',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: colors.primary,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      _QuickFact(
                        icon: Icons.warning_amber_outlined,
                        label: l10n.dashboardLowStockItems,
                        value: '${state.lowStockItemsCount}',
                        color: colors.tertiary,
                      ),
                      _QuickFact(
                        icon: Icons.error_outline,
                        label: l10n.dashboardOutOfStockItems,
                        value: '${state.outOfStockItemsCount}',
                        color: colors.error,
                      ),
                      _QuickFact(
                        icon: Icons.history,
                        label: l10n.dashboardRecentOperations,
                        value: '${operations.length}',
                        color: colors.primary,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  publicInformationSection,
                  const SizedBox(height: 20),
                  const HomeCalendarTable(),
                  const SizedBox(height: 20),
                  Text(
                    l10n.homeQuickAccessTitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      _QuickAccessAction(
                        icon: Icons.point_of_sale_outlined,
                        label: l10n.posTitle,
                        onPressed: () => onNavigate(17),
                      ),
                      _QuickAccessAction(
                        icon: Icons.receipt_long_outlined,
                        label: l10n.salesHistoryTitle,
                        onPressed: () => onNavigate(1),
                      ),
                      _QuickAccessAction(
                        icon: Icons.shopping_bag_outlined,
                        label: l10n.purchaseInvoicesTitle,
                        onPressed: () => onNavigate(18),
                      ),
                      _QuickAccessAction(
                        icon: Icons.inventory_2_outlined,
                        label: l10n.items,
                        onPressed: () => onNavigate(6),
                      ),
                      _QuickAccessAction(
                        icon: Icons.warehouse_outlined,
                        label: l10n.warehouses,
                        onPressed: () => onNavigate(8),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  if (twoColumns)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: alertsSection),
                        const SizedBox(width: 16),
                        Expanded(child: operationsSection),
                      ],
                    )
                  else ...[
                    alertsSection,
                    const SizedBox(height: 16),
                    operationsSection,
                  ],
                  const SizedBox(height: 16),
                  _HomeSection(
                    title: l10n.dashboardTodayNote,
                    icon: Icons.sticky_note_2_outlined,
                    child: Text(dailyNote),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l10n.homeOverviewDisclaimer,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _PublicInformationSection extends StatelessWidget {
  final StoreEntity? store;

  const _PublicInformationSection({required this.store});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).languageCode;
    final city = store?.city.trim();
    final currencyState = singelton<CurrencyCubit>().state;
    return BlocBuilder<TodayInformationCubit, TodayInformationState>(
      builder: (context, state) {
        final child = switch (state) {
          TodayInformationLoading() => const LinearProgressIndicator(),
          TodayInformationLoaded() => Wrap(
            spacing: 24,
            runSpacing: 12,
            children: [
              _PublicInfoValue(
                icon: Icons.wb_sunny_outlined,
                label: l10n.homeWeatherLabel,
                value: state.weather == null
                    ? l10n.homeInformationUnavailable
                    : '${state.weather!.temperatureCelsius.round()}°C · ${_weatherDescription(state.weather!.symbolCode, l10n)}',
              ),
              _PublicInfoValue(
                icon: Icons.event_outlined,
                label: l10n.homeNextHolidayLabel,
                value: state.nextHoliday == null
                    ? (state.holidayUnavailable
                          ? l10n.homeInformationUnavailable
                          : l10n.homeNoUpcomingHoliday)
                    : '${state.nextHoliday!.name} · ${DateFormat.yMMMd(locale).format(state.nextHoliday!.date)}',
              ),
              if (state.weather != null && city != null && city.isNotEmpty)
                _PublicInfoValue(
                  icon: Icons.location_on_outlined,
                  label: l10n.homeStoreLocationLabel,
                  value: city,
                ),
              for (final currency in currencyState.activeCurrencies)
                if (currency.code != currencyState.primaryCurrency.code)
                  _PublicInfoValue(
                    icon: Icons.currency_exchange,
                    label: l10n.homeConfiguredExchangeRateLabel(
                      currency.code,
                      currencyState.primaryCurrency.code,
                    ),
                    value:
                        '1 ${currency.code} = ${NumberFormat('#,##0.####', locale).format(currency.exchangeRateToBase)} ${currencyState.primaryCurrency.code}',
                  ),
            ],
          ),
        };
        return _HomeSection(
          title: l10n.homePublicInformationTitle,
          icon: Icons.public,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              child,
              const SizedBox(height: 8),
              Text(
                l10n.homeExchangeRateDisclaimer,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                l10n.homePublicInformationSources,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _weatherDescription(String code, AppLocalizations l10n) {
    if (code.contains('thunder')) return l10n.homeWeatherThunderstorm;
    if (code.contains('snow')) return l10n.homeWeatherSnow;
    if (code.contains('rain') || code.contains('sleet')) {
      return l10n.homeWeatherRain;
    }
    if (code.contains('fog')) return l10n.homeWeatherFog;
    if (code.contains('cloudy')) return l10n.homeWeatherCloudy;
    return l10n.homeWeatherClear;
  }
}

class _PublicInfoValue extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _PublicInfoValue({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 180, maxWidth: 360),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.primary),
          const SizedBox(width: 8),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: theme.textTheme.labelMedium),
                Text(value, style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const _HomeSection({
    required this.title,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: colors.primary),
                const SizedBox(width: 10),
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class _QuickFact extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _QuickFact({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Chip(
      avatar: Icon(icon, size: 18, color: color),
      label: Text('$label: $value'),
      backgroundColor: colors.surfaceContainerHighest,
      side: BorderSide.none,
      labelStyle: theme.textTheme.labelLarge,
    );
  }
}

class _QuickAccessAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  const _QuickAccessAction({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      avatar: Icon(icon, size: 18),
      label: Text(label),
      onPressed: onPressed,
    );
  }
}
