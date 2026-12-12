import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/core/auth/app_access_guard.dart';
import 'package:bokrah_retailer/app/features/home/widgets/home_desktop_menu_bar.dart';
import 'package:bokrah_retailer/app/features/settings/data/datasources/settings_local_datasource.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/cubits/settings_cubit.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/cubits/settings_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
}) {
  return BlocProvider<SettingsCubit>.value(
    value: settingsCubit,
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
}
