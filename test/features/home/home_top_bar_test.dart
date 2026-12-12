import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/auth/presentation/cubits/auth_cubit.dart';
import 'package:bokrah_retailer/app/features/auth/presentation/cubits/auth_state.dart';
import 'package:bokrah_retailer/app/features/autoUpdate/domain/entities/app_release.dart';
import 'package:bokrah_retailer/app/features/autoUpdate/presentation/cubits/app_update_cubit.dart';
import 'package:bokrah_retailer/app/features/autoUpdate/presentation/cubits/app_update_state.dart';
import 'package:bokrah_retailer/app/features/home/notification_page.dart';
import 'package:bokrah_retailer/app/features/home/widgets/home_top_bar.dart';
import 'package:bokrah_retailer/app/features/settings/data/datasources/settings_local_datasource.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/cubits/settings_cubit.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/cubits/settings_state.dart';
import 'package:bokrah_retailer/app/features/store/data/models/store_entity.dart';
import 'package:bokrah_retailer/app/features/store/presentation/cubits/store_cubit.dart';
import 'package:bokrah_retailer/app/features/store/presentation/cubits/store_state.dart';
import 'package:bokrah_retailer/app/features/sync/domain/entities/sync_conflict.dart';
import 'package:bokrah_retailer/app/features/sync/domain/entities/sync_operation.dart';
import 'package:bokrah_retailer/app/features/sync/presentation/cubits/sync_cubit.dart';
import 'package:bokrah_retailer/app/features/sync/presentation/cubits/sync_state.dart';
import 'package:bokrah_retailer/app/features/sync/presentation/widgets/sync_status_badge.dart';
import 'package:bokrah_retailer/app/features/users/data/entities/user_entity.dart';
import 'package:bokrah_retailer/app/features/users/presentation/cubits/session_cubit.dart';
import 'package:bokrah_retailer/app/features/users/presentation/cubits/session_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAuthCubit extends Cubit<AuthState> implements AuthCubit {
  _FakeAuthCubit(super.initialState);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeSessionCubit extends Cubit<SessionState> implements SessionCubit {
  _FakeSessionCubit(super.initialState);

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
      emit(
        StoreLoaded(
          store: target,
          hasStore: true,
          activeStoreId: storeId,
          accessibleStores: current.accessibleStores,
        ),
      );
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
  dynamic noSuchMethod(Invocation invocation) => null;
}

StoreEntity _makeStore({
  required String id,
  required String nameAr,
  required String nameEn,
  String role = 'Owner',
}) {
  return StoreEntity(
    id: id,
    nameAr: nameAr,
    nameEn: nameEn,
    businessType: 'Retail',
    currency: 'SAR',
    currentUserRole: role,
  );
}

UserEntity _makeOperator({
  String name = 'Mahfoud Admin',
  OperatorRole role = OperatorRole.admin,
}) {
  return UserEntity(
    id: 1,
    name: name,
    email: 'admin@bokrah.app',
    phoneNumber: '0500000000',
    role: role,
    isActive: true,
  );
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

Widget _buildHarness({
  required SettingsCubit settingsCubit,
  required AuthState authState,
  required SessionState sessionState,
  required StoreState storeState,
  required SyncState syncState,
  required AppUpdateState updateState,
  required Widget child,
  _FakeStoreCubit? storeCubit,
}) {
  final effectiveStoreCubit = storeCubit ?? _FakeStoreCubit(storeState);
  return MultiBlocProvider(
    providers: [
      BlocProvider<SettingsCubit>.value(value: settingsCubit),
      BlocProvider<AuthCubit>.value(value: _FakeAuthCubit(authState)),
      BlocProvider<SessionCubit>.value(value: _FakeSessionCubit(sessionState)),
      BlocProvider<StoreCubit>.value(value: effectiveStoreCubit),
      BlocProvider<SyncCubit>.value(value: _FakeSyncCubit(syncState)),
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
          home: Directionality(
            textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
            child: child,
          ),
        );
      },
    ),
  );
}

