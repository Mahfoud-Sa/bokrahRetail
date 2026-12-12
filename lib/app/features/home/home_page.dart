import 'package:bokrah_retailer/app/initialzation_dependencies.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/theme.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/autoUpdate/presentation/app_update_screen.dart';
import 'package:bokrah_retailer/app/features/autoUpdate/presentation/cubits/app_update_cubit.dart';
import 'package:bokrah_retailer/app/features/autoUpdate/presentation/cubits/app_update_state.dart';
import 'package:bokrah_retailer/app/features/autoUpdate/presentation/dialogs/update_prompt_dialog.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/cubits/settings_cubit.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/pages/settings_page.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/widgets/app_brand_icon.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/widgets/app_icon_update_reapply_banner.dart';
import 'package:bokrah_retailer/app/features/accounting_playground/accounting.dart';
import 'package:bokrah_retailer/app/features/users/presentation/pages/users_page.dart';
import 'package:bokrah_retailer/app/features/users/presentation/pages/profile_page.dart';
import 'package:bokrah_retailer/app/features/store/presentation/pages/store_info_page.dart';
import 'package:bokrah_retailer/app/features/store/presentation/cubits/store_cubit.dart';
import 'package:bokrah_retailer/app/features/home/notification_page.dart';
import 'package:bokrah_retailer/app/features/home/side_bar_item.dart';
import 'package:bokrah_retailer/app/features/onboarding/onboarding.dart';
import 'package:bokrah_retailer/app/features/home/widgets/home_desktop_menu_bar.dart';
import 'package:bokrah_retailer/app/features/home/widgets/home_help_menu.dart';
import 'package:bokrah_retailer/app/features/home/widgets/home_top_bar.dart';
import 'package:bokrah_retailer/app/core/widgets/pages/coming_soon_page.dart';
import 'package:bokrah_retailer/app/features/items/presentation/pages/items_page.dart';
import 'package:bokrah_retailer/app/features/barcoders/presentation/pages/barcoders_page.dart';
import 'package:bokrah_retailer/app/features/departments/presentation/pages/departments_page.dart';
import 'package:bokrah_retailer/app/features/categories/presentation/pages/categories_page.dart';
import 'package:bokrah_retailer/app/features/companies/presentation/pages/companies_page.dart';
import 'package:bokrah_retailer/app/features/warehouses/presentation/pages/warehouses_page.dart';
import 'package:bokrah_retailer/app/features/units/presentation/pages/units_page.dart';
import 'package:bokrah_retailer/app/features/sales/presentation/pages/pos_page.dart';
import 'package:bokrah_retailer/app/features/sales/presentation/pages/sales_history_page.dart';
import 'package:bokrah_retailer/app/features/purchases/presentation/pages/purchase_invoices_page.dart';
import 'package:bokrah_retailer/app/features/suppliers/presentation/pages/suppliers_page.dart';
import 'package:bokrah_retailer/app/features/currencies/presentation/pages/currencies_page.dart';
import 'package:bokrah_retailer/app/features/chart_of_accounts/presentation/pages/chart_of_accounts_page.dart';
import 'package:bokrah_retailer/app/features/document_designer/presentation/pages/document_designer_page.dart';
import 'package:bokrah_retailer/app/features/users/presentation/cubits/session_cubit.dart';
import 'package:bokrah_retailer/app/features/users/presentation/cubits/session_state.dart';
import 'package:bokrah_retailer/app/features/auth/presentation/cubits/auth_cubit.dart';
import 'package:bokrah_retailer/app/features/auth/presentation/cubits/auth_state.dart';
import 'package:bokrah_retailer/app/features/auth/presentation/widgets/guest_restricted_view.dart';
import 'package:bokrah_retailer/app/core/auth/app_access_guard.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int selectedIndex = 0;
  PackageInfo? _packageInfo;
  bool isItemsExpanded = true;
  bool isSettingsExpanded = false;
  bool _isSidebarVisible = true;
  bool _hasPromptedUpdateThisSession = false;
  bool _isShortcutsDialogOpen = false;
  bool _isOnboardingTourOpen = false;
  final GlobalKey _posTourKey = GlobalKey();
  final GlobalKey _purchasesTourKey = GlobalKey();
  final GlobalKey _itemsTourKey = GlobalKey();
  final GlobalKey _accountMenuTourKey = GlobalKey();
  final PlaygroundController _accountingController = PlaygroundController();

  @override
  void initState() {
    super.initState();
    _initPackageInfo();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<AppUpdateCubit>().checkForUpdates(isManual: false);
      _maybeStartFirstLaunchOnboarding();
    });
  }

  Future<OnboardingLocalDataSource> _resolveOnboardingDataSource() async {
    if (singelton.isRegistered<OnboardingLocalDataSource>()) {
      return singelton<OnboardingLocalDataSource>();
    }
    final prefs = await SharedPreferences.getInstance();
    return OnboardingLocalDataSourceImpl(sharedPreferences: prefs);
  }

  bool _isAuthenticatedUser() {
    try {
      final authState = context.read<AuthCubit>().state;
      return authState.isAuthenticated && !authState.isGuest;
    } catch (_) {
      return false;
    }
  }

  Future<void> _maybeStartFirstLaunchOnboarding() async {
    if (!_isAuthenticatedUser()) return;
    try {
      final dataSource = await _resolveOnboardingDataSource();
      if (!mounted || !_isAuthenticatedUser() || dataSource.hasCompletedOnboarding()) {
        return;
      }
      _openOnboarding();
    } catch (_) {
      // Never block home startup if preferences cannot be read.
    }
  }

  @override
  void dispose() {
    _accountingController.dispose();
    super.dispose();
  }

  Future<void> _initPackageInfo() async {
    final info = await PackageInfo.fromPlatform();
    if (mounted) {
      setState(() {
        _packageInfo = info;
      });
    }
  }

  Future<void> _openKeyboardShortcuts() async {
    if (_isShortcutsDialogOpen) return;
    _isShortcutsDialogOpen = true;
    try {
      await showKeyboardShortcutsDialog(context);
    } finally {
      if (mounted) {
        _isShortcutsDialogOpen = false;
      }
    }
  }

  void _openOnboarding() {
    if (_isOnboardingTourOpen || !_isAuthenticatedUser()) return;
    _isOnboardingTourOpen = true;
    showAppOnboardingTour(
      context: context,
      targets: HomeOnboardingTargets(
        posKey: _posTourKey,
        purchasesKey: _purchasesTourKey,
        itemsKey: _itemsTourKey,
        accountMenuKey: _accountMenuTourKey,
      ),
      onFinish: () {
        _resolveOnboardingDataSource()
            .then((ds) => ds.markOnboardingCompleted())
            .catchError((_) {});
        if (mounted) {
          _isOnboardingTourOpen = false;
        }
      },
    );
  }

  void _showVersionInfo() {
    if (_packageInfo == null) {
      return;
    }

    showDialog(
      context: context,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          scrollable: true,
          title: const Text('معلومات التطبيق'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildInfoRow('اسم التطبيق:', _packageInfo!.appName),
              const SizedBox(height: 8),
              _buildInfoRow('الإصدار:', _packageInfo!.version),
              const SizedBox(height: 8),
              _buildInfoRow('رقم البناء:', _packageInfo!.buildNumber),
              const SizedBox(height: 8),
              _buildInfoRow('اسم الحزمة:', _packageInfo!.packageName),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const AppUpdateScreen(),
                  ),
                );
              },
              child: const Text('التحقق من التحديثات'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('موافق'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 80,
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ),
        Expanded(child: Text(value)),
      ],
    );
  }

  Future<void> _showLogoutDialog() async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        final isArabic =
            dialogContext.read<SettingsCubit>().state.locale.languageCode ==
            'ar';
        return Directionality(
          textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
          child: AlertDialog(
            scrollable: true,
            title: Text(isArabic ? 'بكرة للمحاسبة' : 'Bokrah Accounting'),
            content: Text(
              isArabic
                  ? 'هل أنت متأكد من رغبتك في تسجيل الخروج؟'
                  : 'Are you sure you want to log out?',
            ),
            actions: <Widget>[
              TextButton(
                child: Text(isArabic ? 'إلغاء' : 'Cancel'),
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                },
              ),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: Colors.red),
                child: Text(isArabic ? 'تسجيل الخروج' : 'Log Out'),
                onPressed: () async {
                  Navigator.of(dialogContext).pop();
                  try {
                    await context.read<AuthCubit>().logout();
                  } catch (_) {}
                  if (mounted) {
                    context.go('/login');
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showGuestPromptDialog({
    required BuildContext context,
    required String title,
    required String message,
  }) {
    final isArabic =
        context.read<SettingsCubit>().state.locale.languageCode == 'ar';
    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(BkRadius.lg),
          ),
          title: Row(
            children: [
              Icon(
                Icons.lock_person_outlined,
                color: Theme.of(context).colorScheme.primary,
                size: 24,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isArabic ? 'تسجيل الدخول مطلوب' : 'Sign In Required',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            message,
            style: const TextStyle(fontSize: 14, height: 1.45),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(isArabic ? 'إلغاء' : 'Cancel'),
            ),
            OutlinedButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                context.go('/register');
              },
              child: Text(isArabic ? 'إنشاء حساب' : 'Create Account'),
            ),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.primary,
                foregroundColor: Theme.of(context).colorScheme.onPrimary,
              ),
              onPressed: () {
                Navigator.of(ctx).pop();
                context.go('/login');
              },
              icon: const Icon(Icons.login_rounded, size: 16),
              label: Text(isArabic ? 'تسجيل الدخول' : 'Sign In'),
            ),
          ],
        ),
      ),
    );
  }

  void _openAddStore() {
    try {
      context.push('/create-store', extra: '/home');
    } catch (_) {
      context.go('/create-store');
    }
  }

  void _openNotifications() {
    showNotificationsPanel(context);
  }

  void _openUpdates() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (context) => const AppUpdateScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 800;
    final isArabic =
        context.watch<SettingsCubit>().state.locale.languageCode == 'ar';
    AuthState? authState;
    try {
      authState = context.watch<AuthCubit>().state;
    } catch (_) {}
    final isGuest = authState?.isGuest ?? false;

    try {
      context.watch<StoreCubit>();
    } catch (_) {}

    AppUserState userState = AppUserState.guest;
    try {
      userState = AppAccessGuard.getUserState(context);
    } catch (_) {}

    _accountingController.canPerformAccounting =
        (userState == AppUserState.authenticatedWithStore);
    _accountingController.restrictionMessage = (userState == AppUserState.guest)
        ? (isArabic
              ? AppAccessGuard.guestRestrictionMessageAr
              : AppAccessGuard.guestRestrictionMessageEn)
        : (isArabic
              ? AppAccessGuard.storeRequiredMessageAr
              : AppAccessGuard.storeRequiredMessageEn);

    final pages = [
      // 0: Accounting Dashboard
      const ComingSoonView.dashboard(showBackButton: false),
      // 1: Transactions & Sales
      SalesHistoryPage(
        showAppBar: false,
        onOpenPos: () => setState(() => selectedIndex = 17),
      ),
      // 2: Journal Entries
      ComingSoonView.journalEntries(
        onBack: () => setState(() => selectedIndex = 0),
      ),
      // 3: Invoices
      ComingSoonView.invoices(onBack: () => setState(() => selectedIndex = 0)),
      // 4: Chart of Accounts
      const ChartOfAccountsPage(showAppBar: false),
      // 5: Financial Reports
      ComingSoonView.financialReports(
        onBack: () => setState(() => selectedIndex = 0),
      ),
      // 6: Items
      const ItemsPage(showAppBar: false),
      // 7: Departments
      const DepartmentsPage(showAppBar: false),
      // 8: Warehouses
      const WarehousesPage(showAppBar: false),
      // 9: Units
      const UnitsPage(showAppBar: false),
      // 10: Barcodes
      const BarcodesPage(showAppBar: false),
      // 11: Users
      isGuest
          ? GuestRestrictedView(
              title: isArabic ? 'إدارة المستخدمين' : 'User Management',
              description: isArabic
                  ? 'إدارة فريق العمل والأدوار والصلاحيات تتطلب تسجيل الدخول بحساب مسؤول معتمد.'
                  : 'Managing team members, roles, and permissions requires signing in with an authorized administrator account.',
              onBackToDashboard: () => setState(() => selectedIndex = 0),
            )
          : const UsersPage(),
      // 12: Profile
      isGuest
          ? GuestRestrictedView(
              title: isArabic ? 'الملف الشخصي' : 'User Profile',
              description: isArabic
                  ? 'الملف الشخصي متاح للمستخدمين المسجلين فقط. سجل الدخول للوصول إلى بياناتك الشخصية.'
                  : 'User profiles are only available for authenticated accounts. Sign in to view and edit your profile.',
              onBackToDashboard: () => setState(() => selectedIndex = 0),
            )
          : const ProfilePage(),
      // 13: Store Info
      isGuest
          ? GuestRestrictedView(
              title: isArabic ? 'بيانات المتجر' : 'Store Profile',
              description: isArabic
                  ? 'تعديل السجل التجاري والبيانات الضريبية للمنشأة يتطلب تسجيل الدخول بحساب مسؤول معتمد.'
                  : 'Modifying commercial registration and enterprise settings requires signing in with an authorized account.',
              onBackToDashboard: () => setState(() => selectedIndex = 0),
            )
          : const StoreInfoPage(),
      // 14: Category Tree
      const CategoriesPage(showAppBar: false),
      // 15: Companies & Brands
      const CompaniesPage(showAppBar: false),
      // 16: Settings & Appearance
      const SettingsPage(embedded: true),
      // 17: Point of Sale (POS)
      PosPage(
        showAppBar: false,
        onOpenSalesHistory: () => setState(() => selectedIndex = 1),
      ),
      // 18: Purchase Invoices
      const PurchaseInvoicesPage(showAppBar: false),
      // 19: Currencies & Exchange Rates
      const CurrenciesPage(showAppBar: false),
      // 20: Suppliers
      const SuppliersPage(showAppBar: false),
      // 21: Document Designer & Templates
      isGuest
          ? GuestRestrictedView(
              title: AppLocalizations.of(context)!.docDesignerTitle,
              description: AppLocalizations.of(context)!.docDesignerSubtitle,
              onBackToDashboard: () => setState(() => selectedIndex = 0),
            )
          : const DocumentDesignerPage(embedded: true),
    ];

    SessionState? sessionState;
    try {
      sessionState = context.watch<SessionCubit>().state;
    } catch (_) {}
    final canAccessAccounting = sessionState?.canAccessAccounting ?? true;
    final canAccessUsers = sessionState?.canAccessUsers ?? true;

    Widget sidebarContent = Container(
      width: 260,
      decoration: BoxDecoration(
        color: AppTheme.sidebarBackground,
        border: Border(
          right: isArabic
              ? BorderSide.none
              : const BorderSide(color: AppTheme.sidebarBorder),
          left: isArabic
              ? const BorderSide(color: AppTheme.sidebarBorder)
              : BorderSide.none,
        ),
      ),
      child: Column(
        children: [
          // Brand Logo Header
          Container(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
            child: Row(
              children: [
                const AppBrandIcon(
                  size: 42,
                  borderRadius: 10,
                  fallbackIcon: Icons.storefront_rounded,
                  fallbackIconSize: 22,
                  showBoxShadow: true,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isArabic ? "بكرة للمتاجر" : "Bokrah Retailer",
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          letterSpacing: -0.2,
                          color: Colors.white,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 6,
                        runSpacing: 2,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.paleOrange,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              isArabic ? "للمتاجر" : "Retailer",
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.deepCobalt,
                              ),
                            ),
                          ),
                          Text(
                            _packageInfo != null
                                ? 'v${_packageInfo!.version}'
                                : 'v1.0.0',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppTheme.sidebarBorder),

          // Scrollable navigation items
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                SidebarItem(
                  key: _posTourKey,
                  icon: Icons.point_of_sale_outlined,
                  label: AppLocalizations.of(context)!.posTitle,
                  isSelected: selectedIndex == 17,
                  onTap: () {
                    setState(() => selectedIndex = 17);
                    if (isMobile) {
                      Navigator.of(context).pop();
                    }
                  },
                ),
                SidebarItem(
                  key: _purchasesTourKey,
                  icon: Icons.local_shipping_outlined,
                  label: AppLocalizations.of(context)!.purchaseInvoicesTitle,
                  isSelected: selectedIndex == 18,
                  onTap: () {
                    setState(() => selectedIndex = 18);
                    if (isMobile) {
                      Navigator.of(context).pop();
                    }
                  },
                ),
                SidebarItem(
                  icon: Icons.store_mall_directory_outlined,
                  label: AppLocalizations.of(context)!.suppliersTitle,
                  isSelected: selectedIndex == 20,
                  onTap: () {
                    setState(() => selectedIndex = 20);
                    if (isMobile) {
                      Navigator.of(context).pop();
                    }
                  },
                ),
                // 1. Accounting & Finance
                if (canAccessAccounting) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Text(
                      isArabic ? "المحاسبة والمالية" : "Accounting & Finance",
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.6,
                        color: AppTheme.darkPrimaryAction,
                      ),
                    ),
                  ),
                  SidebarItem(
                    icon: Icons.dashboard_outlined,
                    label: isArabic ? "لوحة التحكم" : "Dashboard",
                    isSelected: selectedIndex == 0,
                    onTap: () {
                      setState(() => selectedIndex = 0);
                      if (isMobile) {
                        Navigator.of(context).pop();
                      }
                    },
                  ),
                  SidebarItem(
                    icon: Icons.receipt_long_outlined,
                    label: isArabic ? "المبيعات والمعاملات" : "Transactions",
                    isSelected: selectedIndex == 1,
                    onTap: () {
                      setState(() => selectedIndex = 1);
                      if (isMobile) {
                        Navigator.of(context).pop();
                      }
                    },
                  ),
                  SidebarItem(
                    icon: Icons.edit_note_outlined,
                    label: isArabic ? "القيود اليومية" : "Journal Entries",
                    isSelected: selectedIndex == 2,
                    onTap: () {
                      setState(() => selectedIndex = 2);
                      if (isMobile) {
                        Navigator.of(context).pop();
                      }
                    },
                  ),
                ],
                SidebarItem(
                  icon: Icons.description_outlined,
                  label: isArabic ? "إدارة الفواتير" : "Invoices",
                  isSelected: selectedIndex == 3,
                  onTap: () {
                    setState(() => selectedIndex = 3);
                    if (isMobile) {
                      Navigator.of(context).pop();
                    }
                  },
                ),
                if (canAccessAccounting) ...[
                  SidebarItem(
                    icon: Icons.account_tree_outlined,
                    label: isArabic ? "شجرة الحسابات" : "Chart of Accounts",
                    isSelected: selectedIndex == 4,
                    onTap: () {
                      setState(() => selectedIndex = 4);
                      if (isMobile) {
                        Navigator.of(context).pop();
                      }
                    },
                  ),
                  SidebarItem(
                    icon: Icons.analytics_outlined,
                    label: isArabic ? "التقارير المالية" : "Financial Reports",
                    isSelected: selectedIndex == 5,
                    onTap: () {
                      setState(() => selectedIndex = 5);
                      if (isMobile) {
                        Navigator.of(context).pop();
                      }
                    },
                  ),
                ],

                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: Divider(height: 1),
                ),

                // 2. Inventory & Operations
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Text(
                    isArabic ? "المخزون والعمليات" : "Inventory & Operations",
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.6,
                      color: AppTheme.darkPrimaryAction,
                    ),
                  ),
                ),
                SidebarItem(
                  key: _itemsTourKey,
                  icon: Icons.inventory_2_outlined,
                  label: isArabic ? "العناصر والمخزون" : "Items & Stock",
                  isSelected:
                      (selectedIndex >= 6 && selectedIndex <= 10) ||
                      selectedIndex == 14 ||
                      selectedIndex == 15,
                  hasArrow: true,
                  isExpanded: isItemsExpanded,
                  onTap: () =>
                      setState(() => isItemsExpanded = !isItemsExpanded),
                ),
                if (isItemsExpanded) ...[
                  SidebarItem(
                    icon: Icons.list_alt,
                    label: isArabic ? "قائمة العناصر" : "Items List",
                    isSelected: selectedIndex == 6,
                    onTap: () {
                      setState(() => selectedIndex = 6);
                      if (isMobile) {
                        Navigator.of(context).pop();
                      }
                    },
                  ),
                  SidebarItem(
                    icon: Icons.domain_outlined,
                    label: isArabic ? "الأقسام" : "Departments",
                    isSelected: selectedIndex == 7,
                    onTap: () {
                      setState(() => selectedIndex = 7);
                      if (isMobile) {
                        Navigator.of(context).pop();
                      }
                    },
                  ),
                  SidebarItem(
                    icon: Icons.account_tree_rounded,
                    label: isArabic ? "شجرة الفئات" : "Category Tree",
                    isSelected: selectedIndex == 14,
                    onTap: () {
                      setState(() => selectedIndex = 14);
                      if (isMobile) {
                        Navigator.of(context).pop();
                      }
                    },
                  ),
                  SidebarItem(
                    icon: Icons.business_outlined,
                    label: isArabic ? "الشركات والعلامات" : "Companies",
                    isSelected: selectedIndex == 15,
                    onTap: () {
                      setState(() => selectedIndex = 15);
                      if (isMobile) {
                        Navigator.of(context).pop();
                      }
                    },
                  ),
                  SidebarItem(
                    icon: Icons.warehouse_outlined,
                    label: isArabic ? "إدارة المستودعات" : "Warehouses",
                    isSelected: selectedIndex == 8,
                    onTap: () {
                      setState(() => selectedIndex = 8);
                      if (isMobile) {
                        Navigator.of(context).pop();
                      }
                    },
                  ),
                  SidebarItem(
                    icon: Icons.straighten,
                    label: isArabic ? "وحدات القياس" : "Units",
                    isSelected: selectedIndex == 9,
                    onTap: () {
                      setState(() => selectedIndex = 9);
                      if (isMobile) {
                        Navigator.of(context).pop();
                      }
                    },
                  ),
                  SidebarItem(
                    icon: Icons.qr_code,
                    label: isArabic ? "الباركودات" : "Barcodes",
                    isSelected: selectedIndex == 10,
                    onTap: () {
                      setState(() => selectedIndex = 10);
                      if (isMobile) {
                        Navigator.of(context).pop();
                      }
                    },
                  ),
                ],

                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: Divider(height: 1),
                ),

                // 3. System & Administration
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Text(
                    isArabic ? "النظام والإدارة" : "System & Settings",
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.6,
                      color: AppTheme.darkPrimaryAction,
                    ),
                  ),
                ),
                SidebarItem(
                  icon: Icons.settings_outlined,
                  label: isArabic ? "الإعدادات والمستخدمين" : "Settings",
                  isSelected:
                      (selectedIndex >= 11 && selectedIndex <= 13) ||
                      selectedIndex == 16 ||
                      selectedIndex == 19 ||
                      selectedIndex == 21,
                  hasArrow: true,
                  isExpanded: isSettingsExpanded,
                  onTap: () =>
                      setState(() => isSettingsExpanded = !isSettingsExpanded),
                ),
                if (isSettingsExpanded) ...[
                  SidebarItem(
                    icon: Icons.tune_rounded,
                    label: AppLocalizations.of(context)!.settingsPageTitle,
                    isSelected: selectedIndex == 16,
                    onTap: () {
                      setState(() => selectedIndex = 16);
                      if (isMobile) {
                        Navigator.of(context).pop();
                      }
                    },
                  ),
                  SidebarItem(
                    icon: Icons.design_services_outlined,
                    label: AppLocalizations.of(context)!.docDesignerTitle,
                    isSelected: selectedIndex == 21,
                    trailing: isGuest
                        ? const Icon(
                            Icons.lock_outline,
                            size: 15,
                            color: Colors.white70,
                          )
                        : null,
                    onTap: () {
                      if (isGuest) {
                        _showGuestPromptDialog(
                          context: context,
                          title: AppLocalizations.of(context)!.docDesignerTitle,
                          message: AppLocalizations.of(
                            context,
                          )!.docDesignerReadOnlyNotice,
                        );
                      }
                      setState(() => selectedIndex = 21);
                      if (isMobile) {
                        Navigator.of(context).pop();
                      }
                    },
                  ),
                  SidebarItem(
                    icon: Icons.currency_exchange_rounded,
                    label: AppLocalizations.of(context)!.currenciesTitle,
                    isSelected: selectedIndex == 19,
                    onTap: () {
                      setState(() => selectedIndex = 19);
                      if (isMobile) {
                        Navigator.of(context).pop();
                      }
                    },
                  ),
                  SidebarItem(
                    icon: Icons.storefront_outlined,
                    label: isArabic ? "بيانات المتجر" : "Store Profile",
                    isSelected: selectedIndex == 13,
                    trailing: isGuest
                        ? const Icon(
                            Icons.lock_outline,
                            size: 15,
                            color: Colors.white70,
                          )
                        : null,
                    onTap: () {
                      if (isGuest) {
                        _showGuestPromptDialog(
                          context: context,
                          title: isArabic ? "بيانات المتجر" : "Store Profile",
                          message: isArabic
                              ? "تعديل بيانات المتجر يتطلب تسجيل الدخول بحساب مسؤول معتمد."
                              : "Managing store profile requires signing in with an administrator account.",
                        );
                      }
                      setState(() => selectedIndex = 13);
                      if (isMobile) {
                        Navigator.of(context).pop();
                      }
                    },
                  ),
                  if (canAccessUsers || isGuest)
                    SidebarItem(
                      icon: Icons.manage_accounts_outlined,
                      label: isArabic ? "إدارة المستخدمين" : "Users Management",
                      isSelected: selectedIndex == 11,
                      trailing: isGuest
                          ? const Icon(
                              Icons.lock_outline,
                              size: 15,
                              color: Colors.white70,
                            )
                          : null,
                      onTap: () {
                        if (isGuest) {
                          _showGuestPromptDialog(
                            context: context,
                            title: isArabic
                                ? "إدارة المستخدمين"
                                : "Users Management",
                            message: isArabic
                                ? "إدارة المستخدمين والصلاحيات تتطلب تسجيل الدخول بحساب مسؤول."
                                : "Managing users requires signing in with an administrator account.",
                          );
                        }
                        setState(() => selectedIndex = 11);
                        if (isMobile) {
                          Navigator.of(context).pop();
                        }
                      },
                    ),
                  SidebarItem(
                    icon: Icons.person_outline,
                    label: isArabic ? "ملفي الشخصي" : "Profile",
                    isSelected: selectedIndex == 12,
                    trailing: isGuest
                        ? const Icon(
                            Icons.lock_outline,
                            size: 15,
                            color: Colors.white70,
                          )
                        : null,
                    onTap: () {
                      if (isGuest) {
                        _showGuestPromptDialog(
                          context: context,
                          title: isArabic ? "الملف الشخصي" : "Profile",
                          message: isArabic
                              ? "الملف الشخصي متاح للمستخدمين المسجلين فقط."
                              : "User profile is only available for authenticated accounts.",
                        );
                      }
                      setState(() => selectedIndex = 12);
                      if (isMobile) {
                        Navigator.of(context).pop();
                      }
                    },
                  ),
                ],
              ],
            ),
          ),

          // Version footer
          const Divider(height: 1, color: AppTheme.sidebarBorder),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                GestureDetector(
                  onTap: () {
                    if (_packageInfo != null) {
                      _showVersionInfo();
                    }
                  },
                  child: Text(
                    _packageInfo != null
                        ? 'v${_packageInfo!.version}'
                        : 'v3.5.1',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.white70,
                      decoration: TextDecoration.underline,
                      decorationColor: Colors.white70,
                    ),
                  ),
                ),
                Flexible(
                  child: Text(
                    isArabic ? 'بكرة © 2026' : 'Bokra Retail © 2026',
                    style: const TextStyle(fontSize: 12, color: Colors.white70),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    final Widget topBar = HomeDesktopTopBar(
      selectedIndex: selectedIndex,
      onOpenSync: () => context.push('/sync'),
      onOpenNotifications: _openNotifications,
      accountMenuKey: _accountMenuTourKey,
      onOpenUpdates: _openUpdates,
      onOpenProfile: () => setState(() => selectedIndex = 12),
      onOpenSettings: () => setState(() => selectedIndex = 16),
      onOpenStoreProfile: () => setState(() => selectedIndex = 13),
      onAddStore: _openAddStore,
      onShowAppInfo: _showVersionInfo,
      onSignIn: () => context.go('/login'),
      onRegister: () => context.go('/register'),
      onSignOut: _showLogoutDialog,
    );

    final isAdmin =
        (authState?.roles.any((r) => r.toLowerCase() == 'admin') ?? false) ||
        (sessionState?.isAdmin ?? false);

    final Widget desktopMenuBar = BlocBuilder<AppUpdateCubit, AppUpdateState>(
      builder: (context, updateState) {
        return HomeDesktopMenuBar(
          selectedIndex: selectedIndex,
          isSidebarVisible: _isSidebarVisible,
          isGuest: isGuest,
          userState: userState,
          isAdmin: isAdmin,
          canAccessAccounting: canAccessAccounting,
          canAccessUsers: canAccessUsers,
          hasUpdate: updateState.hasUnskippedUpdate,
          onSelectPage: (index) => setState(() => selectedIndex = index),
          onShowSidebar: () {
            if (!_isSidebarVisible) {
              setState(() => _isSidebarVisible = true);
            }
          },
          onToggleSidebar: () =>
              setState(() => _isSidebarVisible = !_isSidebarVisible),
          onOpenSync: () => context.push('/sync'),
          onOpenNotifications: _openNotifications,
          onOpenUpdates: _openUpdates,
          onOpenProfile: () => setState(() => selectedIndex = 12),
          onOpenSettings: () => setState(() => selectedIndex = 16),
          onOpenStoreProfile: () => setState(() => selectedIndex = 13),
          onAddStore: _openAddStore,
          onOpenDocumentDesigner: () {
            if (isGuest) {
              _showGuestPromptDialog(
                context: context,
                title: AppLocalizations.of(context)!.docDesignerTitle,
                message: AppLocalizations.of(context)!.docDesignerReadOnlyNotice,
              );
            }
            setState(() => selectedIndex = 21);
          },
          onOpenOnboarding: _openOnboarding,
          onOpenKeyboardShortcuts: _openKeyboardShortcuts,
          onShowAppInfo: _showVersionInfo,
          onSignIn: () => context.go('/login'),
          onRegister: () => context.go('/register'),
          onSignOut: _showLogoutDialog,
        );
      },
    );

    return BlocListener<AppUpdateCubit, AppUpdateState>(
      listener: (context, state) {
        if (state is AppUpdateAvailable &&
            state.hasUnskippedUpdate &&
            !_hasPromptedUpdateThisSession) {
          _hasPromptedUpdateThisSession = true;
          UpdatePromptDialog.show(
            context,
            release: state.release,
            installedVersion: state.installedVersion,
          );
        }
      },
      child: Directionality(
        textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
        child: CallbackShortcuts(
          bindings: <ShortcutActivator, VoidCallback>{
            const SingleActivator(LogicalKeyboardKey.f1):
                _openKeyboardShortcuts,
            const SingleActivator(LogicalKeyboardKey.comma, control: true):
                () => setState(() => selectedIndex = 16),
            const SingleActivator(LogicalKeyboardKey.keyB, control: true):
                () => setState(() => _isSidebarVisible = !_isSidebarVisible),
            const SingleActivator(LogicalKeyboardKey.digit1, alt: true): () =>
                setState(() => selectedIndex = 0),
            const SingleActivator(LogicalKeyboardKey.digit2, alt: true): () =>
                setState(() => selectedIndex = 17),
            const SingleActivator(LogicalKeyboardKey.digit3, alt: true): () =>
                setState(() => selectedIndex = 6),
            const SingleActivator(LogicalKeyboardKey.digit4, alt: true): () =>
                setState(() => selectedIndex = 18),
          },
          child: Scaffold(
          appBar: isMobile
              ? HomeMobileAppBar(
                  selectedIndex: selectedIndex,
                  onOpenSync: () => context.push('/sync'),
                  onOpenNotifications: _openNotifications,
                  onOpenUpdates: _openUpdates,
                  onOpenProfile: () => setState(() => selectedIndex = 12),
                  onOpenSettings: () => setState(() => selectedIndex = 16),
                  onOpenStoreProfile: () => setState(() => selectedIndex = 13),
                  onAddStore: _openAddStore,
                  onShowAppInfo: _showVersionInfo,
                  onSignIn: () => context.go('/login'),
                  onRegister: () => context.go('/register'),
                  onSignOut: _showLogoutDialog,
                )
              : null,
          drawer: isMobile
              ? Drawer(child: SafeArea(child: sidebarContent))
              : null,
          body: isMobile
              ? Column(
                  children: [
                    _buildVerificationBanner(context, isArabic),
                    _buildStoreSetupBanner(context, isArabic),
                    AppIconUpdateReapplyBanner(
                      isAdmin: !isGuest && (sessionState?.isAdmin ?? false),
                    ),
                    Expanded(child: pages[selectedIndex]),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    desktopMenuBar,
                    Expanded(
                      child: Row(
                        children: [
                          if (_isSidebarVisible) sidebarContent,
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                topBar,
                                _buildVerificationBanner(context, isArabic),
                                _buildStoreSetupBanner(context, isArabic),
                                AppIconUpdateReapplyBanner(
                                  isAdmin:
                                      !isGuest &&
                                      (sessionState?.isAdmin ?? false),
                                ),
                                Expanded(child: pages[selectedIndex]),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
        ),
      ),
    );
  }

  Widget _buildVerificationBanner(BuildContext context, bool isArabic) {
    bool isEmailVerified = true;
    bool isAccountVerified = true;
    try {
      final authState = context.watch<AuthCubit>().state;
      if (authState.status == AuthStatus.authenticated) {
        isEmailVerified = authState.isEmailVerified;
        isAccountVerified = authState.isAccountVerified;
      }
    } catch (_) {}

    try {
      final currentOperator = context
          .watch<SessionCubit>()
          .state
          .currentOperator;
      if (currentOperator != null) {
        if (!currentOperator.isEmailVerified) isEmailVerified = false;
        if (!currentOperator.isAccountVerified) isAccountVerified = false;
      }
    } catch (_) {}

    if (isEmailVerified && isAccountVerified) {
      return const SizedBox.shrink();
    }

    return Container(
      key: const ValueKey('verification_notice_banner'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.warningSurface,
        border: Border(
          bottom: BorderSide(
            color: AppTheme.warning.withValues(alpha: 0.3),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, size: 20, color: AppTheme.warning),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              !isEmailVerified && !isAccountVerified
                  ? (isArabic
                        ? 'تنبيه: يُرجى تأكيد البريد الإلكتروني وتوثيق الحساب للاستفادة من كافة الصلاحيات.'
                        : 'Notice: Please verify your email and complete account verification to access full features.')
                  : (!isEmailVerified
                        ? (isArabic
                              ? 'تنبيه: يُرجى تأكيد بريدك الإلكتروني لتأمين حسابك.'
                              : 'Notice: Please verify your email address to secure your account.')
                        : (isArabic
                              ? 'تنبيه: حسابك قيد المراجعة والتوثيق.'
                              : 'Notice: Please complete your account verification.')),
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppTheme.warning,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStoreSetupBanner(BuildContext context, bool isArabic) {
    AppUserState userState = AppUserState.guest;
    try {
      userState = AppAccessGuard.getUserState(context);
    } catch (_) {}

    if (userState != AppUserState.authenticatedWithoutStore) {
      return const SizedBox.shrink();
    }

    return Container(
      key: const ValueKey('store_setup_notice_banner'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: const BoxDecoration(
        color: AppTheme.subtleSurface,
        border: Border(bottom: BorderSide(color: AppTheme.border, width: 1.5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: AppTheme.actionBlue.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.storefront_outlined,
              size: 20,
              color: AppTheme.actionBlue,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              isArabic
                  ? AppAccessGuard.storeNoticeMessageAr
                  : AppAccessGuard.storeNoticeMessageEn,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.primaryText,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(width: 12),
          ElevatedButton.icon(
            key: const ValueKey('add_store_details_banner_button'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.actionBlue,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(BkRadius.md),
              ),
            ),
            onPressed: () {
              try {
                context.push('/create-store', extra: '/home');
              } catch (_) {
                context.go('/create-store');
              }
            },
            icon: const Icon(Icons.add_business_outlined, size: 16),
            label: Text(
              isArabic
                  ? AppAccessGuard.storeNoticeButtonAr
                  : AppAccessGuard.storeNoticeButtonEn,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}
