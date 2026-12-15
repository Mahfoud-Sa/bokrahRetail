import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/app_config.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/config/theme.dart';
import 'package:bokrah_retailer/app/core/auth/app_access_guard.dart';
import 'package:bokrah_retailer/app/core/widgets/widgets.dart';
import 'package:bokrah_retailer/app/features/auth/presentation/cubits/auth_cubit.dart';
import 'package:bokrah_retailer/app/features/auth/presentation/cubits/auth_state.dart';
import 'package:bokrah_retailer/app/features/autoUpdate/presentation/app_update_screen.dart';
import 'package:bokrah_retailer/app/features/autoUpdate/presentation/cubits/app_update_cubit.dart';
import 'package:bokrah_retailer/app/features/currencies/presentation/cubits/currency_cubit.dart';
import 'package:bokrah_retailer/app/features/currencies/presentation/pages/currencies_page.dart';
import 'package:bokrah_retailer/app/features/document_designer/presentation/cubits/document_designer_cubit.dart';
import 'package:bokrah_retailer/app/features/document_designer/presentation/pages/document_designer_page.dart';
import 'package:bokrah_retailer/app/features/home/widgets/home_help_menu.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/cubits/app_icon_cubit.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/cubits/settings_cubit.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/cubits/settings_state.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/pages/settings_page.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/widgets/app_brand_icon.dart';
import 'package:bokrah_retailer/app/features/store/data/models/store_entity.dart';
import 'package:bokrah_retailer/app/features/store/presentation/cubits/store_cubit.dart';
import 'package:bokrah_retailer/app/features/store/presentation/cubits/store_state.dart';
import 'package:bokrah_retailer/app/features/store/presentation/pages/store_info_page.dart';
import 'package:bokrah_retailer/app/features/sync/presentation/cubits/sync_cubit.dart';
import 'package:bokrah_retailer/app/features/sync/presentation/cubits/sync_state.dart';
import 'package:bokrah_retailer/app/features/sync/presentation/pages/sync_status_page.dart';
import 'package:bokrah_retailer/app/features/sync/presentation/widgets/sync_status_badge.dart';
import 'package:bokrah_retailer/app/features/users/presentation/cubits/session_cubit.dart';
import 'package:bokrah_retailer/app/features/users/presentation/pages/profile_page.dart';
import 'package:bokrah_retailer/app/features/users/presentation/pages/users_page.dart';
import 'package:bokrah_retailer/app/features/users/presentation/utils/profile_image_provider.dart';
import 'package:bokrah_retailer/app/initialzation_dependencies.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Opens the full-workspace Microsoft Office Backstage View for the operator
/// account, triggered from the top bar, menu bar, shortcuts, or utility badges.
Future<void> showHomeAccountBackstage(
  BuildContext context, {
  required bool isMobile,
  required bool isGuest,
  bool hasUpdate = false,
  bool? canAccessUsers,
  String? initialTabId,
  PackageInfo? packageInfo,
  VoidCallback? onOpenUpdates,
  VoidCallback? onOpenOnboarding,
  required VoidCallback onAddStore,
  required VoidCallback onSignIn,
  required VoidCallback onRegister,
  required VoidCallback onSignOut,
  WidgetBuilder? profileBuilder,
  WidgetBuilder? storeProfileBuilder,
  WidgetBuilder? usersBuilder,
  WidgetBuilder? currenciesBuilder,
  WidgetBuilder? settingsBuilder,
  WidgetBuilder? documentDesignerBuilder,
  WidgetBuilder? syncBuilder,
}) {
  return showAppBackstageView<void>(
    context,
    builder: (routeContext) => HomeAccountBackstage(
      isMobile: isMobile,
      isGuest: isGuest,
      hasUpdate: hasUpdate,
      canAccessUsers: canAccessUsers,
      initialTabId: initialTabId,
      packageInfo: packageInfo,
      onOpenUpdates: onOpenUpdates,
      onOpenOnboarding: onOpenOnboarding,
      onAddStore: onAddStore,
      onSignIn: onSignIn,
      onRegister: onRegister,
      onSignOut: onSignOut,
      profileBuilder: profileBuilder,
      storeProfileBuilder: storeProfileBuilder,
      usersBuilder: usersBuilder,
      currenciesBuilder: currenciesBuilder,
      settingsBuilder: settingsBuilder,
      documentDesignerBuilder: documentDesignerBuilder,
      syncBuilder: syncBuilder,
    ),
  );
}

/// Full-workspace Account Backstage View modeled after Microsoft Office
/// Backstage View (ADR-0010).
///
/// Covers the workspace without destroying underlying active state (such as
/// an open POS cart or invoice form) and exposes out-of-canvas account, store,
/// administration, workstation, sync, help, and application views.
class HomeAccountBackstage extends StatelessWidget {
  static const String accountTabId = 'account';
  static const String profileTabId = 'profile';
  static const String storeProfileTabId = 'store_profile';
  static const String usersTabId = 'users';
  static const String currenciesTabId = 'currencies';
  static const String settingsTabId = 'settings';
  static const String printersTemplatesTabId = 'printers_templates';
  static const String syncTabId = 'sync';
  static const String helpTabId = 'help';
  static const String aboutTabId = 'about';

  final bool isMobile;
  final bool isGuest;
  final bool hasUpdate;
  final bool? canAccessUsers;
  final String? initialTabId;
  final PackageInfo? packageInfo;
  final VoidCallback? onOpenUpdates;
  final VoidCallback? onOpenOnboarding;
  final VoidCallback onAddStore;
  final VoidCallback onSignIn;
  final VoidCallback onRegister;
  final VoidCallback onSignOut;
  final WidgetBuilder? profileBuilder;
  final WidgetBuilder? storeProfileBuilder;
  final WidgetBuilder? usersBuilder;
  final WidgetBuilder? currenciesBuilder;
  final WidgetBuilder? settingsBuilder;
  final WidgetBuilder? documentDesignerBuilder;
  final WidgetBuilder? syncBuilder;

