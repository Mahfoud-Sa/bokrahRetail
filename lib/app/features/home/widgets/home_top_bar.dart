import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/core/auth/app_access_guard.dart';
import 'package:bokrah_retailer/app/features/auth/presentation/cubits/auth_cubit.dart';
import 'package:bokrah_retailer/app/features/auth/presentation/cubits/auth_state.dart';
import 'package:bokrah_retailer/app/features/autoUpdate/presentation/cubits/app_update_cubit.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/cubits/settings_cubit.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/cubits/settings_state.dart';
import 'package:bokrah_retailer/app/features/sync/presentation/cubits/sync_cubit.dart';
import 'package:bokrah_retailer/app/features/sync/presentation/cubits/sync_state.dart';
import 'package:bokrah_retailer/app/features/sync/presentation/widgets/sync_status_badge.dart';
import 'package:bokrah_retailer/app/features/users/presentation/utils/profile_image_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Resolved navigation metadata for a page in [HomePage].
class HomePageMeta {
  final String section;
  final String title;
  final IconData icon;

  const HomePageMeta({
    required this.section,
    required this.title,
    required this.icon,
  });

  static HomePageMeta resolve(
    BuildContext context,
    int index, {
    required bool isArabic,
  }) {
    final l10n = AppLocalizations.of(context);
    final salesPurchases =
        l10n?.menuBarSalesPurchases ??
        (isArabic ? 'المبيعات والمشتريات' : 'Sales & Purchases');
    final accounting =
        l10n?.sectionAccounting ??
        (isArabic ? 'المحاسبة والمالية' : 'Accounting & Finance');
    final inventory =
        l10n?.sectionInventory ??
        (isArabic ? 'المخزون والعمليات' : 'Inventory & Operations');
    final system =
        l10n?.sectionSystem ??
        (isArabic ? 'النظام والإدارة' : 'System & Settings');

    final section = switch (index) {
      17 || 18 || 20 => salesPurchases,
      >= 0 && <= 5 => accounting,
      (>= 6 && <= 10) || 14 || 15 => inventory,
      (>= 11 && <= 13) || 16 || 19 || 21 => system,
      _ => accounting,
    };

    final title = _pageTitle(l10n, index, isArabic);
    final icon = _pageIcon(index);

    return HomePageMeta(section: section, title: title, icon: icon);
  }

  static String _pageTitle(AppLocalizations? l10n, int index, bool isArabic) {
    if (isArabic) {
      return switch (index) {
        0 => 'لوحة التحكم المحاسبية',
        1 => 'المبيعات والمعاملات',
        2 => 'القيود اليومية',
        3 => 'إدارة الفواتير',
        4 => 'شجرة الحسابات',
        5 => 'التقارير المالية',
        6 => 'قائمة العناصر',
        7 => 'إدارة الأقسام',
        8 => 'إدارة المستودعات',
        9 => 'وحدات القياس',
        10 => 'إدارة الباركودات',
        11 => 'إدارة المستخدمين',
        12 => 'الملف الشخصي',
        13 => 'بيانات المتجر',
        14 => 'شجرة الفئات',
        15 => 'إدارة الشركات والعلامات',
        16 => l10n?.settingsPageTitle ?? 'الإعدادات والمظهر',
        17 => l10n?.posTitle ?? 'نقطة البيع',
        18 => l10n?.purchaseInvoicesTitle ?? 'فواتير المشتريات',
        19 => l10n?.currenciesTitle ?? 'العملات',
        20 => l10n?.suppliersTitle ?? 'الموردون',
        21 => l10n?.docDesignerTitle ?? 'مصمم المستندات والقوالب',
        _ => l10n?.appName ?? 'بكرة للمحاسبة',
      };
    }
    return switch (index) {
      0 => 'Accounting Dashboard',
      1 => 'Sales & Transactions',
      2 => 'Journal Entries',
      3 => 'Invoice Management',
      4 => 'Chart of Accounts',
      5 => 'Financial Reports',
      6 => 'Items Catalogue',
      7 => 'Departments Management',
      8 => 'Warehouse Management',
      9 => 'Units of Measure',
      10 => 'Barcode Management',
      11 => 'User Management',
      12 => 'My Profile',
      13 => 'Store Profile',
      14 => 'Category Tree',
      15 => 'Companies & Brands',
      16 => l10n?.settingsPageTitle ?? 'Settings & Appearance',
      17 => l10n?.posTitle ?? 'Point of Sale',
      18 => l10n?.purchaseInvoicesTitle ?? 'Purchase Invoices',
      19 => l10n?.currenciesTitle ?? 'Currencies',
      20 => l10n?.suppliersTitle ?? 'Suppliers',
      21 => l10n?.docDesignerTitle ?? 'Document Designer & Templates',
      _ => l10n?.appName ?? 'Bokrah Accounting',
    };
  }