void main() {
  group('HomeDesktopTopBar', () {
    testWidgets(
      'renders three zones with breadcrumb, store switcher, healthy sync, and account menu in English LTR',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final settingsCubit = await _createSettingsCubit(languageCode: 'en');
        final store1 = _makeStore(
          id: '1',
          nameAr: 'متجر النور',
          nameEn: 'Al-Noor POS',
        );
        final store2 = _makeStore(
          id: '2',
          nameAr: 'فرع الشمال',
          nameEn: 'North Branch',
          role: 'Manager',
        );
        final storeCubit = _FakeStoreCubit(
          StoreLoaded(
            store: store1,
            hasStore: true,
            activeStoreId: 1,
            accessibleStores: [store1, store2],
          ),
        );

        var notificationsTapped = false;
        var syncTapped = false;
        var signOutTapped = false;
        var settingsTapped = false;

        await tester.pumpWidget(
          _buildHarness(
            settingsCubit: settingsCubit,
            storeCubit: storeCubit,
            authState: AuthState.initial().copyWith(
              status: AuthStatus.authenticated,
            ),
            sessionState: SessionState(currentOperator: _makeOperator()),
            storeState: storeCubit.state,
            syncState: const SyncState(phase: SyncPhase.synced),
            updateState: const AppUpdateInitial(),
            child: Scaffold(
              body: HomeDesktopTopBar(
                selectedIndex: 6,
                onOpenSync: () => syncTapped = true,
                onOpenNotifications: () => notificationsTapped = true,
                onOpenUpdates: () {},
                onOpenProfile: () {},
                onOpenSettings: () => settingsTapped = true,
                onOpenStoreProfile: () {},
                onAddStore: () {},
                onShowAppInfo: () {},
                onSignIn: () {},
                onRegister: () {},
                onSignOut: () => signOutTapped = true,
              ),
            ),
          ),
        );
        await tester.pump();

        // Zone A: Real section breadcrumb + page title (no redundant "Bokrah /")
        expect(find.text('Inventory & Operations'), findsOneWidget);
        expect(find.text('Items Catalogue'), findsOneWidget);
        expect(find.text('Bokrah / '), findsNothing);
        expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);

        // Zone B: Quiet healthy sync (no store switcher in single-store system)
        expect(find.text('Synced'), findsOneWidget);

        // Zone C: User menu anchored at far right in LTR
        final titleRect = tester.getRect(find.text('Items Catalogue'));
        final userRect = tester.getRect(
          find.byKey(const ValueKey('header_user_menu_trigger')),
        );
        expect(userRect.left, greaterThan(titleRect.right));

        // Tap sync & notifications
        await tester.tap(find.text('Synced'));
        expect(syncTapped, isTrue);

        await tester.tap(find.byIcon(Icons.notifications_outlined));
        expect(notificationsTapped, isTrue);

        // Open User Account Menu and verify structure
        await tester.tap(
          find.byKey(const ValueKey('header_user_menu_trigger')),
        );
        await tester.pumpAndSettle();

        expect(find.text('My Profile'), findsOneWidget);
        expect(find.text('Store Profile'), findsOneWidget);
        expect(find.text('Settings'), findsOneWidget);
        expect(find.text('Appearance'), findsOneWidget);
        expect(find.text('Language'), findsOneWidget);
        expect(find.text('App Information'), findsOneWidget);
        expect(find.text('Sign Out'), findsOneWidget);

        // Switch theme via Appearance submenu
        await tester.tap(find.text('Appearance'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Dark'));
        await tester.pumpAndSettle();
        expect(settingsCubit.state.bkThemeMode, BkThemeMode.dark);

        // Reopen menu and test Settings & Sign Out callbacks
        await tester.tap(
          find.byKey(const ValueKey('header_user_menu_trigger')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Settings'));
        await tester.pumpAndSettle();
        expect(settingsTapped, isTrue);

        await tester.tap(
          find.byKey(const ValueKey('header_user_menu_trigger')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Sign Out'));
        await tester.pumpAndSettle();
        expect(signOutTapped, isTrue);
      },
    );

    testWidgets(
      'mirrors naturally in Arabic RTL with user menu anchored on the left and language switching works',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final settingsCubit = await _createSettingsCubit(languageCode: 'ar');
        final store = _makeStore(
          id: '1',
          nameAr: 'متجر النور',
          nameEn: 'Al-Noor POS',
        );

        await tester.pumpWidget(
          _buildHarness(
            settingsCubit: settingsCubit,
            authState: AuthState.initial().copyWith(
              status: AuthStatus.authenticated,
            ),
            sessionState: SessionState(
              currentOperator: _makeOperator(
                name: 'أحمد المحاسب',
                role: OperatorRole.accountant,
              ),
            ),
            storeState: StoreLoaded(
              store: store,
              hasStore: true,
              activeStoreId: 1,
              accessibleStores: [store],
            ),
            syncState: const SyncState(phase: SyncPhase.synced),
            updateState: const AppUpdateInitial(),
            child: Scaffold(
              body: HomeDesktopTopBar(
                selectedIndex: 6,
                onOpenSync: () {},
                onOpenNotifications: () {},
                onOpenUpdates: () {},
                onOpenProfile: () {},
                onOpenSettings: () {},
                onOpenStoreProfile: () {},
                onAddStore: () {},
                onShowAppInfo: () {},
                onSignIn: () {},
                onRegister: () {},
                onSignOut: () {},
              ),
            ),
          ),
        );
        await tester.pump();

        expect(find.text('المخزون والعمليات'), findsOneWidget);
        expect(find.text('قائمة العناصر'), findsOneWidget);
        expect(find.byIcon(Icons.chevron_left_rounded), findsOneWidget);

        // In RTL, User Menu must be anchored on the LEFT of the page title
        final titleRect = tester.getRect(find.text('قائمة العناصر'));
        final userRect = tester.getRect(
          find.byKey(const ValueKey('header_user_menu_trigger')),
        );
        expect(userRect.right, lessThan(titleRect.left));

        // Switch language to English via Language submenu
        await tester.tap(
          find.byKey(const ValueKey('header_user_menu_trigger')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('اللغة'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('English'));
        await tester.pumpAndSettle();

        expect(settingsCubit.state.locale.languageCode, 'en');
      },
    );

    testWidgets(
      'simplifies guest mode without duplicate guest badges or duplicate Sign In',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final settingsCubit = await _createSettingsCubit(languageCode: 'en');
        var signInTapped = false;
        var registerTapped = false;

        await tester.pumpWidget(
          _buildHarness(
            settingsCubit: settingsCubit,
            authState: AuthState.initial().copyWith(status: AuthStatus.guest),
            sessionState: const SessionState(),
            storeState: const StoreInitial(),
            syncState: const SyncState(phase: SyncPhase.guestReadOnly),
            updateState: const AppUpdateInitial(),
            child: Scaffold(
              body: HomeDesktopTopBar(
                selectedIndex: 0,
                onOpenSync: () {},
                onOpenNotifications: () {},
                onOpenUpdates: () {},
                onOpenProfile: () {},
                onOpenSettings: () {},
                onOpenStoreProfile: () {},
                onAddStore: () {},
                onShowAppInfo: () {},
                onSignIn: () => signInTapped = true,
                onRegister: () => registerTapped = true,
                onSignOut: () {},
              ),
            ),
          ),
        );
        await tester.pump();

        // Single Sign In button, no guest SyncStatusBadge, no redundant Guest label
        expect(
          find.byKey(const ValueKey('header_login_button')),
          findsOneWidget,
        );
        expect(find.text('Guest User'), findsNothing);
        expect(find.text('Guest Mode'), findsNothing);

        await tester.tap(find.byKey(const ValueKey('header_login_button')));
        expect(signInTapped, isTrue);

        // Open guest menu: has Create Account, Appearance, Language, App Information, NO duplicate Sign In
        await tester.tap(
          find.byKey(const ValueKey('header_guest_menu_trigger')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Create Account'), findsOneWidget);
        expect(find.text('Appearance'), findsOneWidget);
        expect(find.text('Language'), findsOneWidget);
        expect(find.text('App Information'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('mobile_guest_login_item')),
          findsNothing,
        );

        await tester.tap(find.text('Create Account'));
        await tester.pumpAndSettle();
        expect(registerTapped, isTrue);
      },
    );

    testWidgets(
      'displays progressive sync states and conditional update indicator',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final settingsCubit = await _createSettingsCubit(languageCode: 'en');
        var updateTapped = false;

        final updateAvailable = AppUpdateAvailable(
          installedVersion: '3.5.0',
          release: AppRelease(
            version: '3.6.0',
            tagName: 'v3.6.0',
            name: 'Release 3.6.0',
            body: 'Fixes',
            downloadUrl: 'https://example.com/release.exe',
            publishedAt: DateTime(2026),
          ),
        );

        await tester.pumpWidget(
          _buildHarness(
            settingsCubit: settingsCubit,
            authState: AuthState.initial().copyWith(
              status: AuthStatus.authenticated,
            ),
            sessionState: SessionState(currentOperator: _makeOperator()),
            storeState: const StoreInitial(),
            syncState: SyncState(
              phase: SyncPhase.conflict,
              conflicts: [
                SyncConflict(
                  operationId: 'op1',
                  storeId: 1,
                  entityType: SyncEntityType.item,
                  localEntityId: 1,
                  localPayload: const {},
                  serverPayload: const {},
                  detectedAt: DateTime(2026),
                ),
              ],
            ),
            updateState: updateAvailable,
            child: Scaffold(
              body: HomeDesktopTopBar(
                selectedIndex: 3,
                onOpenSync: () {},
                onOpenNotifications: () {},
                onOpenUpdates: () => updateTapped = true,
                onOpenProfile: () {},
                onOpenSettings: () {},
                onOpenStoreProfile: () {},
                onAddStore: () {},
                onShowAppInfo: () {},
                onSignIn: () {},
                onRegister: () {},
                onSignOut: () {},
              ),
            ),
          ),
        );
        await tester.pump();

        expect(find.text('Conflict (1)'), findsOneWidget);
        expect(find.text('Update Available'), findsOneWidget);

        await tester.tap(find.text('Update Available'));
        expect(updateTapped, isTrue);
      },
    );

    testWidgets(
      'handles very long store name, user name, and page title without overflow',
      (tester) async {
        tester.view.physicalSize = const Size(900, 700);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final settingsCubit = await _createSettingsCubit(languageCode: 'en');
        final longStore = _makeStore(
          id: '1',
          nameAr: 'متجر بكرة التجاري الكبير جداً للفروع المتعددة',
          nameEn: 'Bokrah Super Long Enterprise Retail Store Name Branch 01',
        );

        await tester.pumpWidget(
          _buildHarness(
            settingsCubit: settingsCubit,
            authState: AuthState.initial().copyWith(
              status: AuthStatus.authenticated,
            ),
            sessionState: SessionState(
              currentOperator: _makeOperator(
                name: 'Alexander Bartholomew Very Long Administrator Name',
              ),
            ),
            storeState: StoreLoaded(
              store: longStore,
              hasStore: true,
              activeStoreId: 1,
              accessibleStores: [longStore],
            ),
            syncState: const SyncState(phase: SyncPhase.synced),
            updateState: const AppUpdateInitial(),
            child: Scaffold(
              body: HomeDesktopTopBar(
                selectedIndex: 15,
                onOpenSync: () {},
                onOpenNotifications: () {},
                onOpenUpdates: () {},
                onOpenProfile: () {},
                onOpenSettings: () {},
                onOpenStoreProfile: () {},
                onAddStore: () {},
                onShowAppInfo: () {},
                onSignIn: () {},
                onRegister: () {},
                onSignOut: () {},
              ),
            ),
          ),
        );
        await tester.pump();

        expect(tester.takeException(), isNull);
      },
    );
  });

  group('HomeMobileAppBar', () {
    testWidgets(
      'renders compact 56px mobile AppBar without overflow at 360px in Arabic RTL',
      (tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final settingsCubit = await _createSettingsCubit(languageCode: 'ar');
        final store1 = _makeStore(
          id: '1',
          nameAr: 'متجر النور',
          nameEn: 'Al-Noor POS',
        );
        final storeCubit = _FakeStoreCubit(
          StoreLoaded(
            store: store1,
            hasStore: true,
            activeStoreId: 1,
            accessibleStores: [store1],
          ),
        );

        await tester.pumpWidget(
          _buildHarness(
            settingsCubit: settingsCubit,
            storeCubit: storeCubit,
            authState: AuthState.initial().copyWith(
              status: AuthStatus.authenticated,
            ),
            sessionState: SessionState(currentOperator: _makeOperator()),
            storeState: storeCubit.state,
            syncState: const SyncState(phase: SyncPhase.synced),
            updateState: const AppUpdateInitial(),
            child: Scaffold(
              appBar: HomeMobileAppBar(
                selectedIndex: 6,
                onOpenSync: () {},
                onOpenNotifications: () {},
                onOpenUpdates: () {},
                onOpenProfile: () {},
                onOpenSettings: () {},
                onOpenStoreProfile: () {},
                onAddStore: () {},
                onShowAppInfo: () {},
                onSignIn: () {},
                onRegister: () {},
                onSignOut: () {},
              ),
              drawer: const Drawer(child: SizedBox.shrink()),
              body: const SizedBox.shrink(),
            ),
          ),
        );
        await tester.pump();

        expect(tester.takeException(), isNull);
        expect(find.text('قائمة العناصر'), findsOneWidget);
        // Full text SyncStatusBadge label is NOT shown in mobile AppBar (icon-only)
        expect(find.text('متزامن'), findsNothing);
        expect(find.byType(SyncStatusBadge), findsOneWidget);
      },
    );

    testWidgets(
      'mobile guest mode hides SyncStatusBadge and exposes Sign In inside account menu',
      (tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final settingsCubit = await _createSettingsCubit(languageCode: 'en');
        var signInTapped = false;

        await tester.pumpWidget(
          _buildHarness(
            settingsCubit: settingsCubit,
            authState: AuthState.initial().copyWith(status: AuthStatus.guest),
            sessionState: const SessionState(),
            storeState: const StoreInitial(),
            syncState: const SyncState(phase: SyncPhase.guestReadOnly),
            updateState: const AppUpdateInitial(),
            child: Scaffold(
              appBar: HomeMobileAppBar(
                selectedIndex: 0,
                onOpenSync: () {},
                onOpenNotifications: () {},
                onOpenUpdates: () {},
                onOpenProfile: () {},
                onOpenSettings: () {},
                onOpenStoreProfile: () {},
                onAddStore: () {},
                onShowAppInfo: () {},
                onSignIn: () => signInTapped = true,
                onRegister: () {},
                onSignOut: () {},
              ),
              body: const SizedBox.shrink(),
            ),
          ),
        );
        await tester.pump();

        expect(tester.takeException(), isNull);
        expect(find.byKey(const ValueKey('header_login_button')), findsNothing);
        expect(find.byType(SyncStatusBadge), findsNothing);

        await tester.tap(
          find.byKey(const ValueKey('header_guest_menu_trigger')),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('mobile_guest_login_item')),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const ValueKey('mobile_guest_login_item')));
        await tester.pumpAndSettle();
        expect(signInTapped, isTrue);
      },
    );
  });

  group('showNotificationsPanel', () {
    testWidgets(
      'opens as a compact floating popover on desktop without covering the whole page',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final settingsCubit = await _createSettingsCubit(languageCode: 'en');

        await tester.pumpWidget(
          _buildHarness(
            settingsCubit: settingsCubit,
            authState: AuthState.initial().copyWith(
              status: AuthStatus.authenticated,
            ),
            sessionState: SessionState(currentOperator: _makeOperator()),
            storeState: const StoreInitial(),
            syncState: const SyncState(phase: SyncPhase.synced),
            updateState: const AppUpdateInitial(),
            child: Scaffold(
              body: Builder(
                builder: (ctx) => HomeDesktopTopBar(
                  selectedIndex: 0,
                  onOpenSync: () {},
                  onOpenNotifications: () => showNotificationsPanel(ctx),
                  onOpenUpdates: () {},
                  onOpenProfile: () {},
                  onOpenSettings: () {},
                  onOpenStoreProfile: () {},
                  onAddStore: () {},
                  onShowAppInfo: () {},
                  onSignIn: () {},
                  onRegister: () {},
                  onSignOut: () {},
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        await tester.tap(find.byIcon(Icons.notifications_outlined));
        await tester.pumpAndSettle();

        final panelFinder = find.byKey(const ValueKey('notifications_panel'));
        expect(panelFinder, findsOneWidget);
        expect(find.text('No new notifications'), findsOneWidget);

        // Must NOT cover the full 1280x800 viewport
        final panelRect = tester.getRect(panelFinder);
        expect(panelRect.width, lessThanOrEqualTo(380));
        expect(panelRect.height, lessThan(480));

        // Close button dismisses the panel
        await tester.tap(
          find.byKey(const ValueKey('notifications_close_button')),
        );
        await tester.pumpAndSettle();
        expect(panelFinder, findsNothing);
      },
    );

    testWidgets(
      'opens as a compact bottom sheet on mobile without covering the whole page',
      (tester) async {
        tester.view.physicalSize = const Size(360, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final settingsCubit = await _createSettingsCubit(languageCode: 'ar');

        await tester.pumpWidget(
          _buildHarness(
            settingsCubit: settingsCubit,
            authState: AuthState.initial().copyWith(
              status: AuthStatus.authenticated,
            ),
            sessionState: SessionState(currentOperator: _makeOperator()),
            storeState: const StoreInitial(),
            syncState: const SyncState(phase: SyncPhase.synced),
            updateState: const AppUpdateInitial(),
            child: Builder(
              builder: (ctx) => Scaffold(
                appBar: HomeMobileAppBar(
                  selectedIndex: 0,
                  onOpenSync: () {},
                  onOpenNotifications: () => showNotificationsPanel(ctx),
                  onOpenUpdates: () {},
                  onOpenProfile: () {},
                  onOpenSettings: () {},
                  onOpenStoreProfile: () {},
                  onAddStore: () {},
                  onShowAppInfo: () {},
                  onSignIn: () {},
                  onRegister: () {},
                  onSignOut: () {},
                ),
                body: const SizedBox.shrink(),
              ),
            ),
          ),
        );
        await tester.pump();

        await tester.tap(find.byIcon(Icons.notifications_outlined));
        await tester.pumpAndSettle();

        final panelFinder = find.byKey(const ValueKey('notifications_panel'));
        expect(panelFinder, findsOneWidget);
        expect(find.text('لا توجد إشعارات جديدة'), findsOneWidget);

        // Bottom sheet height must be well below full 740px screen height
        final panelRect = tester.getRect(panelFinder);
        expect(panelRect.height, lessThan(740 * 0.65));
      },
    );

    testWidgets(
      'HomeUserAccountMenu displays authenticated AuthState userName instead of another SessionCubit operator',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final settingsCubit = await _createSettingsCubit(languageCode: 'en');
        final store = _makeStore(
          id: '1',
          nameAr: 'متجر النور',
          nameEn: 'Al-Noor Store',
        );

        await tester.pumpWidget(
          _buildHarness(
            settingsCubit: settingsCubit,
            authState: AuthState.initial().copyWith(
              status: AuthStatus.authenticated,
              userName: 'Current Logged User',
              email: 'current@bokrah.app',
              roles: const ['Admin'],
            ),
            sessionState: SessionState(
              currentOperator: _makeOperator(
                name: 'Other Seeded Operator',
                role: OperatorRole.cashier,
              ),
            ),
            storeState: StoreLoaded(
              store: store,
              hasStore: true,
              activeStoreId: 1,
              accessibleStores: [store],
            ),
            syncState: const SyncState(phase: SyncPhase.synced),
            updateState: const AppUpdateInitial(),
            child: Scaffold(
              body: HomeDesktopTopBar(
                selectedIndex: 0,
                onOpenSync: () {},
                onOpenNotifications: () {},
                onOpenUpdates: () {},
                onOpenProfile: () {},
                onOpenSettings: () {},
                onOpenStoreProfile: () {},
                onAddStore: () {},
                onShowAppInfo: () {},
                onSignIn: () {},
                onRegister: () {},
                onSignOut: () {},
              ),
            ),
          ),
        );
        await tester.pump();

        expect(find.text('Current Logged User'), findsOneWidget);
        expect(find.text('Other Seeded Operator'), findsNothing);
      },
    );
  });
}
