import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/core/auth/app_access_guard.dart';
import 'package:bokrah_retailer/app/core/widgets/widgets.dart';
import 'package:bokrah_retailer/app/features/home/widgets/home_top_bar.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/cubits/settings_cubit.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/cubits/settings_state.dart';
import 'package:bokrah_retailer/app/features/tools/tools.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Merged Fluent 2 / Windows 11 desktop top bar (42px) rendered above the
/// workspace shell on wide screens.
///
/// - Start: `Home` tab (shows sidebar, with Fluent active pill) + vertical
///   divider + [MenuBar] command menus (`File`, `Sales & Purchases`,
///   `Inventory`, `Accounting`, `Tools`, `View`, `Settings`, `Help`).
/// - End (Fluent Global Utility Cluster): conditional compact Update Available
///   pill, `32x32` Notifications icon button, and compact [HomeUserAccountMenu]
///   (`28px` avatar + operator name on screens `>= 1100px`, collapsing to
///   avatar-only on `800–1099px` so menus never overflow).
class HomeDesktopMenuBar extends StatelessWidget {
  static const double _operatorNameBreakpoint = 1100;

  final int selectedIndex;
  final bool isSidebarVisible;
  final bool isGuest;
  final AppUserState userState;
  final bool isAdmin;
  final bool canAccessAccounting;
  final bool canAccessUsers;
  final bool hasUpdate;
  final PackageInfo? packageInfo;
  final GlobalKey? accountMenuKey;
  final ValueChanged<int> onSelectPage;
  final VoidCallback onShowSidebar;
  final VoidCallback onToggleSidebar;
  final VoidCallback onOpenSync;
  final VoidCallback onOpenNotifications;
  final VoidCallback onOpenUpdates;
  final VoidCallback onOpenProfile;
  final VoidCallback onOpenSettings;
  final VoidCallback? onOpenAiSettings;
  final VoidCallback onOpenStoreProfile;
  final VoidCallback onAddStore;
  final VoidCallback onOpenDocumentDesigner;
  final VoidCallback? onOpenCurrencies;
  final VoidCallback? onOpenUsers;
  final ValueChanged<AccountantToolType>? onOpenTool;
  final VoidCallback onOpenOnboarding;
  final VoidCallback onOpenKeyboardShortcuts;
  final VoidCallback onShowAppInfo;
  final VoidCallback onSignIn;
  final VoidCallback onRegister;
  final VoidCallback onSignOut;

