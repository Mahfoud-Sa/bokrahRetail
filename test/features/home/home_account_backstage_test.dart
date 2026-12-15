import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/auth/presentation/cubits/auth_cubit.dart';
import 'package:bokrah_retailer/app/features/auth/presentation/cubits/auth_state.dart';
import 'package:bokrah_retailer/app/features/autoUpdate/presentation/cubits/app_update_cubit.dart';
import 'package:bokrah_retailer/app/features/autoUpdate/presentation/cubits/app_update_state.dart';
import 'package:bokrah_retailer/app/features/home/widgets/home_account_backstage.dart';
import 'package:bokrah_retailer/app/features/settings/data/datasources/settings_local_datasource.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/cubits/settings_cubit.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/cubits/settings_state.dart';
import 'package:bokrah_retailer/app/features/store/data/models/store_entity.dart';
import 'package:bokrah_retailer/app/features/store/presentation/cubits/store_cubit.dart';
import 'package:bokrah_retailer/app/features/store/presentation/cubits/store_state.dart';
import 'package:bokrah_retailer/app/features/sync/presentation/cubits/sync_cubit.dart';
import 'package:bokrah_retailer/app/features/sync/presentation/cubits/sync_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAuthCubit extends Cubit<AuthState> implements AuthCubit {
  _FakeAuthCubit(super.initialState);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeStoreCubit extends Cubit<StoreState> implements StoreCubit {
  int? switchedStoreId;

  _FakeStoreCubit(super.initialState);

  @override
  Future<bool> switchActiveStore(int storeId) async {
    switchedStoreId = storeId;
    final current = state;
    if (current is StoreLoaded) {
      final target = current.accessibleStores.firstWhere(
        (s) => int.tryParse(s.id) == storeId,
        orElse: () => current.store,
      );
      emit(current.copyWith(store: target, activeStoreId: storeId));
    }
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeSyncCubit extends Cubit<SyncState> implements SyncCubit {
  _FakeSyncCubit(super.initialState);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeAppUpdateCubit extends Cubit<AppUpdateState>
    implements AppUpdateCubit {
  _FakeAppUpdateCubit(super.initialState);

  @override
  Future<void> checkForUpdates({bool isManual = false}) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

Future<SettingsCubit> _createSettingsCubit({
  String languageCode = 'en',
  BkThemeMode themeMode = BkThemeMode.light,
}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final ds = SettingsLocalDataSource(sharedPreferences: prefs);
  await ds.cacheLanguageCode(languageCode);
  await ds.cacheBkThemeMode(themeMode);
  return SettingsCubit(localDataSource: ds);
}

Widget _buildApp({
  required SettingsCubit settingsCubit,
  required AuthState authState,
  required StoreState storeState,
  SyncState? syncState,
  AppUpdateState? updateState,
  _FakeStoreCubit? storeCubit,
  required Widget child,
}) {
  final effectiveStoreCubit = storeCubit ?? _FakeStoreCubit(storeState);
  return MultiBlocProvider(
    providers: [
      BlocProvider<SettingsCubit>.value(value: settingsCubit),
      BlocProvider<AuthCubit>.value(value: _FakeAuthCubit(authState)),
      BlocProvider<StoreCubit>.value(value: effectiveStoreCubit),
      if (syncState != null)
        BlocProvider<SyncCubit>.value(value: _FakeSyncCubit(syncState)),
      if (updateState != null)
        BlocProvider<AppUpdateCubit>.value(
          value: _FakeAppUpdateCubit(updateState),
        ),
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
          home: child,
        );
      },
    ),
  );
}

void main() {
  group('HomeAccountBackstage', () {
    testWidgets(
      'displays operator overview, switches stores, updates theme and language live, and switches tabs',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final settingsCubit = await _createSettingsCubit(languageCode: 'en');
        addTearDown(settingsCubit.close);

        const store1 = StoreEntity(
          id: '1',
          nameAr: 'متجر النور',
          nameEn: 'Al-Noor Store',
          businessType: 'Electronics',
          currency: 'SAR',
          currentUserRole: 'Owner',
        );
        const store2 = StoreEntity(
          id: '2',
          nameAr: 'فرع المطار',
          nameEn: 'Airport Branch',
          businessType: 'Retail',
          currency: 'SAR',
          currentUserRole: 'Manager',
        );
        final storeCubit = _FakeStoreCubit(
          const StoreLoaded(
            store: store1,
            hasStore: true,
            activeStoreId: 1,
            accessibleStores: [store1, store2],
          ),
        );
        addTearDown(storeCubit.close);

        var signedOut = false;

        await tester.pumpWidget(
          _buildApp(
            settingsCubit: settingsCubit,
            storeCubit: storeCubit,
            authState: AuthState.initial().copyWith(
              status: AuthStatus.authenticated,
              userName: 'Mahfoud Admin',
              email: 'admin@bokrah.app',
              roles: const ['Admin'],
              isEmailVerified: true,
              isAccountVerified: true,
            ),
            storeState: storeCubit.state,
            syncState: const SyncState(phase: SyncPhase.synced),
            updateState: const AppUpdateInitial(),
            child: HomeAccountBackstage(
              isMobile: false,
              isGuest: false,
              packageInfo: PackageInfo(
                appName: 'Bokrah Retail',
                packageName: 'app.bokrah.retail',
                version: '1.4.0',
                buildNumber: '42',
              ),
              onAddStore: () {},
              onSignIn: () {},
              onRegister: () {},
              onSignOut: () => signedOut = true,
              profileBuilder: (_) => const Center(child: Text('Mock Profile')),
              storeProfileBuilder: (_) =>
                  const Center(child: Text('Mock Store Profile')),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('backstage_account_overview')),
          findsOneWidget,
        );
        expect(find.text('Mahfoud Admin'), findsWidgets);
        expect(find.text('admin@bokrah.app'), findsOneWidget);
        expect(find.text('Al-Noor Store'), findsWidgets);

        // Switch store right from overview card
        await tester.tap(find.byKey(const ValueKey('backstage_store_chip_2')));
        await tester.pumpAndSettle();
        expect(storeCubit.switchedStoreId, 2);

        // Switch theme live inside Backstage
        await tester.tap(find.byKey(const ValueKey('backstage_theme_dark')));
        await tester.pumpAndSettle();
        expect(settingsCubit.state.bkThemeMode, BkThemeMode.dark);

        // Switch language live to Arabic inside Backstage
        await tester.tap(find.byKey(const ValueKey('backstage_lang_ar')));
        await tester.pumpAndSettle();
        expect(settingsCubit.state.locale.languageCode, 'ar');

        // Jump to My Profile from Overview button
        await tester.tap(
          find.byKey(const ValueKey('backstage_overview_edit_profile_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Mock Profile'), findsOneWidget);

        // Jump to Store Profile tab from rail
        await tester.tap(
          find.byKey(const ValueKey('header_account_store_profile_item')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Mock Store Profile'), findsOneWidget);

        // Jump to App Information tab and verify metadata
        final aboutTab = find.byKey(const ValueKey('backstage_tab_about'));
        await tester.ensureVisible(aboutTab);
        await tester.pumpAndSettle();
        await tester.tap(aboutTab);
        await tester.pumpAndSettle();
        expect(find.text('1.4.0'), findsOneWidget);
        expect(find.text('app.bokrah.retail'), findsOneWidget);

        // Trigger Sign Out action
        await tester.tap(
          find.byKey(const ValueKey('header_account_sign_out_item')),
        );
        await tester.pumpAndSettle();
        expect(signedOut, isTrue);
      },
    );

    testWidgets('shows Add Store callout when authenticated without a store', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final settingsCubit = await _createSettingsCubit(languageCode: 'ar');
      addTearDown(settingsCubit.close);

      var addStoreTapped = false;

      await tester.pumpWidget(
        _buildApp(
          settingsCubit: settingsCubit,
          authState: AuthState.initial().copyWith(
            status: AuthStatus.authenticated,
            userName: 'سالم التاجر',
            roles: const ['Cashier'],
          ),
          storeState: const StoreLoaded(hasStore: false),
          child: HomeAccountBackstage(
            isMobile: false,
            isGuest: false,
            onAddStore: () => addStoreTapped = true,
            onSignIn: () {},
            onRegister: () {},
            onSignOut: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('header_account_store_profile_item')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('backstage_action_add_store')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('backstage_overview_add_store_button')),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(const ValueKey('backstage_overview_add_store_button')),
      );
      await tester.pumpAndSettle();
      expect(addStoreTapped, isTrue);
    });

    testWidgets(
      'renders guest mode cleanly at 360px mobile width without overflow and fires sign-in/register actions',
      (tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final settingsCubit = await _createSettingsCubit(
          languageCode: 'ar',
          themeMode: BkThemeMode.highContrast,
        );
        addTearDown(settingsCubit.close);

        var signedIn = false;
        var registered = false;

        await tester.pumpWidget(
          _buildApp(
            settingsCubit: settingsCubit,
            authState: AuthState.initial().copyWith(status: AuthStatus.guest),
            storeState: const StoreInitial(),
            child: HomeAccountBackstage(
              isMobile: true,
              isGuest: true,
              onAddStore: () {},
              onSignIn: () => signedIn = true,
              onRegister: () => registered = true,
              onSignOut: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(
          find.byKey(const ValueKey('header_account_profile_item')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey('header_account_sign_out_item')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey('mobile_guest_login_item')),
          findsOneWidget,
        );

        final signInBtn = find.byKey(
          const ValueKey('backstage_overview_sign_in_button'),
        );
        await tester.ensureVisible(signInBtn);
        await tester.pumpAndSettle();
        await tester.tap(signInBtn);
        await tester.pumpAndSettle();
        expect(signedIn, isTrue);

        final registerBtn = find.byKey(
          const ValueKey('backstage_overview_register_button'),
        );
        await tester.ensureVisible(registerBtn);
        await tester.pumpAndSettle();
        await tester.tap(registerBtn);
        await tester.pumpAndSettle();
        expect(registered, isTrue);
      },
    );

    testWidgets(
      'exposes Administration, Printers & Templates, Help & Shortcuts, and Diagnostics tabs with live navigation',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final settingsCubit = await _createSettingsCubit(languageCode: 'en');
        addTearDown(settingsCubit.close);

        const store = StoreEntity(
          id: '7',
          nameAr: 'متجر الرواد',
          nameEn: 'Al-Ruwad Store',
          businessType: 'Electronics',
          currency: 'SAR',
          currentUserRole: 'Owner',
        );

        var onboardingStarted = false;

        await tester.pumpWidget(
          _buildApp(
            settingsCubit: settingsCubit,
            authState: AuthState.initial().copyWith(
              status: AuthStatus.authenticated,
              userName: 'Admin Operator',
              email: 'admin@bokrah.app',
              roles: const ['Admin'],
            ),
            storeState: const StoreLoaded(
              store: store,
              hasStore: true,
              activeStoreId: 7,
              accessibleStores: [store],
            ),
            syncState: const SyncState(phase: SyncPhase.synced),
            child: HomeAccountBackstage(
              isMobile: false,
              isGuest: false,
              canAccessUsers: true,
              packageInfo: PackageInfo(
                appName: 'Bokrah Retail',
                packageName: 'app.bokrah.retail',
                version: '1.5.0',
                buildNumber: '50',
              ),
              onOpenOnboarding: () => onboardingStarted = true,
              onAddStore: () {},
              onSignIn: () {},
              onRegister: () {},
              onSignOut: () {},
              usersBuilder: (_) => const Center(child: Text('Mock Users Tab')),
              currenciesBuilder: (_) =>
                  const Center(child: Text('Mock Currencies Tab')),
              documentDesignerBuilder: (_) =>
                  const Center(child: Text('Mock Printers & Templates Tab')),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // New overview quick actions jump straight to Users & Roles and Printers
        expect(
          find.byKey(const ValueKey('backstage_overview_users_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('backstage_overview_printers_button')),
          findsOneWidget,
        );

        await tester.tap(
          find.byKey(const ValueKey('backstage_overview_users_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Mock Users Tab'), findsOneWidget);

        // Switch to Currencies tab from rail
        await tester.tap(
          find.byKey(const ValueKey('backstage_tab_currencies')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Mock Currencies Tab'), findsOneWidget);

        // Switch to Settings tab and tap Document Designer button -> stays in Backstage
        await tester.tap(
          find.byKey(const ValueKey('header_account_settings_item')),
        );
        await tester.pumpAndSettle();
        final openDocBtn = find.byKey(
          const ValueKey('settings_open_doc_designer_button'),
        );
        await tester.ensureVisible(openDocBtn);
        await tester.pumpAndSettle();
        await tester.tap(openDocBtn);
        await tester.pumpAndSettle();
        expect(find.text('Mock Printers & Templates Tab'), findsOneWidget);

        // Switch to App Information & verify Diagnostics card
        final aboutTab = find.byKey(const ValueKey('backstage_tab_about'));
        await tester.ensureVisible(aboutTab);
        await tester.pumpAndSettle();
        await tester.tap(aboutTab);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('backstage_diagnostics_card')),
          findsOneWidget,
        );
        expect(find.text('7'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('backstage_copy_diagnostics_button')),
          findsOneWidget,
        );

        // Switch to Help & Shortcuts tab and trigger guided tour
        final helpTab = find.byKey(const ValueKey('backstage_tab_help'));
        await tester.ensureVisible(helpTab);
        await tester.pumpAndSettle();
        await tester.tap(helpTab);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('backstage_help_pane')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('keyboard_shortcuts_content')),
          findsOneWidget,
        );
        await tester.tap(
          find.byKey(const ValueKey('backstage_help_restart_tour_button')),
        );
        await tester.pumpAndSettle();
        expect(onboardingStarted, isTrue);
      },
    );

    testWidgets(
      'hides Users & Roles for non-admin cashiers while preserving Help and Currencies tabs',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final settingsCubit = await _createSettingsCubit(languageCode: 'en');
        addTearDown(settingsCubit.close);

        await tester.pumpWidget(
          _buildApp(
            settingsCubit: settingsCubit,
            authState: AuthState.initial().copyWith(
              status: AuthStatus.authenticated,
              userName: 'Cashier User',
              roles: const ['Cashier'],
            ),
            storeState: const StoreLoaded(hasStore: true),
            child: HomeAccountBackstage(
              isMobile: false,
              isGuest: false,
              canAccessUsers: false,
              onAddStore: () {},
              onSignIn: () {},
              onRegister: () {},
              onSignOut: () {},
              currenciesBuilder: (_) => const SizedBox.shrink(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('backstage_tab_users')), findsNothing);
        expect(
          find.byKey(const ValueKey('backstage_overview_users_button')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey('backstage_tab_currencies')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('backstage_tab_help')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'hides admin, printers, and tour actions in Guest mode while keeping Help & Shortcuts accessible',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final settingsCubit = await _createSettingsCubit(languageCode: 'en');
        addTearDown(settingsCubit.close);

        await tester.pumpWidget(
          _buildApp(
            settingsCubit: settingsCubit,
            authState: AuthState.initial().copyWith(status: AuthStatus.guest),
            storeState: const StoreInitial(),
            child: HomeAccountBackstage(
              isMobile: false,
              isGuest: true,
              onOpenOnboarding: () {},
              onAddStore: () {},
              onSignIn: () {},
              onRegister: () {},
              onSignOut: () {},
              usersBuilder: (_) => const SizedBox.shrink(),
              currenciesBuilder: (_) => const SizedBox.shrink(),
              documentDesignerBuilder: (_) => const SizedBox.shrink(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('backstage_tab_users')), findsNothing);
        expect(
          find.byKey(const ValueKey('backstage_tab_currencies')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey('backstage_tab_printers_templates')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey('backstage_tab_help')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const ValueKey('backstage_tab_help')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('keyboard_shortcuts_content')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('backstage_help_restart_tour_button')),
          findsNothing,
        );
      },
    );
  });
}
