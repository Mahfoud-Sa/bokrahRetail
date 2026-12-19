import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/core/auth/app_access_guard.dart';
import 'package:bokrah_retailer/app/features/auth/presentation/cubits/auth_cubit.dart';
import 'package:bokrah_retailer/app/features/auth/presentation/cubits/auth_state.dart';
import 'package:bokrah_retailer/app/features/home/widgets/home_desktop_menu_bar.dart';
import 'package:bokrah_retailer/app/features/settings/data/datasources/settings_local_datasource.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/cubits/settings_cubit.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/cubits/settings_state.dart';
import 'package:bokrah_retailer/app/features/store/data/models/store_entity.dart';
import 'package:bokrah_retailer/app/features/store/presentation/cubits/store_cubit.dart';
import 'package:bokrah_retailer/app/features/store/presentation/cubits/store_state.dart';
import 'package:bokrah_retailer/app/features/tools/tools.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAuthCubit extends Cubit<AuthState> implements AuthCubit {
  _FakeAuthCubit(super.initialState);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeStoreCubit extends Cubit<StoreState> implements StoreCubit {
  _FakeStoreCubit(super.initialState);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

Future<SettingsCubit> _createSettingsCubit({
  String languageCode = 'ar',
  BkThemeMode themeMode = BkThemeMode.light,
}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final ds = SettingsLocalDataSource(sharedPreferences: prefs);
  await ds.cacheLanguageCode(languageCode);
  await ds.cacheBkThemeMode(themeMode);
  return SettingsCubit(localDataSource: ds);
}

Widget _wrapWithApp({
  required SettingsCubit settingsCubit,
  required Widget child,
  AuthState? authState,
  StoreState? storeState,
}) {
  return MultiBlocProvider(
    providers: [
      BlocProvider<SettingsCubit>.value(value: settingsCubit),
      if (authState != null)
        BlocProvider<AuthCubit>.value(value: _FakeAuthCubit(authState)),
      if (storeState != null)
        BlocProvider<StoreCubit>.value(value: _FakeStoreCubit(storeState)),
    ],
    child: BlocBuilder<SettingsCubit, SettingsState>(
      builder: (context, state) {
        final isArabic = state.locale.languageCode == 'ar';
        final theme = switch (state.bkThemeMode) {
          BkThemeMode.dark => BkTheme.dark(arabic: isArabic),
          BkThemeMode.highContrast => BkTheme.highContrast(arabic: isArabic),
          BkThemeMode.light => BkTheme.light(arabic: isArabic),
        };
        return MaterialApp(
          locale: state.locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: theme.copyWith(splashFactory: InkRipple.splashFactory),
          home: Directionality(
            textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
            child: Scaffold(body: child),
          ),
        );
      },
    ),
  );
}

HomeDesktopMenuBar _buildMenuBar({
  int selectedIndex = 0,
  bool isSidebarVisible = true,
  bool isGuest = false,
  AppUserState userState = AppUserState.authenticatedWithStore,
  bool isAdmin = true,
  bool canAccessAccounting = true,
  bool canAccessUsers = true,
  bool hasUpdate = false,
  GlobalKey? accountMenuKey,
  ValueChanged<int>? onSelectPage,
  VoidCallback? onShowSidebar,
  VoidCallback? onToggleSidebar,
  VoidCallback? onOpenSync,
  VoidCallback? onOpenNotifications,
  VoidCallback? onOpenUpdates,
  VoidCallback? onOpenProfile,
  VoidCallback? onOpenSettings,
  VoidCallback? onOpenStoreProfile,
  VoidCallback? onAddStore,
  VoidCallback? onOpenDocumentDesigner,
  VoidCallback? onOpenCurrencies,
  VoidCallback? onOpenUsers,
  ValueChanged<AccountantToolType>? onOpenTool,
  VoidCallback? onOpenOnboarding,
  VoidCallback? onOpenKeyboardShortcuts,
  VoidCallback? onShowAppInfo,
  VoidCallback? onSignIn,
  VoidCallback? onRegister,
  VoidCallback? onSignOut,
}) {
  return HomeDesktopMenuBar(
    selectedIndex: selectedIndex,
    isSidebarVisible: isSidebarVisible,
    isGuest: isGuest,
    userState: userState,
    isAdmin: isAdmin,
    canAccessAccounting: canAccessAccounting,
    canAccessUsers: canAccessUsers,
    hasUpdate: hasUpdate,
    accountMenuKey: accountMenuKey,
    onSelectPage: onSelectPage ?? (_) {},
    onShowSidebar: onShowSidebar ?? () {},
    onToggleSidebar: onToggleSidebar ?? () {},
    onOpenSync: onOpenSync ?? () {},
    onOpenNotifications: onOpenNotifications ?? () {},
    onOpenUpdates: onOpenUpdates ?? () {},
    onOpenProfile: onOpenProfile ?? () {},
    onOpenSettings: onOpenSettings ?? () {},
    onOpenStoreProfile: onOpenStoreProfile ?? () {},
    onAddStore: onAddStore ?? () {},
    onOpenDocumentDesigner: onOpenDocumentDesigner ?? () {},
    onOpenCurrencies: onOpenCurrencies,
    onOpenUsers: onOpenUsers,
    onOpenTool: onOpenTool,
    onOpenOnboarding: onOpenOnboarding ?? () {},
    onOpenKeyboardShortcuts: onOpenKeyboardShortcuts ?? () {},
    onShowAppInfo: onShowAppInfo ?? () {},
    onSignIn: onSignIn ?? () {},
    onRegister: onRegister ?? () {},
    onSignOut: onSignOut ?? () {},
  );
}

void main() {
  testWidgets('renders Home tab and all seven top-level menus in Arabic RTL', (
    tester,
  ) async {
    final settingsCubit = await _createSettingsCubit(languageCode: 'ar');
    addTearDown(settingsCubit.close);

    await tester.pumpWidget(
      _wrapWithApp(settingsCubit: settingsCubit, child: _buildMenuBar()),
    );
    await tester.pump();

    expect(find.byKey(const ValueKey('home_desktop_menu_bar')), findsOneWidget);
    expect(find.byKey(const ValueKey('menu_bar_home')), findsOneWidget);
    expect(find.text('الرئيسية'), findsOneWidget);
    expect(find.text('ملف'), findsOneWidget);
    expect(find.text('المبيعات والمشتريات'), findsOneWidget);
    expect(find.text('المخزون'), findsOneWidget);
    expect(find.text('المحاسبة'), findsOneWidget);
    expect(find.text('الأدوات'), findsOneWidget);
    expect(find.text('عرض'), findsOneWidget);
    expect(find.text('الإعدادات'), findsOneWidget);
    expect(find.text('مساعدة'), findsOneWidget);
  });

  testWidgets('clicking Home tab invokes onShowSidebar', (tester) async {
    final settingsCubit = await _createSettingsCubit(languageCode: 'en');
    addTearDown(settingsCubit.close);

    var shown = false;
    await tester.pumpWidget(
      _wrapWithApp(
        settingsCubit: settingsCubit,
        child: _buildMenuBar(
          isSidebarVisible: false,
          onShowSidebar: () => shown = true,
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Home'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('menu_bar_home')));
    await tester.pumpAndSettle();
    expect(shown, isTrue);
  });

  testWidgets('navigates to POS and Items via menu items', (tester) async {
    final settingsCubit = await _createSettingsCubit(languageCode: 'en');
    addTearDown(settingsCubit.close);

    int? selected;
    await tester.pumpWidget(
      _wrapWithApp(
        settingsCubit: settingsCubit,
        child: _buildMenuBar(onSelectPage: (i) => selected = i),
      ),
    );
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('menu_bar_sales_purchases')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('menu_bar_pos')));
    await tester.pumpAndSettle();
    expect(selected, 17);

    await tester.tap(find.byKey(const ValueKey('menu_bar_inventory')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('menu_bar_items')));
    await tester.pumpAndSettle();
    expect(selected, 6);
  });

  testWidgets('toggles sidebar visibility from View menu', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final settingsCubit = await _createSettingsCubit(languageCode: 'en');
    addTearDown(settingsCubit.close);

    var toggled = false;
    await tester.pumpWidget(
      _wrapWithApp(
        settingsCubit: settingsCubit,
        child: _buildMenuBar(
          isSidebarVisible: true,
          onToggleSidebar: () => toggled = true,
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('menu_bar_view')));
    await tester.pumpAndSettle();

    expect(find.text('Hide Sidebar'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('menu_bar_toggle_sidebar')));
    await tester.pumpAndSettle();
    expect(toggled, isTrue);

    await tester.pumpWidget(
      _wrapWithApp(
        settingsCubit: settingsCubit,
        child: _buildMenuBar(isSidebarVisible: false),
      ),
    );
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('menu_bar_view')));
    await tester.pumpAndSettle();
    expect(find.text('Show Sidebar'), findsOneWidget);
  });

  testWidgets('hides Accounting menu and User Management when unauthorized', (
    tester,
  ) async {
    final settingsCubit = await _createSettingsCubit(languageCode: 'en');
    addTearDown(settingsCubit.close);

    await tester.pumpWidget(
      _wrapWithApp(
        settingsCubit: settingsCubit,
        child: _buildMenuBar(canAccessAccounting: false, canAccessUsers: false),
      ),
    );
    await tester.pump();

    expect(find.byKey(const ValueKey('menu_bar_accounting')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('menu_bar_settings')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('menu_bar_users')), findsNothing);
  });

  testWidgets('shows guest auth actions and hides restricted items for guest', (
    tester,
  ) async {
    final settingsCubit = await _createSettingsCubit(languageCode: 'en');
    addTearDown(settingsCubit.close);

    var signedIn = false;
    await tester.pumpWidget(
      _wrapWithApp(
        settingsCubit: settingsCubit,
        child: _buildMenuBar(
          isGuest: true,
          userState: AppUserState.guest,
          onSignIn: () => signedIn = true,
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('menu_bar_file')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('menu_bar_sync')), findsNothing);
    expect(find.byKey(const ValueKey('menu_bar_profile')), findsNothing);
    expect(find.byKey(const ValueKey('menu_bar_sign_out')), findsNothing);
    expect(find.byKey(const ValueKey('menu_bar_sign_in')), findsOneWidget);
    expect(find.byKey(const ValueKey('menu_bar_register')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('menu_bar_sign_in')));
    await tester.pumpAndSettle();
    expect(signedIn, isTrue);
  });

  testWidgets('shows Add Store item when authenticated without store', (
    tester,
  ) async {
    final settingsCubit = await _createSettingsCubit(languageCode: 'en');
    addTearDown(settingsCubit.close);

    var addStoreTapped = false;
    await tester.pumpWidget(
      _wrapWithApp(
        settingsCubit: settingsCubit,
        child: _buildMenuBar(
          isGuest: false,
          userState: AppUserState.authenticatedWithoutStore,
          isAdmin: false,
          onAddStore: () => addStoreTapped = true,
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('menu_bar_file')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('menu_bar_add_store')), findsOneWidget);
    expect(find.byKey(const ValueKey('menu_bar_store_profile')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('menu_bar_add_store')));
    await tester.pumpAndSettle();
    expect(addStoreTapped, isTrue);
  });

  testWidgets('switches theme mode and language from View submenus', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final settingsCubit = await _createSettingsCubit(
      languageCode: 'en',
      themeMode: BkThemeMode.light,
    );
    addTearDown(settingsCubit.close);

    await tester.pumpWidget(
      _wrapWithApp(settingsCubit: settingsCubit, child: _buildMenuBar()),
    );
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('menu_bar_view')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('menu_bar_appearance_submenu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('menu_bar_theme_dark')));
    await tester.pumpAndSettle();
    expect(settingsCubit.state.bkThemeMode, BkThemeMode.dark);

    await tester.tap(find.byKey(const ValueKey('menu_bar_view')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('menu_bar_language_submenu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('menu_bar_lang_ar')));
    await tester.pumpAndSettle();
    expect(settingsCubit.state.locale.languageCode, 'ar');
  });

  testWidgets(
    'renders 42px Fluent bar with active Home pill and Global Utility Cluster on wide desktop (>= 1100px)',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final settingsCubit = await _createSettingsCubit(languageCode: 'en');
      addTearDown(settingsCubit.close);

      final accountKey = GlobalKey();
      var notificationsTapped = false;
      var updateTapped = false;
      var settingsTapped = false;
      var signOutTapped = false;

      const store = StoreEntity(
        id: '1',
        nameAr: 'متجر النور',
        nameEn: 'Al-Noor POS',
        businessType: 'Retail',
        currency: 'SAR',
        currentUserRole: 'Owner',
      );

      await tester.pumpWidget(
        _wrapWithApp(
          settingsCubit: settingsCubit,
          authState: AuthState.initial().copyWith(
            status: AuthStatus.authenticated,
            userName: 'Mahfoud Admin',
            email: 'admin@bokrah.app',
            roles: const ['Admin'],
          ),
          storeState: const StoreLoaded(
            store: store,
            hasStore: true,
            activeStoreId: 1,
            accessibleStores: [store],
          ),
          child: _buildMenuBar(
            isSidebarVisible: true,
            hasUpdate: true,
            accountMenuKey: accountKey,
            onOpenNotifications: () => notificationsTapped = true,
            onOpenUpdates: () => updateTapped = true,
            onOpenSettings: () => settingsTapped = true,
            onSignOut: () => signOutTapped = true,
          ),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);

      // 42px Fluent bar height & active Home pill
      final barSize = tester.getSize(
        find.byKey(const ValueKey('home_desktop_menu_bar')),
      );
      expect(barSize.height, 42);
      expect(
        find.byKey(const ValueKey('menu_bar_home_active_pill')),
        findsOneWidget,
      );

      // Notifications button is 32x32
      final notifFinder = find.byKey(
        const ValueKey('menu_bar_notifications_button'),
      );
      expect(notifFinder, findsOneWidget);
      expect(tester.getSize(notifFinder), const Size(32, 32));
      await tester.tap(notifFinder);
      expect(notificationsTapped, isTrue);

      // Conditional compact Update Available pill
      final updateFinder = find.byKey(const ValueKey('menu_bar_update_pill'));
      expect(updateFinder, findsOneWidget);
      expect(find.text('Update Available'), findsOneWidget);
      await tester.tap(updateFinder);
      expect(updateTapped, isTrue);

      // Compact account menu anchored with accountMenuKey at far right in LTR
      expect(find.byKey(accountKey), findsOneWidget);
      expect(find.text('Mahfoud Admin'), findsOneWidget);
      final avatar = tester.widget<BkAvatar>(find.byType(BkAvatar));
      expect(avatar.size, 28);

      final homeRect = tester.getRect(
        find.byKey(const ValueKey('menu_bar_home')),
      );
      final userRect = tester.getRect(
        find.byKey(const ValueKey('header_user_menu_trigger')),
      );
      expect(userRect.left, greaterThan(homeRect.right));

      // Open Account Backstage View covering the full workspace
      await tester.tap(find.byKey(const ValueKey('header_user_menu_trigger')));
      await tester.pumpAndSettle();

      final backstageFinder = find.byKey(const ValueKey('app_backstage_view'));
      expect(backstageFinder, findsOneWidget);
      expect(tester.getSize(backstageFinder), const Size(1280, 800));

      expect(find.text('My Profile'), findsOneWidget);
      expect(find.text('Store Profile'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('header_account_settings_item')),
        findsOneWidget,
      );
      expect(find.text('Appearance'), findsOneWidget);
      expect(find.text('Language'), findsOneWidget);
      expect(find.text('App Information'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('header_account_sign_out_item')),
        findsOneWidget,
      );

      // Live appearance switch directly inside Account Backstage
      await tester.tap(find.byKey(const ValueKey('backstage_theme_dark')));
      await tester.pumpAndSettle();
      expect(settingsCubit.state.bkThemeMode, BkThemeMode.dark);
      expect(backstageFinder, findsOneWidget);

      // Switching to Settings tab renders embedded SettingsPage inside Backstage
      await tester.tap(
        find.byKey(const ValueKey('header_account_settings_item')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Settings & Appearance'), findsOneWidget);
      expect(settingsTapped, isFalse);

      // Sign Out closes Backstage and invokes onSignOut
      await tester.tap(
        find.byKey(const ValueKey('header_account_sign_out_item')),
      );
      await tester.pumpAndSettle();
      expect(backstageFinder, findsNothing);
      expect(signOutTapped, isTrue);
    },
  );

  testWidgets(
    'hides active Home pill when sidebar is hidden and hides update pill when hasUpdate is false',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final settingsCubit = await _createSettingsCubit(languageCode: 'en');
      addTearDown(settingsCubit.close);

      await tester.pumpWidget(
        _wrapWithApp(
          settingsCubit: settingsCubit,
          child: _buildMenuBar(isSidebarVisible: false, hasUpdate: false),
        ),
      );
      await tester.pump();

      expect(
        find.byKey(const ValueKey('menu_bar_home_active_pill')),
        findsNothing,
      );
      expect(find.byKey(const ValueKey('menu_bar_update_pill')), findsNothing);
    },
  );

  testWidgets(
    'collapses account menu to 28px avatar-only on narrower desktop widths (800-1099px) without overflow',
    (tester) async {
      tester.view.physicalSize = const Size(900, 700);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final settingsCubit = await _createSettingsCubit(languageCode: 'en');
      addTearDown(settingsCubit.close);

      await tester.pumpWidget(
        _wrapWithApp(
          settingsCubit: settingsCubit,
          authState: AuthState.initial().copyWith(
            status: AuthStatus.authenticated,
            userName: 'Alexander Bartholomew Very Long Administrator Name',
          ),
          child: _buildMenuBar(hasUpdate: true),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(
        find.text('Alexander Bartholomew Very Long Administrator Name'),
        findsNothing,
      );
      final avatar = tester.widget<BkAvatar>(find.byType(BkAvatar));
      expect(avatar.size, 28);

      // Exact boundary at 1099px still collapses to avatar-only
      tester.view.physicalSize = const Size(1099, 700);
      await tester.pump();
      expect(
        find.text('Alexander Bartholomew Very Long Administrator Name'),
        findsNothing,
      );

      // At 1100px operator name appears beside the 28px avatar
      tester.view.physicalSize = const Size(1100, 700);
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(
        find.text('Alexander Bartholomew Very Long Administrator Name'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'mirrors Global Utility Cluster to the left in Arabic RTL and switches language cleanly',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final settingsCubit = await _createSettingsCubit(languageCode: 'ar');
      addTearDown(settingsCubit.close);

      await tester.pumpWidget(
        _wrapWithApp(
          settingsCubit: settingsCubit,
          authState: AuthState.initial().copyWith(
            status: AuthStatus.authenticated,
            userName: 'أحمد المحاسب',
            roles: const ['Accountant'],
          ),
          child: _buildMenuBar(),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text('أحمد المحاسب'), findsOneWidget);

      final homeRect = tester.getRect(
        find.byKey(const ValueKey('menu_bar_home')),
      );
      final userRect = tester.getRect(
        find.byKey(const ValueKey('header_user_menu_trigger')),
      );
      expect(userRect.right, lessThan(homeRect.left));

      await tester.tap(find.byKey(const ValueKey('header_user_menu_trigger')));
      await tester.pumpAndSettle();

      // In Arabic RTL, the Backstage rail sits on the RIGHT edge
      final railRect = tester.getRect(
        find.byKey(const ValueKey('app_backstage_rail')),
      );
      final paneRect = tester.getRect(
        find.byKey(const ValueKey('app_backstage_content_pane')),
      );
      expect(railRect.left, greaterThanOrEqualTo(paneRect.right - 0.1));

      await tester.tap(find.byKey(const ValueKey('backstage_lang_en')));
      await tester.pumpAndSettle();

      expect(settingsCubit.state.locale.languageCode, 'en');
    },
  );

  testWidgets(
    'renders compact guest controls cleanly in High Contrast mode without overflow at 800px',
    (tester) async {
      tester.view.physicalSize = const Size(800, 700);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final settingsCubit = await _createSettingsCubit(
        languageCode: 'en',
        themeMode: BkThemeMode.highContrast,
      );
      addTearDown(settingsCubit.close);

      var signInTapped = false;
      var registerTapped = false;

      await tester.pumpWidget(
        _wrapWithApp(
          settingsCubit: settingsCubit,
          authState: AuthState.initial().copyWith(status: AuthStatus.guest),
          child: _buildMenuBar(
            isGuest: true,
            userState: AppUserState.guest,
            onSignIn: () => signInTapped = true,
            onRegister: () => registerTapped = true,
          ),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('header_login_button')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('header_guest_menu_trigger')),
        findsOneWidget,
      );
      expect(find.text('Guest User'), findsNothing);
      expect(find.text('Guest Mode'), findsNothing);

      await tester.tap(find.byKey(const ValueKey('header_login_button')));
      expect(signInTapped, isTrue);

      await tester.tap(find.byKey(const ValueKey('header_guest_menu_trigger')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('app_backstage_view')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('header_register_menu_item')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('mobile_guest_login_item')),
        findsNothing,
      );

      await tester.tap(find.byKey(const ValueKey('header_register_menu_item')));
      await tester.pumpAndSettle();
      expect(registerTapped, isTrue);
    },
  );

  testWidgets(
    'invokes dedicated onOpenCurrencies and onOpenUsers callbacks when provided',
    (tester) async {
      final settingsCubit = await _createSettingsCubit(languageCode: 'en');
      addTearDown(settingsCubit.close);

      int? pageSelected;
      var currenciesOpened = false;
      var usersOpened = false;

      await tester.pumpWidget(
        _wrapWithApp(
          settingsCubit: settingsCubit,
          child: _buildMenuBar(
            onSelectPage: (index) => pageSelected = index,
            onOpenCurrencies: () => currenciesOpened = true,
            onOpenUsers: () => usersOpened = true,
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.byKey(const ValueKey('menu_bar_settings')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('menu_bar_currencies')));
      await tester.pumpAndSettle();
      expect(currenciesOpened, isTrue);
      expect(pageSelected, isNull);

      await tester.tap(find.byKey(const ValueKey('menu_bar_settings')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('menu_bar_users')));
      await tester.pumpAndSettle();
      expect(usersOpened, isTrue);
      expect(pageSelected, isNull);
    },
  );

  testWidgets(
    'shows Tools dropdown for guests and non-accounting users and invokes onOpenTool',
    (tester) async {
      final settingsCubit = await _createSettingsCubit(languageCode: 'en');
      addTearDown(settingsCubit.close);

      AccountantToolType? openedTool;

      await tester.pumpWidget(
        _wrapWithApp(
          settingsCubit: settingsCubit,
          child: _buildMenuBar(
            isGuest: true,
            canAccessAccounting: false,
            onOpenTool: (tool) => openedTool = tool,
          ),
        ),
      );
      await tester.pump();

      expect(find.byKey(const ValueKey('menu_bar_tools')), findsOneWidget);
      expect(find.text('Tools'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('menu_bar_tools')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('menu_bar_tool_vat')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('menu_bar_tool_profit_margin')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('menu_bar_tool_discount')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('menu_bar_tool_cash_drawer')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('menu_bar_tool_currency_converter')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('menu_bar_tool_tape_calculator')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('menu_bar_tool_depreciation_breakeven')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('menu_bar_tool_vat')));
      await tester.pumpAndSettle();
      expect(openedTool, AccountantToolType.vatCalculator);
    },
  );

  testWidgets('opens AI Settings dialog from Settings menu', (tester) async {
    final settingsCubit = await _createSettingsCubit(languageCode: 'en');
    addTearDown(settingsCubit.close);

    await tester.pumpWidget(
      _wrapWithApp(settingsCubit: settingsCubit, child: _buildMenuBar()),
    );
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('menu_bar_settings')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('menu_bar_ai_settings')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('menu_bar_ai_settings')));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('ai_settings_dialog')), findsOneWidget);
  });
}