  static IconData _pageIcon(int index) {
    return switch (index) {
      0 => Icons.dashboard_outlined,
      1 => Icons.receipt_long_outlined,
      2 => Icons.edit_note_outlined,
      3 => Icons.description_outlined,
      4 => Icons.account_tree_outlined,
      5 => Icons.analytics_outlined,
      6 => Icons.inventory_2_outlined,
      7 => Icons.domain_outlined,
      8 => Icons.warehouse_outlined,
      9 => Icons.straighten_outlined,
      10 => Icons.qr_code_outlined,
      11 => Icons.manage_accounts_outlined,
      12 => Icons.person_outline,
      13 => Icons.storefront_outlined,
      14 => Icons.account_tree_rounded,
      15 => Icons.business_outlined,
      16 => Icons.tune_rounded,
      17 => Icons.point_of_sale_outlined,
      18 => Icons.local_shipping_outlined,
      19 => Icons.currency_exchange_rounded,
      20 => Icons.store_mall_directory_outlined,
      21 => Icons.design_services_outlined,
      _ => Icons.circle_outlined,
    };
  }
}

/// Calm Fluent page context header (44px) for [HomePage] on desktop.
///
/// - Start: Page icon, section breadcrumb, and current page title ([HomePageMeta]).
/// - End: Progressive-disclosure [SyncStatusBadge] (hidden for guests).
///
/// Global system & account utilities (updates, notifications, account menu) live
/// in the merged Fluent top bar ([HomeDesktopMenuBar]).
class HomeDesktopTopBar extends StatelessWidget {
  final int selectedIndex;
  final VoidCallback onOpenSync;