  const HomeDesktopMenuBar({
    super.key,
    required this.selectedIndex,
    required this.isSidebarVisible,
    required this.isGuest,
    required this.userState,
    this.isAdmin = false,
    this.canAccessAccounting = true,
    this.canAccessUsers = true,
    this.hasUpdate = false,
    this.packageInfo,
    this.accountMenuKey,
    required this.onSelectPage,
    required this.onShowSidebar,
    required this.onToggleSidebar,
    required this.onOpenSync,
    required this.onOpenNotifications,
    required this.onOpenUpdates,
    required this.onOpenProfile,
    required this.onOpenSettings,
    this.onOpenAiSettings,
    required this.onOpenStoreProfile,
    required this.onAddStore,
    required this.onOpenDocumentDesigner,
    this.onOpenCurrencies,
    this.onOpenUsers,
    this.onOpenTool,
    required this.onOpenOnboarding,
    required this.onOpenKeyboardShortcuts,
    required this.onShowAppInfo,
    required this.onSignIn,
    required this.onRegister,
    required this.onSignOut,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = BkThemeTokens.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final settingsState = context.watch<SettingsCubit>().state;
    final isArabic = settingsState.locale.languageCode == 'ar';
    final dropdownStyle = _dropdownMenuStyle(tokens);
    final topButtonStyle = _topLevelButtonStyle(tokens);

    return LayoutBuilder(
      builder: (context, constraints) {
        final showOperatorName =
            constraints.maxWidth >= _operatorNameBreakpoint;

        return Container(
          key: const ValueKey('home_desktop_menu_bar'),
          height: 42,
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: BkSpace.sm,
          ),
          decoration: BoxDecoration(
            color: tokens['surfaceAlt']!,
            border: Border(
              bottom: BorderSide(
                color: tokens['border']!,
                width: BkBorderWidth.hairline,
              ),
            ),
          ),
          child: Row(
            children: [
              // Start — Home tab + Fluent command MenuBar
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: MenuBar(
                    style: const MenuStyle(
                      backgroundColor: WidgetStatePropertyAll(
                        Colors.transparent,
                      ),
                      elevation: WidgetStatePropertyAll(0),
                      padding: WidgetStatePropertyAll(EdgeInsets.zero),
                      shape: WidgetStatePropertyAll(RoundedRectangleBorder()),
                    ),
                    children: [
                      _buildHomeTab(
                        l10n: l10n,
                        tokens: tokens,
                        colorScheme: colorScheme,
                        buttonStyle: topButtonStyle,
                      ),
                      Container(
                        width: BkBorderWidth.hairline,
                        height: 16,
                        margin: const EdgeInsetsDirectional.symmetric(
                          horizontal: BkSpace.xs,
                        ),
                        color: tokens['border']!,
                      ),
                      _buildFileMenu(
                        context,
                        l10n: l10n,
                        tokens: tokens,
                        colorScheme: colorScheme,
                        isArabic: isArabic,
                        buttonStyle: topButtonStyle,
                        menuStyle: dropdownStyle,
                      ),
                      _buildSalesAndPurchasesMenu(
                        l10n: l10n,
                        tokens: tokens,
                        colorScheme: colorScheme,
                        buttonStyle: topButtonStyle,
                        menuStyle: dropdownStyle,
                      ),
                      _buildInventoryMenu(
                        l10n: l10n,
                        tokens: tokens,
                        colorScheme: colorScheme,
                        buttonStyle: topButtonStyle,
                        menuStyle: dropdownStyle,
                      ),
                      if (canAccessAccounting)
                        _buildAccountingMenu(
                          l10n: l10n,
                          tokens: tokens,
                          colorScheme: colorScheme,
                          buttonStyle: topButtonStyle,
                          menuStyle: dropdownStyle,
                        ),
                      _buildToolsMenu(
                        context,
                        l10n: l10n,
                        buttonStyle: topButtonStyle,
                        menuStyle: dropdownStyle,
                      ),
                      _buildViewMenu(
                        context,
                        l10n: l10n,
                        tokens: tokens,
                        colorScheme: colorScheme,
                        settingsState: settingsState,
                        buttonStyle: topButtonStyle,
                        menuStyle: dropdownStyle,
                      ),
                      _buildSettingsMenu(
                        context,
                        l10n: l10n,
                        tokens: tokens,
                        colorScheme: colorScheme,
                        buttonStyle: topButtonStyle,
                        menuStyle: dropdownStyle,
                      ),
                      _buildHelpMenu(
                        l10n: l10n,
                        tokens: tokens,
                        colorScheme: colorScheme,
                        buttonStyle: topButtonStyle,
                        menuStyle: dropdownStyle,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(width: BkSpace.xs + 2),
              Container(
                width: BkBorderWidth.hairline,
                height: 18,
                color: tokens['border']!,
              ),
              const SizedBox(width: BkSpace.xs + 2),

              // End — Fluent Global Utility Cluster
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (hasUpdate) ...[
                    _FluentUpdatePill(
                      key: const ValueKey('menu_bar_update_pill'),
                      onPressed: onOpenUpdates,
                    ),
                    const SizedBox(width: BkSpace.xs + 2),
                  ],
                  _FluentUtilityIconButton(
                    key: const ValueKey('menu_bar_notifications_button'),
                    tooltip: l10n.notifications,
                    icon: Icons.notifications_outlined,
                    onPressed: onOpenNotifications,
                  ),
                  const SizedBox(width: BkSpace.xs),
                  HomeUserAccountMenu(
                    key: accountMenuKey,
                    isMobile: false,
                    compact: true,
                    showLabel: showOperatorName,
                    isGuest: isGuest,
                    hasUpdate: hasUpdate,
                    canAccessUsers: canAccessUsers,
                    packageInfo: packageInfo,
                    onOpenUpdates: onOpenUpdates,
                    onOpenOnboarding: onOpenOnboarding,
                    onOpenProfile: onOpenProfile,
                    onOpenSettings: onOpenSettings,
                    onOpenStoreProfile: onOpenStoreProfile,
                    onAddStore: onAddStore,
                    onShowAppInfo: onShowAppInfo,
                    onSignIn: onSignIn,
                    onRegister: onRegister,
                    onSignOut: onSignOut,
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  MenuItemButton _buildHomeTab({
    required AppLocalizations l10n,
    required Map<String, Color> tokens,
    required ColorScheme colorScheme,
    required ButtonStyle buttonStyle,
  }) {
    final activeColor = isSidebarVisible
        ? colorScheme.primary
        : tokens['text']!;
    return MenuItemButton(
      key: const ValueKey('menu_bar_home'),
      style: buttonStyle.copyWith(
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (!isSidebarVisible) {
            return Colors.transparent;
          }
          if (states.contains(WidgetState.pressed)) {
            return colorScheme.primary.withValues(alpha: 0.18);
          }
          if (states.contains(WidgetState.hovered)) {
            return colorScheme.primary.withValues(alpha: 0.15);
          }
          return colorScheme.primary.withValues(alpha: 0.11);
        }),
        foregroundColor: WidgetStatePropertyAll(activeColor),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(BkRadius.sm),
            side: isSidebarVisible
                ? BorderSide(
                    color: colorScheme.primary.withValues(alpha: 0.25),
                    width: BkBorderWidth.hairline,
                  )
                : BorderSide.none,
          ),
        ),
        textStyle: WidgetStatePropertyAll(
          TextStyle(
            fontSize: BkFontSize.small,
            fontWeight: isSidebarVisible ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ),
      leadingIcon: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isSidebarVisible) ...[
            Container(
              key: const ValueKey('menu_bar_home_active_pill'),
              width: 3,
              height: 14,
              decoration: BoxDecoration(
                color: colorScheme.primary,
                borderRadius: BorderRadius.circular(BkRadius.pill),
              ),
            ),
            const SizedBox(width: BkSpace.xs),
          ],
          Icon(
            isSidebarVisible ? Icons.home_rounded : Icons.home_outlined,
            size: BkIconSize.small + 1,
            color: activeColor,
          ),
        ],
      ),
      onPressed: onShowSidebar,
      child: Text(l10n.menuBarHome),
    );
  }

  SubmenuButton _buildFileMenu(
    BuildContext context, {
    required AppLocalizations l10n,
    required Map<String, Color> tokens,
    required ColorScheme colorScheme,
    required bool isArabic,
    required ButtonStyle buttonStyle,
    required MenuStyle menuStyle,
  }) {
    final canOpenStoreProfile =
        !isGuest &&
        (isAdmin || userState == AppUserState.authenticatedWithStore);

    return SubmenuButton(
      key: const ValueKey('menu_bar_file'),
      style: buttonStyle,
      menuStyle: menuStyle,
      menuChildren: [
        MenuItemButton(
          key: const ValueKey('menu_bar_home'),
          leadingIcon: const Icon(
            Icons.home_outlined,
            size: BkIconSize.small + 2,
          ),
          onPressed: () => onSelectPage(22),
          child: Text(l10n.homePageTitle),
        ),
        if (!isGuest)
          MenuItemButton(
            key: const ValueKey('menu_bar_sync'),
            leadingIcon: const Icon(
              Icons.sync_rounded,
              size: BkIconSize.small + 2,
            ),
            onPressed: onOpenSync,
            child: Text(l10n.menuBarSync),
          ),
        MenuItemButton(
          key: const ValueKey('menu_bar_notifications'),
          leadingIcon: const Icon(
            Icons.notifications_outlined,
            size: BkIconSize.small + 2,
          ),
          onPressed: onOpenNotifications,
          child: Text(l10n.notifications),
        ),
        if (!isGuest) ...[
          const Divider(height: 1),
          if (userState == AppUserState.authenticatedWithoutStore)
            MenuItemButton(
              key: const ValueKey('menu_bar_add_store'),
              leadingIcon: Icon(
                Icons.add_business_outlined,
                size: BkIconSize.small + 2,
                color: colorScheme.primary,
              ),
              onPressed: onAddStore,
              child: Text(
                isArabic
                    ? AppAccessGuard.storeNoticeButtonAr
                    : AppAccessGuard.storeNoticeButtonEn,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: colorScheme.primary,
                ),
              ),
            ),
          MenuItemButton(
            key: const ValueKey('menu_bar_profile'),
            leadingIcon: Icon(
              Icons.person_outline,
              size: BkIconSize.small + 2,
              color: selectedIndex == 12 ? colorScheme.primary : null,
            ),
            onPressed: onOpenProfile,
            child: Text(
              l10n.myProfile,
              style: _navLabelStyle(selectedIndex == 12, colorScheme),
            ),
          ),
          if (canOpenStoreProfile)
            MenuItemButton(
              key: const ValueKey('menu_bar_store_profile'),
              leadingIcon: Icon(
                Icons.storefront_outlined,
                size: BkIconSize.small + 2,
                color: selectedIndex == 13 ? colorScheme.primary : null,
              ),
              onPressed: onOpenStoreProfile,
              child: Text(
                l10n.storeProfile,
                style: _navLabelStyle(selectedIndex == 13, colorScheme),
              ),
            ),
        ],
        const Divider(height: 1),
        if (isGuest) ...[
          MenuItemButton(
            key: const ValueKey('menu_bar_sign_in'),
            leadingIcon: Icon(
              Icons.login_rounded,
              size: BkIconSize.small + 2,
              color: colorScheme.primary,
            ),
            onPressed: onSignIn,
            child: Text(
              l10n.signIn,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: colorScheme.primary,
              ),
            ),
          ),
          MenuItemButton(
            key: const ValueKey('menu_bar_register'),
            leadingIcon: const Icon(
              Icons.person_add_outlined,
              size: BkIconSize.small + 2,
            ),
            onPressed: onRegister,
            child: Text(l10n.createAccount),
          ),
        ] else
          MenuItemButton(
            key: const ValueKey('menu_bar_sign_out'),
            leadingIcon: Icon(
              Icons.logout_rounded,
              size: BkIconSize.small + 2,
              color: colorScheme.error,
            ),
            onPressed: onSignOut,
            child: Text(
              l10n.signOut,
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: colorScheme.error,
              ),
            ),
          ),
      ],
      child: Text(l10n.menuBarFile),
    );
  }

  SubmenuButton _buildSalesAndPurchasesMenu({
    required AppLocalizations l10n,
    required Map<String, Color> tokens,
    required ColorScheme colorScheme,
    required ButtonStyle buttonStyle,
    required MenuStyle menuStyle,
  }) {
    return SubmenuButton(
      key: const ValueKey('menu_bar_sales_purchases'),
      style: buttonStyle,
      menuStyle: menuStyle,
      menuChildren: [
        _navItem(
          key: const ValueKey('menu_bar_pos'),
          index: 17,
          icon: Icons.point_of_sale_outlined,
          label: l10n.posTitle,
          shortcutLabel: 'Alt+2',
          tokens: tokens,
          colorScheme: colorScheme,
        ),
        if (canAccessAccounting)
          _navItem(
            key: const ValueKey('menu_bar_sales_history'),
            index: 1,
            icon: Icons.receipt_long_outlined,
            label: l10n.menuBarSalesTransactions,
            tokens: tokens,
            colorScheme: colorScheme,
          ),
        _navItem(
          key: const ValueKey('menu_bar_invoices'),
          index: 3,
          icon: Icons.description_outlined,
          label: l10n.menuBarInvoices,
          tokens: tokens,
          colorScheme: colorScheme,
        ),
        const Divider(height: 1),
        _navItem(
          key: const ValueKey('menu_bar_purchases'),
          index: 18,
          icon: Icons.local_shipping_outlined,
          label: l10n.purchaseInvoicesTitle,
          shortcutLabel: 'Alt+4',
          tokens: tokens,
          colorScheme: colorScheme,
        ),
        _navItem(
          key: const ValueKey('menu_bar_suppliers'),
          index: 20,
          icon: Icons.store_mall_directory_outlined,
          label: l10n.suppliersTitle,
          tokens: tokens,
          colorScheme: colorScheme,
        ),
      ],
      child: Text(l10n.menuBarSalesPurchases),
    );
  }

  SubmenuButton _buildInventoryMenu({
    required AppLocalizations l10n,
    required Map<String, Color> tokens,
    required ColorScheme colorScheme,
    required ButtonStyle buttonStyle,
    required MenuStyle menuStyle,
  }) {
    return SubmenuButton(
      key: const ValueKey('menu_bar_inventory'),
      style: buttonStyle,
      menuStyle: menuStyle,
      menuChildren: [
        _navItem(
          key: const ValueKey('menu_bar_items'),
          index: 6,
          icon: Icons.list_alt,
          label: l10n.menuBarItemsList,
          shortcutLabel: 'Alt+3',
          tokens: tokens,
          colorScheme: colorScheme,
        ),
        _navItem(
          key: const ValueKey('menu_bar_departments'),
          index: 7,
          icon: Icons.domain_outlined,
          label: l10n.menuBarDepartments,
          tokens: tokens,
          colorScheme: colorScheme,
        ),
        _navItem(
          key: const ValueKey('menu_bar_categories'),
          index: 14,
          icon: Icons.account_tree_rounded,
          label: l10n.menuBarCategoryTree,
          tokens: tokens,
          colorScheme: colorScheme,
        ),
        _navItem(
          key: const ValueKey('menu_bar_companies'),
          index: 15,
          icon: Icons.business_outlined,
          label: l10n.menuBarCompanies,
          tokens: tokens,
          colorScheme: colorScheme,
        ),
        const Divider(height: 1),
        _navItem(
          key: const ValueKey('menu_bar_warehouses'),
          index: 8,
          icon: Icons.warehouse_outlined,
          label: l10n.menuBarWarehouses,
          tokens: tokens,
          colorScheme: colorScheme,
        ),
        _navItem(
          key: const ValueKey('menu_bar_barcodes'),
          index: 10,
          icon: Icons.qr_code,
          label: l10n.menuBarBarcodes,
          tokens: tokens,
          colorScheme: colorScheme,
        ),
      ],
      child: Text(l10n.menuBarInventory),
    );
  }

  SubmenuButton _buildAccountingMenu({
    required AppLocalizations l10n,
    required Map<String, Color> tokens,
    required ColorScheme colorScheme,
    required ButtonStyle buttonStyle,
    required MenuStyle menuStyle,
  }) {
    return SubmenuButton(
      key: const ValueKey('menu_bar_accounting'),
      style: buttonStyle,
      menuStyle: menuStyle,
      menuChildren: [
        _navItem(
          key: const ValueKey('menu_bar_dashboard'),
          index: 0,
          icon: Icons.dashboard_outlined,
          label: l10n.menuBarDashboard,
          shortcutLabel: 'Alt+1',
          tokens: tokens,
          colorScheme: colorScheme,
        ),
        _navItem(
          key: const ValueKey('menu_bar_journal_entries'),
          index: 2,
          icon: Icons.edit_note_outlined,
          label: l10n.menuBarJournalEntries,
          tokens: tokens,
          colorScheme: colorScheme,
        ),
        _navItem(
          key: const ValueKey('menu_bar_chart_of_accounts'),
          index: 4,
          icon: Icons.account_tree_outlined,
          label: l10n.coaTitle,
          tokens: tokens,
          colorScheme: colorScheme,
        ),
        _navItem(
          key: const ValueKey('menu_bar_financial_reports'),
          index: 5,
          icon: Icons.analytics_outlined,
          label: l10n.menuBarFinancialReports,
          tokens: tokens,
          colorScheme: colorScheme,
        ),
      ],
      child: Text(l10n.menuBarAccounting),
    );
  }

  SubmenuButton _buildToolsMenu(
    BuildContext context, {
    required AppLocalizations l10n,
    required ButtonStyle buttonStyle,
    required MenuStyle menuStyle,
  }) {
    void triggerTool(AccountantToolType tool) {
      if (onOpenTool != null) {
        onOpenTool!(tool);
      } else {
        showAccountantToolDialog(context, tool);
      }
    }

    return SubmenuButton(
      key: const ValueKey('menu_bar_tools'),
      style: buttonStyle,
      menuStyle: menuStyle,
      menuChildren: [
        MenuItemButton(
          key: const ValueKey('menu_bar_tool_vat'),
          leadingIcon: const Icon(
            Icons.percent_rounded,
            size: BkIconSize.small + 2,
          ),
          onPressed: () => triggerTool(AccountantToolType.vatCalculator),
          child: Text(l10n.toolVatCalculator),
        ),
        MenuItemButton(
          key: const ValueKey('menu_bar_tool_profit_margin'),
          leadingIcon: const Icon(
            Icons.trending_up_rounded,
            size: BkIconSize.small + 2,
          ),
          onPressed: () => triggerTool(AccountantToolType.profitMargin),
          child: Text(l10n.toolProfitMargin),
        ),
        MenuItemButton(
          key: const ValueKey('menu_bar_tool_discount'),
          leadingIcon: const Icon(
            Icons.local_offer_outlined,
            size: BkIconSize.small + 2,
          ),
          onPressed: () => triggerTool(AccountantToolType.discountCalculator),
          child: Text(l10n.toolDiscountCalculator),
        ),
        const Divider(height: 1),
        MenuItemButton(
          key: const ValueKey('menu_bar_tool_cash_drawer'),
          leadingIcon: const Icon(
            Icons.point_of_sale_rounded,
            size: BkIconSize.small + 2,
          ),
          onPressed: () => triggerTool(AccountantToolType.cashDrawerCounter),
          child: Text(l10n.toolCashDrawerCounter),
        ),
        MenuItemButton(
          key: const ValueKey('menu_bar_tool_currency_converter'),
          leadingIcon: const Icon(
            Icons.currency_exchange_rounded,
            size: BkIconSize.small + 2,
          ),
          onPressed: () => triggerTool(AccountantToolType.currencyConverter),
          child: Text(l10n.toolCurrencyConverter),
        ),
        const Divider(height: 1),
        MenuItemButton(
          key: const ValueKey('menu_bar_tool_calendar'),
          leadingIcon: const Icon(
            Icons.calendar_month_outlined,
            size: BkIconSize.small + 2,
          ),
          onPressed: () => triggerTool(AccountantToolType.calendar),
          child: Text(l10n.toolCalendar),
        ),
        const Divider(height: 1),
        MenuItemButton(
          key: const ValueKey('menu_bar_tool_tape_calculator'),
          leadingIcon: const Icon(
            Icons.calculate_outlined,
            size: BkIconSize.small + 2,
          ),
          onPressed: () => triggerTool(AccountantToolType.tapeCalculator),
          child: Text(l10n.toolTapeCalculator),
        ),
        MenuItemButton(
          key: const ValueKey('menu_bar_tool_depreciation_breakeven'),
          leadingIcon: const Icon(
            Icons.bar_chart_rounded,
            size: BkIconSize.small + 2,
          ),
          onPressed: () =>
              triggerTool(AccountantToolType.depreciationBreakEven),
          child: Text(l10n.toolDepreciationBreakEven),
        ),
      ],
      child: Text(l10n.menuBarTools),
    );
  }

  SubmenuButton _buildViewMenu(
    BuildContext context, {
    required AppLocalizations l10n,
    required Map<String, Color> tokens,
    required ColorScheme colorScheme,
    required SettingsState settingsState,
    required ButtonStyle buttonStyle,
    required MenuStyle menuStyle,
  }) {
    final currentTheme = settingsState.bkThemeMode;
    final currentLang = settingsState.locale.languageCode;

    return SubmenuButton(
      key: const ValueKey('menu_bar_view'),
      style: buttonStyle,
      menuStyle: menuStyle,
      menuChildren: [
        MenuItemButton(
          key: const ValueKey('menu_bar_toggle_sidebar'),
          leadingIcon: Icon(
            isSidebarVisible
                ? Icons.view_sidebar_outlined
                : Icons.view_sidebar_rounded,
            size: BkIconSize.small + 2,
          ),
          trailingIcon: _ShortcutLabel(label: 'Ctrl+B', tokens: tokens),
          onPressed: onToggleSidebar,
          child: Text(
            isSidebarVisible
                ? l10n.menuBarHideSidebar
                : l10n.menuBarShowSidebar,
          ),
        ),
        const Divider(height: 1),
        SubmenuButton(
          key: const ValueKey('menu_bar_appearance_submenu'),
          leadingIcon: const Icon(
            Icons.palette_outlined,
            size: BkIconSize.small + 2,
          ),
          menuStyle: menuStyle,
          menuChildren: [
            _themeOption(
              context,
              key: const ValueKey('menu_bar_theme_light'),
              mode: BkThemeMode.light,
              current: currentTheme,
              label: l10n.settingsThemeLight,
              icon: Icons.light_mode_outlined,
              primary: colorScheme.primary,
            ),
            _themeOption(
              context,
              key: const ValueKey('menu_bar_theme_dark'),
              mode: BkThemeMode.dark,
              current: currentTheme,
              label: l10n.settingsThemeDark,
              icon: Icons.dark_mode_outlined,
              primary: colorScheme.primary,
            ),
            _themeOption(
              context,
              key: const ValueKey('menu_bar_theme_high_contrast'),
              mode: BkThemeMode.highContrast,
              current: currentTheme,
              label: l10n.settingsThemeHighContrast,
              icon: Icons.contrast_rounded,
              primary: colorScheme.primary,
            ),
          ],
          child: Text(l10n.appearance),
        ),
        SubmenuButton(
          key: const ValueKey('menu_bar_language_submenu'),
          leadingIcon: const Icon(
            Icons.language_rounded,
            size: BkIconSize.small + 2,
          ),
          menuStyle: menuStyle,
          menuChildren: [
            _languageOption(
              context,
              key: const ValueKey('menu_bar_lang_ar'),
              code: 'ar',
              currentCode: currentLang,
              label: l10n.settingsLanguageArabic,
              primary: colorScheme.primary,
            ),
            _languageOption(
              context,
              key: const ValueKey('menu_bar_lang_en'),
              code: 'en',
              currentCode: currentLang,
              label: l10n.settingsLanguageEnglish,
              primary: colorScheme.primary,
            ),
          ],
          child: Text(l10n.settingsLanguageLabel),
        ),
      ],
      child: Text(l10n.menuBarView),
    );
  }

  SubmenuButton _buildSettingsMenu(
    BuildContext context, {
    required AppLocalizations l10n,
    required Map<String, Color> tokens,
    required ColorScheme colorScheme,
    required ButtonStyle buttonStyle,
    required MenuStyle menuStyle,
  }) {
    return SubmenuButton(
      key: const ValueKey('menu_bar_settings'),
      style: buttonStyle,
      menuStyle: menuStyle,
      menuChildren: [
        MenuItemButton(
          key: const ValueKey('menu_bar_settings_page'),
          leadingIcon: Icon(
            Icons.tune_rounded,
            size: BkIconSize.small + 2,
            color: selectedIndex == 16 ? colorScheme.primary : null,
          ),
          trailingIcon: _ShortcutLabel(label: 'Ctrl+,', tokens: tokens),
          onPressed: onOpenSettings,
          child: Text(
            l10n.settingsPageTitle,
            style: _navLabelStyle(selectedIndex == 16, colorScheme),
          ),
        ),
        MenuItemButton(
          key: const ValueKey('menu_bar_ai_settings'),
          leadingIcon: const Icon(
            Icons.auto_awesome_outlined,
            size: BkIconSize.small + 2,
          ),
          onPressed: onOpenAiSettings ?? () => AiSettingsDialog.show(context),
          child: Text(l10n.aiSettingsSectionTitle),
        ),
        MenuItemButton(
          key: const ValueKey('menu_bar_doc_designer'),
          leadingIcon: Icon(
            Icons.design_services_outlined,
            size: BkIconSize.small + 2,
            color: selectedIndex == 21 ? colorScheme.primary : null,
          ),
          trailingIcon: isGuest
              ? Icon(
                  Icons.lock_outline,
                  size: BkIconSize.small,
                  color: tokens['muted']!,
                )
              : null,
          onPressed: onOpenDocumentDesigner,
          child: Text(
            l10n.docDesignerTitle,
            style: _navLabelStyle(selectedIndex == 21, colorScheme),
          ),
        ),
        if (onOpenCurrencies != null)
          MenuItemButton(
            key: const ValueKey('menu_bar_currencies'),
            leadingIcon: Icon(
              Icons.currency_exchange_rounded,
              size: BkIconSize.small + 2,
              color: selectedIndex == 19 ? colorScheme.primary : null,
            ),
            onPressed: onOpenCurrencies,
            child: Text(
              l10n.currenciesTitle,
              style: _navLabelStyle(selectedIndex == 19, colorScheme),
            ),
          )
        else
          _navItem(
            key: const ValueKey('menu_bar_currencies'),
            index: 19,
            icon: Icons.currency_exchange_rounded,
            label: l10n.currenciesTitle,
            tokens: tokens,
            colorScheme: colorScheme,
          ),
        if (!isGuest && canAccessUsers) ...[
          const Divider(height: 1),
          if (onOpenUsers != null)
            MenuItemButton(
              key: const ValueKey('menu_bar_users'),
              leadingIcon: Icon(
                Icons.manage_accounts_outlined,
                size: BkIconSize.small + 2,
                color: selectedIndex == 11 ? colorScheme.primary : null,
              ),
              onPressed: onOpenUsers,
              child: Text(
                l10n.menuBarUserManagement,
                style: _navLabelStyle(selectedIndex == 11, colorScheme),
              ),
            )
          else
            _navItem(
              key: const ValueKey('menu_bar_users'),
              index: 11,
              icon: Icons.manage_accounts_outlined,
              label: l10n.menuBarUserManagement,
              tokens: tokens,
              colorScheme: colorScheme,
            ),
        ],
      ],
      child: Text(l10n.menuBarSettings),
    );
  }

  SubmenuButton _buildHelpMenu({
    required AppLocalizations l10n,
    required Map<String, Color> tokens,
    required ColorScheme colorScheme,
    required ButtonStyle buttonStyle,
    required MenuStyle menuStyle,
  }) {
    return SubmenuButton(
      key: const ValueKey('menu_bar_help'),
      style: buttonStyle,
      menuStyle: menuStyle,
      menuChildren: [
        if (!isGuest)
          MenuItemButton(
            key: const ValueKey('menu_bar_onboarding'),
            leadingIcon: const Icon(
              Icons.rocket_launch_outlined,
              size: BkIconSize.small + 2,
            ),
            onPressed: onOpenOnboarding,
            child: Text(l10n.helpMenuOnboarding),
          ),
        MenuItemButton(
          key: const ValueKey('menu_bar_shortcuts'),
          leadingIcon: const Icon(
            Icons.keyboard_outlined,
            size: BkIconSize.small + 2,
          ),
          trailingIcon: _ShortcutLabel(label: 'F1', tokens: tokens),
          onPressed: onOpenKeyboardShortcuts,
          child: Text(l10n.keyboardShortcuts),
        ),
        const Divider(height: 1),
        MenuItemButton(
          key: const ValueKey('menu_bar_updates'),
          leadingIcon: Icon(
            Icons.system_update_alt_rounded,
            size: BkIconSize.small + 2,
            color: hasUpdate ? colorScheme.primary : null,
          ),
          trailingIcon: hasUpdate
              ? Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: colorScheme.primary,
                    shape: BoxShape.circle,
                  ),
                )
              : null,
          onPressed: onOpenUpdates,
          child: Text(
            hasUpdate ? l10n.updateAvailable : l10n.menuBarCheckUpdates,
            style: hasUpdate
                ? TextStyle(
                    fontWeight: FontWeight.w600,
                    color: colorScheme.primary,
                  )
                : null,
          ),
        ),
        MenuItemButton(
          key: const ValueKey('menu_bar_app_info'),
          leadingIcon: const Icon(
            Icons.info_outline_rounded,
            size: BkIconSize.small + 2,
          ),
          onPressed: onShowAppInfo,
          child: Text(l10n.appInformation),
        ),
      ],
      child: Text(l10n.menuBarHelp),
    );
  }