  const HomeAccountBackstage({
    super.key,
    required this.isMobile,
    required this.isGuest,
    this.hasUpdate = false,
    this.canAccessUsers,
    this.initialTabId,
    this.packageInfo,
    this.onOpenUpdates,
    this.onOpenOnboarding,
    required this.onAddStore,
    required this.onSignIn,
    required this.onRegister,
    required this.onSignOut,
    this.profileBuilder,
    this.storeProfileBuilder,
    this.usersBuilder,
    this.currenciesBuilder,
    this.settingsBuilder,
    this.documentDesignerBuilder,
    this.syncBuilder,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final settingsState = context.watch<SettingsCubit>().state;
    final isArabic = settingsState.locale.languageCode == 'ar';

    AuthState? authState;
    try {
      authState = context.watch<AuthCubit>().state;
    } catch (_) {}

    StoreState? storeState;
    try {
      storeState = context.watch<StoreCubit>().state;
    } catch (_) {}

    bool hasSyncCubit = false;
    try {
      context.read<SyncCubit>();
      hasSyncCubit = true;
    } catch (_) {}

    bool hasAppUpdateCubit = false;
    bool liveHasUpdate = hasUpdate;
    try {
      final updateState = context.watch<AppUpdateCubit>().state;
      hasAppUpdateCubit = true;
      liveHasUpdate = liveHasUpdate || updateState.hasUnskippedUpdate;
    } catch (_) {}

    bool hasAppIconCubit = false;
    try {
      context.read<AppIconCubit>();
      hasAppIconCubit = true;
    } catch (_) {}

    bool hasCurrencyCubit = false;
    try {
      context.read<CurrencyCubit>();
      hasCurrencyCubit = true;
    } catch (_) {}

    bool? sessionCanAccessUsers;
    try {
      sessionCanAccessUsers = context
          .watch<SessionCubit>()
          .state
          .canAccessUsers;
    } catch (_) {}

    AppUserState userState = isGuest
        ? AppUserState.guest
        : AppUserState.authenticatedWithStore;
    try {
      userState = AppAccessGuard.getUserState(context);
    } catch (_) {}

    final isAdmin =
        authState?.roles.any((r) => r.toLowerCase() == 'admin') ?? false;
    final canOpenStoreProfile =
        !isGuest &&
        (isAdmin || userState == AppUserState.authenticatedWithStore);
    final resolvedCanAccessUsers =
        canAccessUsers ?? sessionCanAccessUsers ?? isAdmin;
    final showUsersTab = !isGuest && resolvedCanAccessUsers;
    final showCurrenciesTab =
        !isGuest && (currenciesBuilder != null || hasCurrencyCubit);
    final showPrintersTemplatesTab =
        !isGuest &&
        (documentDesignerBuilder != null ||
            singelton.isRegistered<DocumentDesignerCubit>());
    final showAdminSection = showUsersTab || showCurrenciesTab;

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

    final activeStore = storeState is StoreLoaded && storeState.hasStore
        ? storeState.store
        : null;
    final activeStoreId = storeState is StoreLoaded && storeState.hasStore
        ? (storeState.activeStoreId?.toString() ?? storeState.store.id)
        : null;
    final activeStoreName = activeStore != null
        ? _storeDisplayName(activeStore, isArabic: isArabic)
        : '';

    final entries = <AppBackstageEntry>[
      AppBackstageSectionHeader(label: l10n.backstageSectionAccount),
      AppBackstageTab(
        key: const ValueKey('backstage_tab_account'),
        id: accountTabId,
        label: l10n.backstageAccountTitle,
        icon: Icons.badge_outlined,
        selectedIcon: Icons.badge_rounded,
        contentBuilder: (ctx) => _AccountOverviewPane(
          isGuest: isGuest,
          userState: userState,
          canOpenStoreProfile: canOpenStoreProfile,
          showUsersTab: showUsersTab,
          showPrintersTemplatesTab: showPrintersTemplatesTab,
          hasSyncCubit: hasSyncCubit,
          hasUpdate: liveHasUpdate,
          displayName: displayName,
          email: authEmail,
          roleLabel: roleLabel,
          initials: initials,
          avatarImage: avatarImage,
          authState: authState,
          storeState: storeState,
          settingsState: settingsState,
          packageInfo: packageInfo,
          onAddStore: onAddStore,
          onSignIn: onSignIn,
          onRegister: onRegister,
        ),
      ),
      if (!isGuest) ...[
        AppBackstageTab(
          key: const ValueKey('header_account_profile_item'),
          id: profileTabId,
          label: l10n.myProfile,
          icon: Icons.person_outline_rounded,
          selectedIcon: Icons.person_rounded,
          contentBuilder:
              profileBuilder ?? (ctx) => const ProfilePage(showAppBar: false),
        ),
        if (canOpenStoreProfile)
          AppBackstageTab(
            key: const ValueKey('header_account_store_profile_item'),
            id: storeProfileTabId,
            label: l10n.storeProfile,
            icon: Icons.storefront_outlined,
            selectedIcon: Icons.storefront_rounded,
            contentBuilder:
                storeProfileBuilder ??
                (ctx) => const StoreInfoPage(embedded: true),
          ),
      ],
      if (showAdminSection) ...[
        const AppBackstageDivider(),
        AppBackstageSectionHeader(label: l10n.backstageSectionAdministration),
        if (showUsersTab)
          AppBackstageTab(
            key: const ValueKey('backstage_tab_users'),
            id: usersTabId,
            label: l10n.backstageUsersRolesTab,
            icon: Icons.manage_accounts_outlined,
            selectedIcon: Icons.manage_accounts_rounded,
            contentBuilder:
                usersBuilder ?? (ctx) => const UsersPage(embedded: true),
          ),
        if (showCurrenciesTab)
          AppBackstageTab(
            key: const ValueKey('backstage_tab_currencies'),
            id: currenciesTabId,
            label: l10n.currenciesTitle,
            icon: Icons.currency_exchange_rounded,
            contentBuilder:
                currenciesBuilder ??
                (ctx) => const CurrenciesPage(showAppBar: false),
          ),
      ],
      const AppBackstageDivider(),
      AppBackstageSectionHeader(label: l10n.backstageSectionWorkstation),
      AppBackstageTab(
        key: const ValueKey('header_account_settings_item'),
        id: settingsTabId,
        label: l10n.settings,
        icon: Icons.tune_rounded,
        contentBuilder:
            settingsBuilder ??
            (ctx) => SettingsPage(
              embedded: true,
              canManageAppIconOverride: hasAppIconCubit ? null : false,
              onOpenDocumentDesigner: showPrintersTemplatesTab
                  ? () => AppBackstageScope.of(
                      ctx,
                    ).selectTab(printersTemplatesTabId)
                  : null,
            ),
      ),
      if (showPrintersTemplatesTab)
        AppBackstageTab(
          key: const ValueKey('backstage_tab_printers_templates'),
          id: printersTemplatesTabId,
          label: l10n.backstagePrintersTemplatesTab,
          icon: Icons.print_outlined,
          selectedIcon: Icons.print_rounded,
          contentBuilder:
              documentDesignerBuilder ??
              (ctx) => const DocumentDesignerPage(embedded: true),
        ),
      if (!isGuest && hasSyncCubit)
        AppBackstageTab(
          key: const ValueKey('backstage_tab_sync'),
          id: syncTabId,
          label: l10n.menuBarSync,
          icon: Icons.sync_rounded,
          contentBuilder:
              syncBuilder ?? (ctx) => const SyncStatusPage(showAppBar: false),
        ),
      const AppBackstageDivider(),
      AppBackstageSectionHeader(label: l10n.backstageSectionSystemHelp),
      AppBackstageTab(
        key: const ValueKey('backstage_tab_help'),
        id: helpTabId,
        label: l10n.backstageHelpTab,
        icon: Icons.help_outline_rounded,
        selectedIcon: Icons.help_rounded,
        contentBuilder: (ctx) => _HelpAndShortcutsPane(
          isGuest: isGuest,
          onOpenOnboarding: onOpenOnboarding,
        ),
      ),
      AppBackstageTab(
        key: const ValueKey('backstage_tab_about'),
        id: aboutTabId,
        label: l10n.appInformation,
        icon: Icons.info_outline_rounded,
        selectedIcon: Icons.info_rounded,
        badge: liveHasUpdate ? const _BackstageUpdateDot() : null,
        contentBuilder: (ctx) => _AboutAndUpdatesPane(
          packageInfo: packageInfo,
          hasAppUpdateCubit: hasAppUpdateCubit,
          hasUpdate: liveHasUpdate,
          activeStoreId: activeStoreId,
          hasSyncCubit: hasSyncCubit,
          localeCode: settingsState.locale.languageCode,
          onOpenUpdates: onOpenUpdates,
        ),
      ),
    ];

    final footerEntries = <AppBackstageEntry>[
      if (isGuest) ...[
        AppBackstageAction(
          key: ValueKey(
            isMobile
                ? 'mobile_guest_login_item'
                : 'backstage_guest_sign_in_item',
          ),
          label: l10n.signIn,
          icon: Icons.login_rounded,
          isHighlighted: true,
          onPressed: onSignIn,
        ),
        AppBackstageAction(
          key: const ValueKey('header_register_menu_item'),
          label: l10n.createAccount,
          icon: Icons.person_add_outlined,
          onPressed: onRegister,
        ),
      ] else ...[
        if (userState == AppUserState.authenticatedWithoutStore)
          AppBackstageAction(
            key: const ValueKey('backstage_action_add_store'),
            label: isArabic
                ? AppAccessGuard.storeNoticeButtonAr
                : AppAccessGuard.storeNoticeButtonEn,
            icon: Icons.add_business_outlined,
            isHighlighted: true,
            onPressed: onAddStore,
          ),
        AppBackstageAction(
          key: const ValueKey('header_account_sign_out_item'),
          label: l10n.signOut,
          icon: Icons.logout_rounded,
          isDestructive: true,
          onPressed: onSignOut,
        ),
      ],
    ];

    return AppBackstageView(
      entries: entries,
      footerEntries: footerEntries,
      initialTabId: initialTabId ?? accountTabId,
      backLabel: l10n.backstageBackShort,
      backTooltip: l10n.backstageBackToWorkspace,
      railHeader: _AccountRailHeader(
        isGuest: isGuest,
        displayName: displayName,
        roleLabel: roleLabel,
        activeStoreName: activeStoreName,
        initials: initials,
        avatarImage: avatarImage,
      ),
    );
  }

  static String _storeDisplayName(StoreEntity store, {required bool isArabic}) {
    if (isArabic) {
      return store.nameAr.trim().isNotEmpty
          ? store.nameAr.trim()
          : store.nameEn.trim();
    }
    return store.nameEn.trim().isNotEmpty
        ? store.nameEn.trim()
        : store.nameAr.trim();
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

class _AccountRailHeader extends StatelessWidget {
  final bool isGuest;
  final String displayName;
  final String roleLabel;
  final String activeStoreName;
  final String initials;
  final ImageProvider? avatarImage;

  const _AccountRailHeader({
    required this.isGuest,
    required this.displayName,
    required this.roleLabel,
    required this.activeStoreName,
    required this.initials,
    required this.avatarImage,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = BkThemeTokens.of(context);
    final isHighContrast =
        Theme.of(context).extension<BkThemeTokens>()?.mode == 'highContrast' ||
        MediaQuery.highContrastOf(context);

    final cardBg = isHighContrast
        ? tokens['surfaceAlt']!
        : Colors.white.withValues(alpha: 0.08);
    final borderColor = isHighContrast
        ? tokens['border']!
        : Colors.white.withValues(alpha: 0.14);
    final titleColor = isHighContrast ? tokens['text']! : Colors.white;
    final subtitleColor = isHighContrast
        ? tokens['muted']!
        : Colors.white.withValues(alpha: 0.78);

    return Container(
      key: const ValueKey('backstage_account_rail_header'),
      padding: const EdgeInsetsDirectional.all(BkSpace.sm + 4),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(BkRadius.lg),
        border: Border.all(color: borderColor, width: BkBorderWidth.hairline),
      ),
      child: Row(
        children: [
          if (isGuest)
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isHighContrast
                    ? tokens['surface']!
                    : Colors.white.withValues(alpha: 0.14),
                border: Border.all(
                  color: borderColor,
                  width: BkBorderWidth.hairline,
                ),
              ),
              child: Icon(
                Icons.person_outline_rounded,
                size: BkIconSize.medium + 2,
                color: titleColor,
              ),
            )
          else
            BkAvatar(
              label: displayName,
              initials: initials,
              image: avatarImage,
              size: 40,
            ),
          const SizedBox(width: BkSpace.sm + 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isGuest ? l10n.backstageGuestTitle : displayName,
                  style: TextStyle(
                    fontSize: BkFontSize.body - 0.5,
                    fontWeight: FontWeight.w700,
                    color: titleColor,
                    height: 1.25,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  isGuest
                      ? l10n.backstageGuestReadOnlyBadge
                      : (activeStoreName.isNotEmpty
                            ? (roleLabel.isNotEmpty
                                  ? '$roleLabel • $activeStoreName'
                                  : activeStoreName)
                            : roleLabel),
                  style: TextStyle(
                    fontSize: BkFontSize.caption,
                    color: subtitleColor,
                    height: 1.25,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AccountOverviewPane extends StatelessWidget {
  final bool isGuest;
  final AppUserState userState;
  final bool canOpenStoreProfile;
  final bool showUsersTab;
  final bool showPrintersTemplatesTab;
  final bool hasSyncCubit;
  final bool hasUpdate;
  final String displayName;
  final String email;
  final String roleLabel;
  final String initials;
  final ImageProvider? avatarImage;
  final AuthState? authState;
  final StoreState? storeState;
  final SettingsState settingsState;
  final PackageInfo? packageInfo;
  final VoidCallback onAddStore;
  final VoidCallback onSignIn;
  final VoidCallback onRegister;

  const _AccountOverviewPane({
    required this.isGuest,
    required this.userState,
    required this.canOpenStoreProfile,
    required this.showUsersTab,
    required this.showPrintersTemplatesTab,
    required this.hasSyncCubit,
    required this.hasUpdate,
    required this.displayName,
    required this.email,
    required this.roleLabel,
    required this.initials,
    required this.avatarImage,
    required this.authState,
    required this.storeState,
    required this.settingsState,
    required this.packageInfo,
    required this.onAddStore,
    required this.onSignIn,
    required this.onRegister,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = BkThemeTokens.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final scope = AppBackstageScope.of(context);
    final isArabic = settingsState.locale.languageCode == 'ar';

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 740;
        final horizontalPadding = isWide ? BkSpace.xl : BkSpace.md;

        final identityCard = isGuest
            ? _buildGuestCard(
                context,
                l10n: l10n,
                tokens: tokens,
                colorScheme: colorScheme,
                scope: scope,
              )
            : _buildOperatorCard(
                context,
                l10n: l10n,
                tokens: tokens,
                colorScheme: colorScheme,
                scope: scope,
              );

        final storeCard = isGuest
            ? null
            : _buildStoreCard(
                context,
                l10n: l10n,
                tokens: tokens,
                colorScheme: colorScheme,
                scope: scope,
                isArabic: isArabic,
              );

        final preferencesCard = _buildQuickPreferencesCard(
          context,
          l10n: l10n,
          tokens: tokens,
          colorScheme: colorScheme,
        );

        final sessionCard = _buildSessionAndAppCard(
          context,
          l10n: l10n,
          tokens: tokens,
          colorScheme: colorScheme,
          scope: scope,
        );

        return SingleChildScrollView(
          key: const ValueKey('backstage_account_overview'),
          padding: EdgeInsetsDirectional.symmetric(
            horizontal: horizontalPadding,
            vertical: BkSpace.xl,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.backstageAccountTitle,
                    style: TextStyle(
                      fontSize: BkFontSize.display,
                      fontWeight: FontWeight.w700,
                      color: tokens['text']!,
                    ),
                  ),
                  const SizedBox(height: BkSpace.xs),
                  Text(
                    l10n.backstageAccountOverviewSubtitle,
                    style: TextStyle(
                      fontSize: BkFontSize.body,
                      color: tokens['muted']!,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: BkSpace.xl),
                  if (isWide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 11,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              identityCard,
                              if (storeCard != null) ...[
                                const SizedBox(height: BkSpace.lg),
                                storeCard,
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: BkSpace.lg),
                        Expanded(
                          flex: 10,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              preferencesCard,
                              const SizedBox(height: BkSpace.lg),
                              sessionCard,
                            ],
                          ),
                        ),
                      ],
                    )
                  else ...[
                    identityCard,
                    if (storeCard != null) ...[
                      const SizedBox(height: BkSpace.lg),
                      storeCard,
                    ],
                    const SizedBox(height: BkSpace.lg),
                    preferencesCard,
                    const SizedBox(height: BkSpace.lg),
                    sessionCard,
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildOperatorCard(
    BuildContext context, {
    required AppLocalizations l10n,
    required Map<String, Color> tokens,
    required ColorScheme colorScheme,
    required AppBackstageScope scope,
  }) {
    final isVerified =
        (authState?.isEmailVerified ?? true) &&
        (authState?.isAccountVerified ?? true);

    return _BackstageCard(
      tokens: tokens,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              BkAvatar(
                label: displayName,
                initials: initials,
                image: avatarImage,
                size: 56,
              ),
              const SizedBox(width: BkSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      style: TextStyle(
                        fontSize: BkFontSize.title,
                        fontWeight: FontWeight.w700,
                        color: tokens['text']!,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (email.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        email,
                        style: TextStyle(
                          fontSize: BkFontSize.small,
                          color: tokens['muted']!,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: BkSpace.xs + 2),
                    Wrap(
                      spacing: BkSpace.xs + 2,
                      runSpacing: BkSpace.xs,
                      children: [
                        if (roleLabel.isNotEmpty)
                          _StatusPill(
                            label: roleLabel,
                            foreground: colorScheme.primary,
                            background: colorScheme.primary.withValues(
                              alpha: 0.10,
                            ),
                            icon: Icons.verified_user_outlined,
                          ),
                        if (isVerified)
                          _StatusPill(
                            label: l10n.profileActiveBadge,
                            foreground: tokens['success']!,
                            background: tokens['successSurface']!,
                            icon: Icons.check_circle_outline_rounded,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: BkSpace.lg),
          Divider(
            height: 1,
            thickness: BkBorderWidth.hairline,
            color: tokens['border']!,
          ),
          const SizedBox(height: BkSpace.md),
          Wrap(
            spacing: BkSpace.sm,
            runSpacing: BkSpace.sm,
            children: [
              OutlinedButton.icon(
                key: const ValueKey('backstage_overview_edit_profile_button'),
                onPressed: () =>
                    scope.selectTab(HomeAccountBackstage.profileTabId),
                icon: const Icon(
                  Icons.person_outline_rounded,
                  size: BkIconSize.small + 2,
                ),
                label: Text(l10n.backstageEditProfileAction),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGuestCard(
    BuildContext context, {
    required AppLocalizations l10n,
    required Map<String, Color> tokens,
    required ColorScheme colorScheme,
    required AppBackstageScope scope,
  }) {
    return _BackstageCard(
      tokens: tokens,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: colorScheme.primary.withValues(alpha: 0.10),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.person_outline_rounded,
                  size: BkIconSize.large,
                  color: colorScheme.primary,
                ),
              ),
              const SizedBox(width: BkSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.backstageGuestTitle,
                      style: TextStyle(
                        fontSize: BkFontSize.title,
                        fontWeight: FontWeight.w700,
                        color: tokens['text']!,
                      ),
                    ),
                    const SizedBox(height: BkSpace.xs),
                    _StatusPill(
                      label: l10n.backstageGuestReadOnlyBadge,
                      foreground: tokens['info']!,
                      background: tokens['infoSurface']!,
                      icon: Icons.visibility_outlined,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: BkSpace.md),
          Text(
            l10n.backstageGuestSubtitle,
            style: TextStyle(
              fontSize: BkFontSize.small,
              color: tokens['muted']!,
              height: 1.5,
            ),
          ),
          const SizedBox(height: BkSpace.lg),
          Wrap(
            spacing: BkSpace.sm,
            runSpacing: BkSpace.sm,
            children: [
              FilledButton.icon(
                key: const ValueKey('backstage_overview_sign_in_button'),
                onPressed: () {
                  scope.close();
                  onSignIn();
                },
                icon: const Icon(
                  Icons.login_rounded,
                  size: BkIconSize.small + 2,
                ),
                label: Text(l10n.signIn),
              ),
              OutlinedButton.icon(
                key: const ValueKey('backstage_overview_register_button'),
                onPressed: () {
                  scope.close();
                  onRegister();
                },
                icon: const Icon(
                  Icons.person_add_outlined,
                  size: BkIconSize.small + 2,
                ),
                label: Text(l10n.createAccount),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStoreCard(
    BuildContext context, {
    required AppLocalizations l10n,
    required Map<String, Color> tokens,
    required ColorScheme colorScheme,
    required AppBackstageScope scope,
    required bool isArabic,
  }) {
    if (userState == AppUserState.authenticatedWithoutStore) {
      return _BackstageCard(
        tokens: tokens,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _CardSectionHeader(
              icon: Icons.add_business_outlined,
              title: l10n.backstageNoStoreTitle,
              color: colorScheme.primary,
              tokens: tokens,
            ),
            const SizedBox(height: BkSpace.sm),
            Text(
              isArabic
                  ? AppAccessGuard.storeNoticeMessageAr
                  : AppAccessGuard.storeNoticeMessageEn,
              style: TextStyle(
                fontSize: BkFontSize.small,
                color: tokens['muted']!,
                height: 1.45,
              ),
            ),
            const SizedBox(height: BkSpace.md),
            FilledButton.icon(
              key: const ValueKey('backstage_overview_add_store_button'),
              onPressed: () {
                scope.close();
                onAddStore();
              },
              icon: const Icon(
                Icons.add_business_outlined,
                size: BkIconSize.small + 2,
              ),
              label: Text(
                isArabic
                    ? AppAccessGuard.storeNoticeButtonAr
                    : AppAccessGuard.storeNoticeButtonEn,
              ),
            ),
          ],
        ),
      );
    }

    final loaded = storeState is StoreLoaded ? storeState as StoreLoaded : null;
    final store = loaded?.store;
    final storeName = store != null
        ? HomeAccountBackstage._storeDisplayName(store, isArabic: isArabic)
        : '';
    final accessibleStores = loaded?.accessibleStores ?? const <StoreEntity>[];

    return _BackstageCard(
      tokens: tokens,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardSectionHeader(
            icon: Icons.storefront_outlined,
            title: l10n.backstageActiveStoreTitle,
            color: colorScheme.primary,
            tokens: tokens,
          ),
          const SizedBox(height: BkSpace.md),
          if (storeName.isNotEmpty) ...[
            Text(
              storeName,
              style: TextStyle(
                fontSize: BkFontSize.body + 1,
                fontWeight: FontWeight.w700,
                color: tokens['text']!,
              ),
            ),
            const SizedBox(height: BkSpace.xs),
            Wrap(
              spacing: BkSpace.xs + 2,
              runSpacing: BkSpace.xs,
              children: [
                if (store != null && store.businessType.trim().isNotEmpty)
                  _StatusPill(
                    label: store.businessType.trim(),
                    foreground: tokens['muted']!,
                    background: tokens['surfaceAlt']!,
                    icon: Icons.category_outlined,
                  ),
                if (store != null && store.currency.trim().isNotEmpty)
                  _StatusPill(
                    label: store.currency.trim(),
                    foreground: tokens['info']!,
                    background: tokens['infoSurface']!,
                    icon: Icons.payments_outlined,
                  ),
              ],
            ),
          ],
          if (accessibleStores.length > 1) ...[
            const SizedBox(height: BkSpace.md),
            Text(
              l10n.backstageSwitchStoreTitle,
              style: TextStyle(
                fontSize: BkFontSize.caption + 1,
                fontWeight: FontWeight.w600,
                color: tokens['muted']!,
              ),
            ),
            const SizedBox(height: BkSpace.xs + 2),
            Wrap(
              spacing: BkSpace.xs + 2,
              runSpacing: BkSpace.xs + 2,
              children: [
                for (final candidate in accessibleStores)
                  _buildStoreSwitchChip(
                    context,
                    candidate: candidate,
                    isActive:
                        loaded?.activeStoreId?.toString() == candidate.id ||
                        store?.id == candidate.id,
                    isArabic: isArabic,
                    tokens: tokens,
                    colorScheme: colorScheme,
                  ),
              ],
            ),
          ],
          if (canOpenStoreProfile ||
              showUsersTab ||
              showPrintersTemplatesTab) ...[
            const SizedBox(height: BkSpace.md),
            Wrap(
              spacing: BkSpace.sm,
              runSpacing: BkSpace.sm,
              children: [
                if (canOpenStoreProfile)
                  OutlinedButton.icon(
                    key: const ValueKey(
                      'backstage_overview_manage_store_button',
                    ),
                    onPressed: () =>
                        scope.selectTab(HomeAccountBackstage.storeProfileTabId),
                    icon: const Icon(
                      Icons.storefront_outlined,
                      size: BkIconSize.small + 2,
                    ),
                    label: Text(l10n.backstageManageStoreAction),
                  ),
                if (showUsersTab)
                  OutlinedButton.icon(
                    key: const ValueKey('backstage_overview_users_button'),
                    onPressed: () =>
                        scope.selectTab(HomeAccountBackstage.usersTabId),
                    icon: const Icon(
                      Icons.manage_accounts_outlined,
                      size: BkIconSize.small + 2,
                    ),
                    label: Text(l10n.backstageOverviewUsersAction),
                  ),
                if (showPrintersTemplatesTab)
                  OutlinedButton.icon(
                    key: const ValueKey('backstage_overview_printers_button'),
                    onPressed: () => scope.selectTab(
                      HomeAccountBackstage.printersTemplatesTabId,
                    ),
                    icon: const Icon(
                      Icons.print_outlined,
                      size: BkIconSize.small + 2,
                    ),
                    label: Text(l10n.backstageOverviewPrintersAction),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStoreSwitchChip(
    BuildContext context, {
    required StoreEntity candidate,
    required bool isActive,
    required bool isArabic,
    required Map<String, Color> tokens,
    required ColorScheme colorScheme,
  }) {
    final label = HomeAccountBackstage._storeDisplayName(
      candidate,
      isArabic: isArabic,
    );
    final parsedId = int.tryParse(candidate.id);
    return ChoiceChip(
      key: ValueKey('backstage_store_chip_${candidate.id}'),
      label: Text(label),
      selected: isActive,
      onSelected: (selected) {
        if (!selected || isActive || parsedId == null) return;
        try {
          context.read<StoreCubit>().switchActiveStore(parsedId);
        } catch (_) {}
      },
      selectedColor: colorScheme.primary.withValues(alpha: 0.14),
      labelStyle: TextStyle(
        fontSize: BkFontSize.small,
        fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
        color: isActive ? colorScheme.primary : tokens['text']!,
      ),
    );
  }

  Widget _buildQuickPreferencesCard(
    BuildContext context, {
    required AppLocalizations l10n,
    required Map<String, Color> tokens,
    required ColorScheme colorScheme,
  }) {
    final currentTheme = settingsState.bkThemeMode;
    final currentLang = settingsState.locale.languageCode;

    return _BackstageCard(
      tokens: tokens,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardSectionHeader(
            icon: Icons.palette_outlined,
            title: l10n.backstageQuickPreferencesTitle,
            color: colorScheme.primary,
            tokens: tokens,
          ),
          const SizedBox(height: BkSpace.md),
          Text(
            l10n.appearance,
            style: TextStyle(
              fontSize: BkFontSize.small,
              fontWeight: FontWeight.w600,
              color: tokens['text']!,
            ),
          ),
          const SizedBox(height: BkSpace.xs + 2),
          Wrap(
            spacing: BkSpace.xs + 2,
            runSpacing: BkSpace.xs + 2,
            children: [
              _PreferenceOptionPill(
                key: const ValueKey('backstage_theme_light'),
                icon: Icons.light_mode_outlined,
                label: l10n.settingsThemeLight,
                selected: currentTheme == BkThemeMode.light,
                tokens: tokens,
                colorScheme: colorScheme,
                onTap: () => context.read<SettingsCubit>().updateBkThemeMode(
                  BkThemeMode.light,
                ),
              ),
              _PreferenceOptionPill(
                key: const ValueKey('backstage_theme_dark'),
                icon: Icons.dark_mode_outlined,
                label: l10n.settingsThemeDark,
                selected: currentTheme == BkThemeMode.dark,
                tokens: tokens,
                colorScheme: colorScheme,
                onTap: () => context.read<SettingsCubit>().updateBkThemeMode(
                  BkThemeMode.dark,
                ),
              ),
              _PreferenceOptionPill(
                key: const ValueKey('backstage_theme_high_contrast'),
                icon: Icons.contrast_rounded,
                label: l10n.settingsThemeHighContrast,
                selected: currentTheme == BkThemeMode.highContrast,
                tokens: tokens,
                colorScheme: colorScheme,
                onTap: () => context.read<SettingsCubit>().updateBkThemeMode(
                  BkThemeMode.highContrast,
                ),
              ),
            ],
          ),
          const SizedBox(height: BkSpace.lg),
          Text(
            l10n.settingsLanguageLabel,
            style: TextStyle(
              fontSize: BkFontSize.small,
              fontWeight: FontWeight.w600,
              color: tokens['text']!,
            ),
          ),
          const SizedBox(height: BkSpace.xs + 2),
          Wrap(
            spacing: BkSpace.xs + 2,
            runSpacing: BkSpace.xs + 2,
            children: [
              _PreferenceOptionPill(
                key: const ValueKey('backstage_lang_ar'),
                icon: Icons.language_rounded,
                label: l10n.settingsLanguageArabic,
                selected: currentLang == 'ar',
                tokens: tokens,
                colorScheme: colorScheme,
                onTap: () =>
                    context.read<SettingsCubit>().updateLanguageCode('ar'),
              ),
              _PreferenceOptionPill(
                key: const ValueKey('backstage_lang_en'),
                icon: Icons.language_rounded,
                label: l10n.settingsLanguageEnglish,
                selected: currentLang == 'en',
                tokens: tokens,
                colorScheme: colorScheme,
                onTap: () =>
                    context.read<SettingsCubit>().updateLanguageCode('en'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSessionAndAppCard(
    BuildContext context, {
    required AppLocalizations l10n,
    required Map<String, Color> tokens,
    required ColorScheme colorScheme,
    required AppBackstageScope scope,
  }) {
    final versionLabel = packageInfo != null
        ? 'v${packageInfo!.version}'
        : null;

    return _BackstageCard(
      tokens: tokens,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardSectionHeader(
            icon: Icons.apps_rounded,
            title: l10n.backstageSessionSummaryTitle,
            color: colorScheme.primary,
            tokens: tokens,
          ),
          const SizedBox(height: BkSpace.md),
          Row(
            children: [
              const AppBrandIcon(
                size: 36,
                borderRadius: 8,
                fallbackIcon: Icons.storefront_rounded,
                fallbackIconSize: 20,
              ),
              const SizedBox(width: BkSpace.sm + 4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      packageInfo?.appName.isNotEmpty == true
                          ? packageInfo!.appName
                          : l10n.appName,
                      style: TextStyle(
                        fontSize: BkFontSize.body,
                        fontWeight: FontWeight.w600,
                        color: tokens['text']!,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (versionLabel != null)
                      Text(
                        '${l10n.backstageAppVersionLabel}: $versionLabel',
                        style: TextStyle(
                          fontSize: BkFontSize.caption,
                          color: tokens['muted']!,
                        ),
                      ),
                  ],
                ),
              ),
              if (hasUpdate)
                _StatusPill(
                  label: l10n.updateAvailable,
                  foreground: tokens['info']!,
                  background: tokens['infoSurface']!,
                  icon: Icons.system_update_alt_rounded,
                ),
            ],
          ),
          if (!isGuest && hasSyncCubit) ...[
            const SizedBox(height: BkSpace.md),
            Divider(
              height: 1,
              thickness: BkBorderWidth.hairline,
              color: tokens['border']!,
            ),
            const SizedBox(height: BkSpace.md),
            BlocBuilder<SyncCubit, SyncState>(
              builder: (ctx, syncState) {
                return Wrap(
                  spacing: BkSpace.sm,
                  runSpacing: BkSpace.sm,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SyncStatusBadge(
                      syncState: syncState,
                      display: SyncStatusDisplay.pill,
                      onTap: () =>
                          scope.selectTab(HomeAccountBackstage.syncTabId),
                    ),
                    TextButton(
                      onPressed: () =>
                          scope.selectTab(HomeAccountBackstage.syncTabId),
                      child: Text(l10n.backstageOpenSyncAction),
                    ),
                  ],
                );
              },
            ),
          ],
          const SizedBox(height: BkSpace.md),
          Wrap(
            spacing: BkSpace.sm,
            runSpacing: BkSpace.sm,
            children: [
              OutlinedButton.icon(
                key: const ValueKey('backstage_overview_updates_button'),
                onPressed: () =>
                    scope.selectTab(HomeAccountBackstage.aboutTabId),
                icon: const Icon(
                  Icons.system_update_alt_rounded,
                  size: BkIconSize.small + 2,
                ),
                label: Text(
                  hasUpdate
                      ? l10n.updateAvailable
                      : l10n.backstageCheckUpdatesAction,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HelpAndShortcutsPane extends StatelessWidget {
  final bool isGuest;
  final VoidCallback? onOpenOnboarding;

  const _HelpAndShortcutsPane({
    required this.isGuest,
    required this.onOpenOnboarding,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = BkThemeTokens.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final scope = AppBackstageScope.of(context);

    return SingleChildScrollView(
      key: const ValueKey('backstage_help_pane'),
      padding: const EdgeInsetsDirectional.all(BkSpace.xl),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.backstageHelpTab,
                style: TextStyle(
                  fontSize: BkFontSize.display,
                  fontWeight: FontWeight.w700,
                  color: tokens['text']!,
                ),
              ),
              const SizedBox(height: BkSpace.xs),
              Text(
                l10n.backstageHelpSubtitle,
                style: TextStyle(
                  fontSize: BkFontSize.body,
                  color: tokens['muted']!,
                  height: 1.4,
                ),
              ),
              if (!isGuest && onOpenOnboarding != null) ...[
                const SizedBox(height: BkSpace.lg),
                _BackstageCard(
                  tokens: tokens,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _CardSectionHeader(
                        icon: Icons.rocket_launch_outlined,
                        title: l10n.backstageHelpOnboardingTitle,
                        color: colorScheme.primary,
                        tokens: tokens,
                      ),
                      const SizedBox(height: BkSpace.sm),
                      Text(
                        l10n.backstageHelpOnboardingSubtitle,
                        style: TextStyle(
                          fontSize: BkFontSize.small,
                          color: tokens['muted']!,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: BkSpace.md),
                      FilledButton.icon(
                        key: const ValueKey(
                          'backstage_help_restart_tour_button',
                        ),
                        onPressed: () {
                          scope.close();
                          onOpenOnboarding!();
                        },
                        icon: const Icon(
                          Icons.play_arrow_rounded,
                          size: BkIconSize.small + 2,
                        ),
                        label: Text(l10n.backstageHelpRestartTourAction),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: BkSpace.lg),
              _BackstageCard(
                tokens: tokens,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _CardSectionHeader(
                      icon: Icons.keyboard_outlined,
                      title: l10n.keyboardShortcuts,
                      color: colorScheme.primary,
                      tokens: tokens,
                    ),
                    const SizedBox(height: BkSpace.xs),
                    Text(
                      l10n.keyboardShortcutsSubtitle,
                      style: TextStyle(
                        fontSize: BkFontSize.small,
                        color: tokens['muted']!,
                      ),
                    ),
                    const SizedBox(height: BkSpace.md),
                    const KeyboardShortcutsContent(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AboutAndUpdatesPane extends StatelessWidget {
  final PackageInfo? packageInfo;
  final bool hasAppUpdateCubit;
  final bool hasUpdate;
  final String? activeStoreId;
  final bool hasSyncCubit;
  final String localeCode;
  final VoidCallback? onOpenUpdates;

  const _AboutAndUpdatesPane({
    required this.packageInfo,
    required this.hasAppUpdateCubit,
    required this.hasUpdate,
    required this.activeStoreId,
    required this.hasSyncCubit,
    required this.localeCode,
    required this.onOpenUpdates,
  });

  Future<void> _copyDiagnostics(
    BuildContext context, {
    required AppLocalizations l10n,
    required bool useMock,
  }) async {
    final buffer = StringBuffer()
      ..writeln(
        'App: ${packageInfo?.appName.isNotEmpty == true ? packageInfo!.appName : l10n.appName}',
      )
      ..writeln(
        'Version: ${packageInfo != null ? '${packageInfo!.version}+${packageInfo!.buildNumber}' : 'unknown'}',
      )
      ..writeln('Package: ${packageInfo?.packageName ?? 'unknown'}')
      ..writeln('Platform: ${defaultTargetPlatform.name}')
      ..writeln('Locale: $localeCode')
      ..writeln('Mode: ${useMock ? 'mock' : 'live'}')
      ..writeln('API: ${AppConfig.apiBaseUrl}');
    if (activeStoreId != null && activeStoreId!.isNotEmpty) {
      buffer.writeln('Active Store ID: $activeStoreId');
    }
    if (hasSyncCubit) {
      try {
        final syncState = context.read<SyncCubit>().state;
        buffer.writeln(
          'Sync: phase=${syncState.phase.name}, pending=${syncState.pendingCount}, failed=${syncState.failedCount}, conflicts=${syncState.conflictCount}',
        );
      } catch (_) {}
    }

    await Clipboard.setData(ClipboardData(text: buffer.toString().trim()));
    if (!context.mounted) return;
    ScaffoldMessenger.maybeOf(
      context,
    )?.showSnackBar(SnackBar(content: Text(l10n.backstageDiagnosticsCopied)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final tokens = BkThemeTokens.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final scope = AppBackstageScope.of(context);
    const useMock = bool.fromEnvironment('USE_MOCK_AUTH', defaultValue: true);

    return SingleChildScrollView(
      key: const ValueKey('backstage_about_pane'),
      padding: const EdgeInsetsDirectional.all(BkSpace.xl),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 840),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.appInformation,
                style: TextStyle(
                  fontSize: BkFontSize.display,
                  fontWeight: FontWeight.w700,
                  color: tokens['text']!,
                ),
              ),
              const SizedBox(height: BkSpace.lg),
              _BackstageCard(
                tokens: tokens,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const AppBrandIcon(
                          size: 48,
                          borderRadius: 10,
                          fallbackIcon: Icons.storefront_rounded,
                          fallbackIconSize: 26,
                          showBoxShadow: true,
                        ),
                        const SizedBox(width: BkSpace.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                packageInfo?.appName.isNotEmpty == true
                                    ? packageInfo!.appName
                                    : l10n.appName,
                                style: TextStyle(
                                  fontSize: BkFontSize.title,
                                  fontWeight: FontWeight.w700,
                                  color: tokens['text']!,
                                ),
                              ),
                              if (packageInfo != null)
                                Text(
                                  'v${packageInfo!.version} (${packageInfo!.buildNumber})',
                                  style: TextStyle(
                                    fontSize: BkFontSize.small,
                                    color: tokens['muted']!,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (packageInfo != null) ...[
                      const SizedBox(height: BkSpace.lg),
                      Divider(
                        height: 1,
                        thickness: BkBorderWidth.hairline,
                        color: tokens['border']!,
                      ),
                      const SizedBox(height: BkSpace.md),
                      _MetadataRow(
                        label: l10n.backstageAppVersionLabel,
                        value: packageInfo!.version,
                        tokens: tokens,
                      ),
                      const SizedBox(height: BkSpace.xs + 2),
                      _MetadataRow(
                        label: l10n.backstageBuildNumberLabel,
                        value: packageInfo!.buildNumber,
                        tokens: tokens,
                      ),
                      const SizedBox(height: BkSpace.xs + 2),
                      _MetadataRow(
                        label: l10n.backstagePackageNameLabel,
                        value: packageInfo!.packageName,
                        tokens: tokens,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: BkSpace.lg),
              _BackstageCard(
                key: const ValueKey('backstage_diagnostics_card'),
                tokens: tokens,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: BkSpace.sm,
                      runSpacing: BkSpace.sm,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.monitor_heart_outlined,
                              size: BkIconSize.medium,
                              color: colorScheme.primary,
                            ),
                            const SizedBox(width: BkSpace.sm),
                            Text(
                              l10n.backstageDiagnosticsTitle,
                              style: TextStyle(
                                fontSize: BkFontSize.body + 1,
                                fontWeight: FontWeight.w700,
                                color: tokens['text']!,
                              ),
                            ),
                          ],
                        ),
                        OutlinedButton.icon(
                          key: const ValueKey(
                            'backstage_copy_diagnostics_button',
                          ),
                          onPressed: () => _copyDiagnostics(
                            context,
                            l10n: l10n,
                            useMock: useMock,
                          ),
                          icon: const Icon(
                            Icons.content_copy_rounded,
                            size: BkIconSize.small + 1,
                          ),
                          label: Text(l10n.backstageDiagnosticsCopyAction),
                        ),
                      ],
                    ),
                    const SizedBox(height: BkSpace.md),
                    Divider(
                      height: 1,
                      thickness: BkBorderWidth.hairline,
                      color: tokens['border']!,
                    ),
                    const SizedBox(height: BkSpace.md),
                    _MetadataRow(
                      label: l10n.backstageDiagnosticsModeLabel,
                      value: useMock
                          ? l10n.backstageDiagnosticsModeMock
                          : l10n.backstageDiagnosticsModeLive,
                      tokens: tokens,
                    ),
                    const SizedBox(height: BkSpace.xs + 2),
                    _MetadataRow(
                      label: l10n.backstageDiagnosticsApiUrlLabel,
                      value: AppConfig.apiBaseUrl,
                      tokens: tokens,
                    ),
                    const SizedBox(height: BkSpace.xs + 2),
                    _MetadataRow(
                      label: l10n.backstageDiagnosticsPlatformLabel,
                      value: defaultTargetPlatform.name,
                      tokens: tokens,
                    ),
                    if (activeStoreId != null && activeStoreId!.isNotEmpty) ...[
                      const SizedBox(height: BkSpace.xs + 2),
                      _MetadataRow(
                        label: l10n.backstageDiagnosticsStoreIdLabel,
                        value: activeStoreId!,
                        tokens: tokens,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: BkSpace.lg),
              if (hasAppUpdateCubit)
                _BackstageCard(
                  tokens: tokens,
                  padding: EdgeInsets.zero,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          BkSpace.lg,
                          BkSpace.md,
                          BkSpace.md,
                          0,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _CardSectionHeader(
                                icon: Icons.system_update_alt_rounded,
                                title: l10n.backstageUpdatesSectionTitle,
                                color: colorScheme.primary,
                                tokens: tokens,
                              ),
                            ),
                            IconButton(
                              tooltip: l10n.backstageCheckUpdatesAction,
                              onPressed: () {
                                context.read<AppUpdateCubit>().checkForUpdates(
                                  isManual: true,
                                );
                              },
                              icon: const Icon(Icons.refresh_rounded),
                            ),
                          ],
                        ),
                      ),
                      AppUpdateScreen(
                        packageInfo: packageInfo,
                        showAppBar: false,
                      ),
                    ],
                  ),
                )
              else if (onOpenUpdates != null)
                _BackstageCard(
                  tokens: tokens,
                  child: Row(
                    children: [
                      Expanded(
                        child: _CardSectionHeader(
                          icon: Icons.system_update_alt_rounded,
                          title: l10n.backstageUpdatesSectionTitle,
                          color: colorScheme.primary,
                          tokens: tokens,
                        ),
                      ),
                      FilledButton.icon(
                        key: const ValueKey('backstage_check_updates_action'),
                        onPressed: () {
                          scope.close();
                          onOpenUpdates!();
                        },
                        icon: const Icon(
                          Icons.system_update_alt_rounded,
                          size: BkIconSize.small + 2,
                        ),
                        label: Text(
                          hasUpdate
                              ? l10n.updateAvailable
                              : l10n.backstageCheckUpdatesAction,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BackstageCard extends StatelessWidget {
  final Map<String, Color> tokens;
  final Widget child;
  final EdgeInsetsGeometry padding;

  const _BackstageCard({
    super.key,
    required this.tokens,
    required this.child,
    this.padding = const EdgeInsetsDirectional.all(BkSpace.lg),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: tokens['surface']!,
        borderRadius: BorderRadius.circular(BkRadius.lg),
        border: Border.all(
          color: tokens['border']!,
          width: BkBorderWidth.hairline,
        ),
      ),
      child: child,
    );
  }
}

class _CardSectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color color;
  final Map<String, Color> tokens;

  const _CardSectionHeader({
    required this.icon,
    required this.title,
    required this.color,
    required this.tokens,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: BkIconSize.medium, color: color),
        const SizedBox(width: BkSpace.sm),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: BkFontSize.body + 1,
              fontWeight: FontWeight.w700,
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

class _StatusPill extends StatelessWidget {
  final String label;
  final Color foreground;
  final Color background;
  final IconData icon;

  const _StatusPill({
    required this.label,
    required this.foreground,
    required this.background,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: BkSpace.sm,
        vertical: BkSpace.xs,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(BkRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: BkIconSize.small - 1, color: foreground),
          const SizedBox(width: BkSpace.xs),
          Text(
            label,
            style: TextStyle(
              fontSize: BkFontSize.caption,
              fontWeight: FontWeight.w600,
              color: foreground,
            ),
          ),
        ],
      ),
    );
  }
}

class _PreferenceOptionPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final Map<String, Color> tokens;
  final ColorScheme colorScheme;
  final VoidCallback onTap;

  const _PreferenceOptionPill({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.tokens,
    required this.colorScheme,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = selected
        ? colorScheme.primary.withValues(alpha: 0.12)
        : tokens['surfaceAlt']!;
    final border = selected ? colorScheme.primary : tokens['border']!;
    final fg = selected ? colorScheme.primary : tokens['text']!;

    return Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BkRadius.md),
        side: BorderSide(
          color: border,
          width: selected ? 1.2 : BkBorderWidth.hairline,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(BkRadius.md),
        splashFactory: InkRipple.splashFactory,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: BkSpace.md,
            vertical: BkSpace.sm,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: BkIconSize.small + 2, color: fg),
              const SizedBox(width: BkSpace.xs + 2),
              Text(
                label,
                style: TextStyle(
                  fontSize: BkFontSize.small,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: fg,
                ),
              ),
              if (selected) ...[
                const SizedBox(width: BkSpace.xs + 2),
                Icon(Icons.check_rounded, size: BkIconSize.small, color: fg),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _MetadataRow extends StatelessWidget {
  final String label;
  final String value;
  final Map<String, Color> tokens;

  const _MetadataRow({
    required this.label,
    required this.value,
    required this.tokens,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child: Text(
            label,
            style: TextStyle(
              fontSize: BkFontSize.small,
              fontWeight: FontWeight.w600,
              color: tokens['muted']!,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: BkFontSize.small,
              color: tokens['text']!,
            ),
          ),
        ),
      ],
    );
  }
}

class _BackstageUpdateDot extends StatelessWidget {
  const _BackstageUpdateDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: const BoxDecoration(
        color: AppTheme.warmOrange,
        shape: BoxShape.circle,
      ),
    );
  }
}