  const HomeDesktopTopBar({
    super.key,
    required this.selectedIndex,
    required this.onOpenSync,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = BkThemeTokens.of(context);
    final settingsState = context.watch<SettingsCubit>().state;
    final isArabic = settingsState.locale.languageCode == 'ar';
    final meta = HomePageMeta.resolve(
      context,
      selectedIndex,
      isArabic: isArabic,
    );

    AuthState? authState;
    try {
      authState = context.watch<AuthCubit>().state;
    } catch (_) {}
    final isGuest = authState?.isGuest ?? false;

    return Container(
      key: const ValueKey('home_desktop_top_bar'),
      height: 44,
      padding: const EdgeInsetsDirectional.symmetric(horizontal: BkSpace.lg),
      decoration: BoxDecoration(
        color: tokens['surface']!,
        border: Border(
          bottom: BorderSide(
            color: tokens['border']!,
            width: BkBorderWidth.hairline,
          ),
        ),
      ),
      child: Row(
        children: [
          // Start — Page Context
          Expanded(child: _PageContextBreadcrumb(meta: meta)),

          // End — Sync Status (hidden for guests)
          if (!isGuest) ...[
            const SizedBox(width: BkSpace.md),
            BlocBuilder<SyncCubit, SyncState>(
              builder: (context, syncState) {
                return SyncStatusBadge(
                  syncState: syncState,
                  display: SyncStatusDisplay.header,
                  onTap: onOpenSync,
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

/// Compact mobile workspace header (56px height) with at most 3 icon actions:
/// 1. Compact Sync Indicator (hidden for guests)
/// 2. Notifications
/// 3. User Account Menu (includes auth actions for guests and update item when available)
class HomeMobileAppBar extends StatelessWidget implements PreferredSizeWidget {
  final int selectedIndex;
  final VoidCallback onOpenSync;
  final VoidCallback onOpenNotifications;
  final VoidCallback onOpenUpdates;
  final VoidCallback onOpenProfile;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenStoreProfile;
  final VoidCallback onAddStore;
  final VoidCallback onShowAppInfo;
  final VoidCallback onSignIn;
  final VoidCallback onRegister;
  final VoidCallback onSignOut;

  const HomeMobileAppBar({
    super.key,
    required this.selectedIndex,
    required this.onOpenSync,
    required this.onOpenNotifications,
    required this.onOpenUpdates,
    required this.onOpenProfile,
    required this.onOpenSettings,
    required this.onOpenStoreProfile,
    required this.onAddStore,
    required this.onShowAppInfo,
    required this.onSignIn,
    required this.onRegister,
    required this.onSignOut,
  });

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  Widget build(BuildContext context) {
    final tokens = BkThemeTokens.of(context);
    final isArabic =
        context.watch<SettingsCubit>().state.locale.languageCode == 'ar';
    final meta = HomePageMeta.resolve(
      context,
      selectedIndex,
      isArabic: isArabic,
    );

    AuthState? authState;
    try {
      authState = context.watch<AuthCubit>().state;
    } catch (_) {}
    final isGuest = authState?.isGuest ?? false;

    bool hasUpdate = false;
    try {
      hasUpdate = context.watch<AppUpdateCubit>().state.hasUnskippedUpdate;
    } catch (_) {}

    return AppBar(
      toolbarHeight: 56,
      backgroundColor: tokens['surface']!,
      foregroundColor: tokens['text']!,
      surfaceTintColor: Colors.transparent,
      elevation: BkElevation.flat,
      titleSpacing: BkSpace.xs,
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(BkBorderWidth.hairline),
        child: Container(
          height: BkBorderWidth.hairline,
          color: tokens['border']!,
        ),
      ),
      title: Text(
        meta.title,
        style: TextStyle(
          fontSize: BkFontSize.body,
          fontWeight: FontWeight.w700,
          color: tokens['text']!,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      actions: [
        if (!isGuest)
          BlocBuilder<SyncCubit, SyncState>(
            builder: (context, syncState) {
              return SyncStatusBadge(
                syncState: syncState,
                display: SyncStatusDisplay.compactIcon,
                onTap: onOpenSync,
              );
            },
          ),
        const SizedBox(width: BkSpace.xs),
        _HeaderIconButton(
          tooltip:
              AppLocalizations.of(context)?.notifications ??
              (isArabic ? 'الإشعارات' : 'Notifications'),
          icon: Icons.notifications_outlined,
          onPressed: onOpenNotifications,
        ),
        const SizedBox(width: BkSpace.xs),
        Padding(
          padding: const EdgeInsetsDirectional.only(end: BkSpace.sm),
          child: HomeUserAccountMenu(
            isMobile: true,
            isGuest: isGuest,
            hasUpdate: hasUpdate,
            onOpenUpdates: onOpenUpdates,
            onOpenProfile: onOpenProfile,
            onOpenSettings: onOpenSettings,
            onOpenStoreProfile: onOpenStoreProfile,
            onAddStore: onAddStore,
            onShowAppInfo: onShowAppInfo,
            onSignIn: onSignIn,
            onRegister: onRegister,
            onSignOut: onSignOut,
          ),
        ),
      ],
    );
  }
}

class _PageContextBreadcrumb extends StatelessWidget {
  final HomePageMeta meta;

  const _PageContextBreadcrumb({required this.meta});

  @override
  Widget build(BuildContext context) {
    final tokens = BkThemeTokens.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: colorScheme.primary.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(BkRadius.sm),
          ),
          alignment: Alignment.center,
          child: Icon(
            meta.icon,
            size: BkIconSize.small + 2,
            color: colorScheme.primary,
          ),
        ),
        const SizedBox(width: BkSpace.sm),
        Flexible(
          flex: 1,
          fit: FlexFit.loose,
          child: Text(
            meta.section,
            style: TextStyle(
              fontSize: BkFontSize.small,
              fontWeight: FontWeight.w500,
              color: tokens['muted']!,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: BkSpace.xs),
          child: Icon(
            isRtl ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
            size: BkIconSize.small,
            color: tokens['muted']!.withValues(alpha: 0.7),
          ),
        ),
        Flexible(
          flex: 2,
          fit: FlexFit.loose,
          child: Text(
            meta.title,
            style: TextStyle(
              fontSize: BkFontSize.body,
              fontWeight: FontWeight.w600,
              color: tokens['text']!,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  const _HeaderIconButton({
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
        width: 36,
        height: 36,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(BkRadius.md),
          child: InkWell(
            onTap: onPressed,
            splashFactory: InkRipple.splashFactory,
            borderRadius: BorderRadius.circular(BkRadius.md),
            hoverColor: tokens['surfaceAlt']!,
            child: Icon(icon, size: BkIconSize.medium, color: tokens['text']!),
          ),
        ),
      ),
    );
  }
}

/// Unified personal control center anchored at the directional end of the shell.
///
/// Supports authenticated and guest modes, compact presentation for the 42px
/// Fluent desktop menu bar ([compact]), and renders Appearance and Language
/// submenus directly via [MenuAnchor] + [SubmenuButton].
class HomeUserAccountMenu extends StatelessWidget {
  final bool isMobile;
  final bool isGuest;
  final bool compact;
  final bool showLabel;
  final bool hasUpdate;
  final VoidCallback? onOpenUpdates;
  final VoidCallback onOpenProfile;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenStoreProfile;
  final VoidCallback onAddStore;
  final VoidCallback onShowAppInfo;
  final VoidCallback onSignIn;
  final VoidCallback onRegister;
  final VoidCallback onSignOut;

  const HomeUserAccountMenu({
    super.key,
    required this.isMobile,
    required this.isGuest,
    this.compact = false,
    this.showLabel = true,
    this.hasUpdate = false,
    this.onOpenUpdates,
    required this.onOpenProfile,
    required this.onOpenSettings,
    required this.onOpenStoreProfile,
    required this.onAddStore,
    required this.onShowAppInfo,
    required this.onSignIn,
    required this.onRegister,
    required this.onSignOut,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = BkThemeTokens.of(context);
    final settingsState = context.watch<SettingsCubit>().state;
    final isArabic = settingsState.locale.languageCode == 'ar';

    if (isGuest) {
      return _buildGuestControls(
        context,
        l10n: l10n,
        tokens: tokens,
        settingsState: settingsState,
        isArabic: isArabic,
      );
    }

    AuthState? authState;
    try {
      authState = context.watch<AuthCubit>().state;
    } catch (_) {}

    AppUserState userState = AppUserState.authenticatedWithStore;
    try {
      userState = AppAccessGuard.getUserState(context);
    } catch (_) {}

    final authUserName = authState?.userName?.trim() ?? '';
    final authEmail = authState?.email.trim() ?? '';
    final displayName = authUserName.isNotEmpty
        ? authUserName
        : (authEmail.isNotEmpty ? authEmail : (isArabic ? 'المستخدم' : 'User'));
    final roleLabel = (authState != null && authState.roles.isNotEmpty)
        ? authState.roles.first
        : '';
    final initials = _initialsFor(displayName);
    final avatarImage = resolveProfileImageProvider(
      localBytes: authState?.profileImageBytes,
      profilePicture: authState?.profilePicture,
    );

    return MenuAnchor(
      alignmentOffset: const Offset(0, 6),
      style: _menuStyle(tokens),
      menuChildren: [
        // Header: Avatar + Name + Role
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: BkSpace.md,
            vertical: BkSpace.sm,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              BkAvatar(
                label: displayName,
                initials: initials,
                image: avatarImage,
                size: 36,
              ),
              const SizedBox(width: BkSpace.sm),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 180),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      displayName,
                      style: TextStyle(
                        fontSize: BkFontSize.small,
                        fontWeight: FontWeight.w600,
                        color: tokens['text']!,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (roleLabel.isNotEmpty)
                      Text(
                        roleLabel,
                        style: TextStyle(
                          fontSize: BkFontSize.caption,
                          color: tokens['muted']!,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),

        // Account section
        if (userState == AppUserState.authenticatedWithoutStore)
          MenuItemButton(
            leadingIcon: Icon(
              Icons.add_business_outlined,
              size: BkIconSize.small + 2,
              color: Theme.of(context).colorScheme.primary,
            ),
            onPressed: onAddStore,
            child: Text(
              isArabic
                  ? AppAccessGuard.storeNoticeButtonAr
                  : AppAccessGuard.storeNoticeButtonEn,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
        MenuItemButton(
          key: const ValueKey('header_account_profile_item'),
          leadingIcon: const Icon(
            Icons.person_outline,
            size: BkIconSize.small + 2,
          ),
          onPressed: onOpenProfile,
          child: Text(
            l10n?.myProfile ?? (isArabic ? 'ملفي الشخصي' : 'My Profile'),
          ),
        ),
        if ((authState?.roles.any((r) => r.toLowerCase() == 'admin') ??
                false) ||
            userState == AppUserState.authenticatedWithStore)
          MenuItemButton(
            key: const ValueKey('header_account_store_profile_item'),
            leadingIcon: const Icon(
              Icons.storefront_outlined,
              size: BkIconSize.small + 2,
            ),
            onPressed: onOpenStoreProfile,
            child: Text(
              l10n?.storeProfile ??
                  (isArabic ? 'بيانات المتجر' : 'Store Profile'),
            ),
          ),
        MenuItemButton(
          key: const ValueKey('header_account_settings_item'),
          leadingIcon: const Icon(
            Icons.tune_rounded,
            size: BkIconSize.small + 2,
          ),
          onPressed: onOpenSettings,
          child: Text(l10n?.settings ?? (isArabic ? 'الإعدادات' : 'Settings')),
        ),
        const Divider(height: 1),

        // Preferences section (Appearance & Language submenus)
        _buildAppearanceSubmenu(context, l10n, tokens, settingsState, isArabic),
        _buildLanguageSubmenu(context, l10n, tokens, settingsState, isArabic),
        const Divider(height: 1),

        // Application section
        if (isMobile && hasUpdate && onOpenUpdates != null)
          MenuItemButton(
            key: const ValueKey('mobile_update_menu_item'),
            leadingIcon: Icon(
              Icons.system_update_alt_rounded,
              size: BkIconSize.small + 2,
              color: tokens['info']!,
            ),
            onPressed: onOpenUpdates,
            child: Text(
              l10n?.updateAvailable ??
                  (isArabic ? 'تحديث جديد' : 'Update Available'),
              style: TextStyle(
                color: tokens['info']!,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        MenuItemButton(
          leadingIcon: const Icon(
            Icons.info_outline,
            size: BkIconSize.small + 2,
          ),
          onPressed: onShowAppInfo,
          child: Text(
            l10n?.appInformation ??
                (isArabic ? 'معلومات التطبيق' : 'App Information'),
          ),
        ),
        const Divider(height: 1),

        // Final section: Sign Out
        MenuItemButton(
          key: const ValueKey('header_account_sign_out_item'),
          leadingIcon: Icon(
            Icons.logout_rounded,
            size: BkIconSize.small + 2,
            color: tokens['danger']!,
          ),
          onPressed: onSignOut,
          child: Text(
            l10n?.signOut ?? (isArabic ? 'تسجيل الخروج' : 'Sign Out'),
            style: TextStyle(
              color: tokens['danger']!,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
      builder: (context, controller, child) {
        final isCompactDesktop = compact && !isMobile;
        final avatarSize = isCompactDesktop ? 28.0 : 36.0;
        final triggerRadius = BorderRadius.circular(
          isCompactDesktop ? BkRadius.sm : BkRadius.md,
        );
        final hoverColor = isCompactDesktop
            ? tokens['text']!.withValues(alpha: 0.06)
            : tokens['surfaceAlt']!;

        final avatarWidget = DefaultTextStyle.merge(
          style: isCompactDesktop
              ? const TextStyle(fontSize: BkFontSize.caption - 1, height: 1.0)
              : const TextStyle(),
          child: Container(
            decoration: isCompactDesktop
                ? BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: tokens['border']!,
                      width: BkBorderWidth.hairline,
                    ),
                  )
                : null,
            child: BkAvatar(
              label: displayName,
              initials: initials,
              image: avatarImage,
              size: avatarSize,
            ),
          ),
        );

        return Tooltip(
          message: l10n?.accountMenuTooltip ?? displayName,
          child: Material(
            color: Colors.transparent,
            borderRadius: triggerRadius,
            child: InkWell(
              key: const ValueKey('header_user_menu_trigger'),
              splashFactory: InkRipple.splashFactory,
              onTap: () =>
                  controller.isOpen ? controller.close() : controller.open(),
              borderRadius: triggerRadius,
              hoverColor: hoverColor,
              child: ConstrainedBox(
                constraints: isCompactDesktop
                    ? const BoxConstraints(minWidth: 32, minHeight: 32)
                    : const BoxConstraints(),
                child: Padding(
                  padding: EdgeInsetsDirectional.symmetric(
                    horizontal: isMobile
                        ? 0
                        : (isCompactDesktop
                              ? (showLabel ? BkSpace.xs + 2 : 2)
                              : BkSpace.xs),
                    vertical: 2,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (!isMobile && isCompactDesktop && showLabel) ...[
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 130),
                          child: Text(
                            displayName,
                            style: TextStyle(
                              fontSize: BkFontSize.small,
                              fontWeight: FontWeight.w500,
                              color: tokens['text']!,
                              height: 1.2,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: BkSpace.xs + 2),
                      ] else if (!isMobile && !isCompactDesktop) ...[
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 130),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                displayName,
                                style: TextStyle(
                                  fontSize: BkFontSize.small,
                                  fontWeight: FontWeight.w600,
                                  color: tokens['text']!,
                                  height: 1.2,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (roleLabel.isNotEmpty)
                                Text(
                                  roleLabel,
                                  style: TextStyle(
                                    fontSize: BkFontSize.caption - 1,
                                    color: tokens['muted']!,
                                    height: 1.2,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: BkSpace.sm),
                      ],
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          avatarWidget,
                          if (isMobile && hasUpdate)
                            PositionedDirectional(
                              end: 0,
                              top: 0,
                              child: Container(
                                width: 9,
                                height: 9,
                                decoration: BoxDecoration(
                                  color: Theme.of(context).colorScheme.error,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: tokens['surface']!,
                                    width: 1.5,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildGuestControls(
    BuildContext context, {
    required AppLocalizations? l10n,
    required Map<String, Color> tokens,
    required SettingsState settingsState,
    required bool isArabic,
  }) {
    final menu = MenuAnchor(
      alignmentOffset: const Offset(0, 6),
      style: _menuStyle(tokens),
      menuChildren: [
        if (isMobile)
          MenuItemButton(
            key: const ValueKey('mobile_guest_login_item'),
            leadingIcon: Icon(
              Icons.login_rounded,
              size: BkIconSize.small + 2,
              color: Theme.of(context).colorScheme.primary,
            ),
            onPressed: onSignIn,
            child: Text(
              l10n?.signIn ?? (isArabic ? 'تسجيل الدخول' : 'Sign In'),
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ),
        MenuItemButton(
          key: const ValueKey('header_register_menu_item'),
          leadingIcon: const Icon(
            Icons.person_add_outlined,
            size: BkIconSize.small + 2,
          ),
          onPressed: onRegister,
          child: Text(
            l10n?.createAccount ?? (isArabic ? 'إنشاء حساب' : 'Create Account'),
          ),
        ),
        const Divider(height: 1),
        _buildAppearanceSubmenu(context, l10n, tokens, settingsState, isArabic),
        _buildLanguageSubmenu(context, l10n, tokens, settingsState, isArabic),
        const Divider(height: 1),
        if (isMobile && hasUpdate && onOpenUpdates != null)
          MenuItemButton(
            key: const ValueKey('mobile_update_menu_item'),
            leadingIcon: Icon(
              Icons.system_update_alt_rounded,
              size: BkIconSize.small + 2,
              color: tokens['info']!,
            ),
            onPressed: onOpenUpdates,
            child: Text(
              l10n?.updateAvailable ??
                  (isArabic ? 'تحديث جديد' : 'Update Available'),
              style: TextStyle(
                color: tokens['info']!,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        MenuItemButton(
          leadingIcon: const Icon(
            Icons.info_outline,
            size: BkIconSize.small + 2,
          ),
          onPressed: onShowAppInfo,
          child: Text(
            l10n?.appInformation ??
                (isArabic ? 'معلومات التطبيق' : 'App Information'),
          ),
        ),
      ],
      builder: (context, controller, child) {
        final isCompactDesktop = compact && !isMobile;
        final buttonDimension = isCompactDesktop ? 32.0 : 36.0;
        final iconSize = isCompactDesktop
            ? BkIconSize.small + 2
            : BkIconSize.medium;
        return Tooltip(
          message:
              l10n?.accountMenuTooltip ??
              (isArabic ? 'قائمة الحساب' : 'Account menu'),
          child: SizedBox(
            width: buttonDimension,
            height: buttonDimension,
            child: Material(
              color: isCompactDesktop
                  ? tokens['surface']!
                  : tokens['surfaceAlt']!,
              shape: CircleBorder(
                side: isCompactDesktop
                    ? BorderSide(
                        color: tokens['border']!,
                        width: BkBorderWidth.hairline,
                      )
                    : BorderSide.none,
              ),
              child: InkWell(
                key: const ValueKey('header_guest_menu_trigger'),
                splashFactory: InkRipple.splashFactory,
                customBorder: const CircleBorder(),
                hoverColor: isCompactDesktop
                    ? tokens['text']!.withValues(alpha: 0.06)
                    : null,
                onTap: () =>
                    controller.isOpen ? controller.close() : controller.open(),
                child: Icon(
                  Icons.person_outline_rounded,
                  size: iconSize,
                  color: tokens['text']!,
                ),
              ),
            ),
          ),
        );
      },
    );

    if (isMobile) {
      return menu;
    }

    final isCompactDesktop = compact;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: isCompactDesktop ? 30 : 36,
          child: FilledButton.icon(
            key: const ValueKey('header_login_button'),
            style: FilledButton.styleFrom(
              minimumSize: Size(0, isCompactDesktop ? 30 : 36),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: isCompactDesktop
                  ? VisualDensity.compact
                  : VisualDensity.standard,
              padding: EdgeInsets.symmetric(
                horizontal: isCompactDesktop ? BkSpace.sm + 2 : BkSpace.md,
                vertical: 0,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(
                  isCompactDesktop ? BkRadius.sm : BkRadius.md,
                ),
              ),
            ),
            onPressed: onSignIn,
            icon: Icon(
              Icons.login_rounded,
              size: isCompactDesktop ? BkIconSize.small - 1 : BkIconSize.small,
            ),
            label: Text(
              l10n?.signIn ?? (isArabic ? 'تسجيل الدخول' : 'Sign In'),
              style: TextStyle(
                fontSize: isCompactDesktop
                    ? BkFontSize.caption
                    : BkFontSize.small,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        SizedBox(width: isCompactDesktop ? BkSpace.xs + 2 : BkSpace.sm),
        menu,
      ],
    );
  }

  Widget _buildAppearanceSubmenu(
    BuildContext context,
    AppLocalizations? l10n,
    Map<String, Color> tokens,
    SettingsState settingsState,
    bool isArabic,
  ) {
    final current = settingsState.bkThemeMode;
    final primary = Theme.of(context).colorScheme.primary;

    return SubmenuButton(
      leadingIcon: Icon(switch (current) {
        BkThemeMode.light => Icons.light_mode_outlined,
        BkThemeMode.dark => Icons.dark_mode_outlined,
        BkThemeMode.highContrast => Icons.contrast_rounded,
      }, size: BkIconSize.small + 2),
      menuStyle: _menuStyle(tokens),
      menuChildren: [
        _themeOption(
          context,
          mode: BkThemeMode.light,
          current: current,
          label: l10n?.settingsThemeLight ?? (isArabic ? 'فاتح' : 'Light'),
          icon: Icons.light_mode_outlined,
          primary: primary,
        ),
        _themeOption(
          context,
          mode: BkThemeMode.dark,
          current: current,
          label: l10n?.settingsThemeDark ?? (isArabic ? 'داكن' : 'Dark'),
          icon: Icons.dark_mode_outlined,
          primary: primary,
        ),
        _themeOption(
          context,
          mode: BkThemeMode.highContrast,
          current: current,
          label:
              l10n?.settingsThemeHighContrast ??
              (isArabic ? 'تباين عالٍ' : 'High Contrast'),
          icon: Icons.contrast_rounded,
          primary: primary,
        ),
      ],
      child: Text(l10n?.appearance ?? (isArabic ? 'المظهر' : 'Appearance')),
    );
  }

  Widget _themeOption(
    BuildContext context, {
    required BkThemeMode mode,
    required BkThemeMode current,
    required String label,
    required IconData icon,
    required Color primary,
  }) {
    final selected = mode == current;
    return MenuItemButton(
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

  Widget _buildLanguageSubmenu(
    BuildContext context,
    AppLocalizations? l10n,
    Map<String, Color> tokens,
    SettingsState settingsState,
    bool isArabic,
  ) {
    final currentCode = settingsState.locale.languageCode;
    final primary = Theme.of(context).colorScheme.primary;

    return SubmenuButton(
      leadingIcon: const Icon(
        Icons.language_rounded,
        size: BkIconSize.small + 2,
      ),
      menuStyle: _menuStyle(tokens),
      menuChildren: [
        _languageOption(
          context,
          code: 'ar',
          currentCode: currentCode,
          label: l10n?.settingsLanguageArabic ?? 'العربية',
          primary: primary,
        ),
        _languageOption(
          context,
          code: 'en',
          currentCode: currentCode,
          label: l10n?.settingsLanguageEnglish ?? 'English',
          primary: primary,
        ),
      ],
      child: Text(
        l10n?.settingsLanguageLabel ?? (isArabic ? 'اللغة' : 'Language'),
      ),
    );
  }

  Widget _languageOption(
    BuildContext context, {
    required String code,
    required String currentCode,
    required String label,
    required Color primary,
  }) {
    final selected = code == currentCode;
    return MenuItemButton(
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

  MenuStyle _menuStyle(Map<String, Color> tokens) {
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

  static String _initialsFor(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'U';
    if (parts.length == 1) {
      return parts.first.characters.take(2).toString().toUpperCase();
    }
    return '${parts.first.characters.first}${parts.last.characters.first}'
        .toUpperCase();
  }
}