  MenuItemButton _navItem({
    required Key key,
    required int index,
    required IconData icon,
    required String label,
    String? shortcutLabel,
    required Map<String, Color> tokens,
    required ColorScheme colorScheme,
  }) {
    final isSelected = selectedIndex == index;
    return MenuItemButton(
      key: key,
      leadingIcon: Icon(
        icon,
        size: BkIconSize.small + 2,
        color: isSelected ? colorScheme.primary : null,
      ),
      trailingIcon: shortcutLabel != null
          ? _ShortcutLabel(label: shortcutLabel, tokens: tokens)
          : (isSelected
                ? Icon(
                    Icons.check_rounded,
                    size: BkIconSize.small,
                    color: colorScheme.primary,
                  )
                : null),
      onPressed: () => onSelectPage(index),
      child: Text(label, style: _navLabelStyle(isSelected, colorScheme)),
    );
  }

  Widget _themeOption(
    BuildContext context, {
    required Key key,
    required BkThemeMode mode,
    required BkThemeMode current,
    required String label,
    required IconData icon,
    required Color primary,
  }) {
    final selected = mode == current;
    return MenuItemButton(
      key: key,
      leadingIcon: Icon(
        icon,
        size: BkIconSize.small + 2,
        color: selected ? primary : null,
      ),
      trailingIcon: selected
          ? Icon(Icons.check_rounded, size: BkIconSize.small, color: primary)
          : null,
      onPressed: () => context.read<SettingsCubit>().updateBkThemeMode(mode),
      child: Text(
        label,
        style: TextStyle(
          fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
          color: selected ? primary : null,
        ),
      ),
    );
  }

  Widget _languageOption(
    BuildContext context, {
    required Key key,
    required String code,
    required String currentCode,
    required String label,
    required Color primary,
  }) {
    final selected = code == currentCode;
    return MenuItemButton(
      key: key,
      trailingIcon: selected
          ? Icon(Icons.check_rounded, size: BkIconSize.small, color: primary)
          : null,
      onPressed: () => context.read<SettingsCubit>().updateLanguageCode(code),
      child: Text(
        label,
        style: TextStyle(
          fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
          color: selected ? primary : null,
        ),
      ),
    );
  }

  TextStyle? _navLabelStyle(bool isSelected, ColorScheme colorScheme) {
    if (!isSelected) return null;
    return TextStyle(fontWeight: FontWeight.w600, color: colorScheme.primary);
  }

  ButtonStyle _topLevelButtonStyle(Map<String, Color> tokens) {
    return ButtonStyle(
      visualDensity: VisualDensity.compact,
      padding: const WidgetStatePropertyAll(
        EdgeInsetsDirectional.symmetric(horizontal: BkSpace.sm, vertical: 4),
      ),
      minimumSize: const WidgetStatePropertyAll(Size(0, 30)),
      foregroundColor: WidgetStatePropertyAll(tokens['text']!),
      overlayColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.pressed)) {
          return tokens['text']!.withValues(alpha: 0.10);
        }
        if (states.contains(WidgetState.hovered) ||
            states.contains(WidgetState.focused)) {
          return tokens['text']!.withValues(alpha: 0.06);
        }
        return Colors.transparent;
      }),
      textStyle: const WidgetStatePropertyAll(
        TextStyle(fontSize: BkFontSize.small, fontWeight: FontWeight.w500),
      ),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BkRadius.sm),
        ),
      ),
    );
  }

  MenuStyle _dropdownMenuStyle(Map<String, Color> tokens) {
    return MenuStyle(
      backgroundColor: WidgetStatePropertyAll(tokens['surface']!),
      elevation: const WidgetStatePropertyAll(BkElevation.floating),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BkRadius.lg),
          side: BorderSide(
            color: tokens['border']!,
            width: BkBorderWidth.hairline,
          ),
        ),
      ),
    );
  }
}

class _FluentUtilityIconButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  const _FluentUtilityIconButton({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = BkThemeTokens.of(context);
    return Tooltip(
      message: tooltip,
      child: SizedBox(
        width: 32,
        height: 32,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(BkRadius.sm),
          child: InkWell(
            onTap: onPressed,
            splashFactory: InkRipple.splashFactory,
            borderRadius: BorderRadius.circular(BkRadius.sm),
            hoverColor: tokens['text']!.withValues(alpha: 0.06),
            highlightColor: tokens['text']!.withValues(alpha: 0.10),
            child: Center(
              child: Icon(
                icon,
                size: BkIconSize.small + 2,
                color: tokens['text']!,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FluentUpdatePill extends StatelessWidget {
  final VoidCallback onPressed;

  const _FluentUpdatePill({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = BkThemeTokens.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    return Tooltip(
      message: l10n.updateAvailableTooltip,
      child: Material(
        color: tokens['infoSurface']!,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BkRadius.pill),
          side: BorderSide(
            color: tokens['info']!.withValues(alpha: 0.30),
            width: BkBorderWidth.hairline,
          ),
        ),
        child: InkWell(
          onTap: onPressed,
          splashFactory: InkRipple.splashFactory,
          borderRadius: BorderRadius.circular(BkRadius.pill),
          hoverColor: tokens['info']!.withValues(alpha: 0.08),
          child: SizedBox(
            height: 28,
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: BkSpace.sm + 2,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Icon(
                        Icons.system_update_alt_rounded,
                        size: BkIconSize.small - 2,
                        color: tokens['info']!,
                      ),
                      PositionedDirectional(
                        end: -2,
                        top: -2,
                        child: Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: colorScheme.error,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: BkSpace.xs + 2),
                  Text(
                    l10n.updateAvailable,
                    style: TextStyle(
                      fontSize: BkFontSize.caption,
                      fontWeight: FontWeight.w600,
                      color: tokens['info']!,
                      height: 1.1,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ShortcutLabel extends StatelessWidget {
  final String label;
  final Map<String, Color> tokens;

  const _ShortcutLabel({required this.label, required this.tokens});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: tokens['surfaceAlt']!,
          borderRadius: BorderRadius.circular(BkRadius.sm),
          border: Border.all(
            color: tokens['border']!,
            width: BkBorderWidth.hairline,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: BkFontSize.caption,
            fontWeight: FontWeight.w600,
            color: tokens['muted']!,
            height: 1.1,
          ),
        ),
      ),
    );
  }
}
