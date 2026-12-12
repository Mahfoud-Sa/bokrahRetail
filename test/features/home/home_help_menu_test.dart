import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/auth/presentation/cubits/auth_cubit.dart';
import 'package:bokrah_retailer/app/features/auth/presentation/cubits/auth_state.dart';
import 'package:bokrah_retailer/app/features/autoUpdate/presentation/cubits/app_update_cubit.dart';
import 'package:bokrah_retailer/app/features/autoUpdate/presentation/cubits/app_update_state.dart';
import 'package:bokrah_retailer/app/core/auth/app_access_guard.dart';
import 'package:bokrah_retailer/app/features/home/widgets/home_desktop_menu_bar.dart';
import 'package:bokrah_retailer/app/features/home/widgets/home_help_menu.dart';
import 'package:bokrah_retailer/app/features/onboarding/onboarding.dart';
import 'package:bokrah_retailer/app/features/home/widgets/home_top_bar.dart';
import 'package:bokrah_retailer/app/features/settings/data/datasources/settings_local_datasource.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/cubits/settings_cubit.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/cubits/settings_state.dart';
import 'package:bokrah_retailer/app/features/store/presentation/cubits/store_cubit.dart';
import 'package:bokrah_retailer/app/features/store/presentation/cubits/store_state.dart';
import 'package:bokrah_retailer/app/features/sync/presentation/cubits/sync_cubit.dart';
import 'package:bokrah_retailer/app/features/sync/presentation/cubits/sync_state.dart';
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
  _FakeStoreCubit(super.initialState);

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
  required Widget child,
  AuthStatus authStatus = AuthStatus.authenticated,
}) {
  return MultiBlocProvider(
    providers: [
      BlocProvider<SettingsCubit>.value(value: settingsCubit),
      BlocProvider<AuthCubit>.value(
        value: _FakeAuthCubit(
          AuthState.initial().copyWith(status: authStatus),
        ),
      ),
      BlocProvider<SessionCubit>.value(
        value: _FakeSessionCubit(const SessionState()),
      ),
      BlocProvider<StoreCubit>.value(
        value: _FakeStoreCubit(const StoreInitial()),
      ),
      BlocProvider<SyncCubit>.value(
        value: _FakeSyncCubit(const SyncState(phase: SyncPhase.synced)),
      ),
      BlocProvider<AppUpdateCubit>.value(
        value: _FakeAppUpdateCubit(const AppUpdateInitial()),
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
  group('HomeHelpMenu & KeyboardShortcutsDialog', () {
    testWidgets(
      'opens help menu and displays keyboard shortcuts dialog in English LTR',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final settingsCubit = await _createSettingsCubit(languageCode: 'en');

        await tester.pumpWidget(
          _buildHarness(
            settingsCubit: settingsCubit,
            child: Scaffold(
              body: Builder(
                builder: (context) => HomeHelpMenu(
                  onOpenKeyboardShortcuts: () =>
                      showKeyboardShortcutsDialog(context),
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        final helpTrigger = find.byKey(
          const ValueKey('header_help_menu_trigger'),
        );
        expect(helpTrigger, findsOneWidget);
        expect(find.byIcon(Icons.help_outline_rounded), findsOneWidget);

        // Open Help dropdown menu
        await tester.tap(helpTrigger);
        await tester.pumpAndSettle();

        final shortcutsItem = find.byKey(
          const ValueKey('help_menu_keyboard_shortcuts_item'),
        );
        expect(shortcutsItem, findsOneWidget);
        expect(find.text('Keyboard Shortcuts'), findsOneWidget);

        // Tap Keyboard Shortcuts to open dialog
        await tester.tap(shortcutsItem);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('keyboard_shortcuts_dialog')),
          findsOneWidget,
        );
        expect(find.text('General'), findsOneWidget);
        expect(find.text('Navigation'), findsOneWidget);
        expect(find.text('Show keyboard shortcuts'), findsOneWidget);
        expect(find.text('Go to Point of Sale (POS)'), findsOneWidget);

        // Close dialog via close icon button
        await tester.tap(
          find.byKey(const ValueKey('keyboard_shortcuts_close_button')),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('keyboard_shortcuts_dialog')),
          findsNothing,
        );
      },
    );

    testWidgets(
      'invokes custom onOpenKeyboardShortcuts callback when provided',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final settingsCubit = await _createSettingsCubit(languageCode: 'en');
        var shortcutsOpened = false;

        await tester.pumpWidget(
          _buildHarness(
            settingsCubit: settingsCubit,
            child: Scaffold(
              body: HomeHelpMenu(
                onOpenKeyboardShortcuts: () => shortcutsOpened = true,
              ),
            ),
          ),
        );
        await tester.pump();

        await tester.tap(
          find.byKey(const ValueKey('header_help_menu_trigger')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('help_menu_keyboard_shortcuts_item')),
        );
        await tester.pumpAndSettle();

        expect(shortcutsOpened, isTrue);
      },
    );

    testWidgets(
      'renders KeyboardShortcutsDialog cleanly in Arabic RTL and dark mode',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final settingsCubit = await _createSettingsCubit(
          languageCode: 'ar',
          themeMode: BkThemeMode.dark,
        );

        await tester.pumpWidget(
          _buildHarness(
            settingsCubit: settingsCubit,
            child: const Scaffold(body: KeyboardShortcutsDialog()),
          ),
        );
        await tester.pump();

        expect(tester.takeException(), isNull);
        expect(find.text('اختصارات لوحة المفاتيح'), findsOneWidget);
        expect(find.text('عام'), findsOneWidget);
        expect(find.text('التنقل'), findsOneWidget);
        expect(find.text('الانتقال إلى نقطة البيع'), findsOneWidget);
        expect(find.text('F1'), findsOneWidget);
      },
    );

    testWidgets(
      'opens AppOnboardingDialog from help menu and steps through all pages in English LTR',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final settingsCubit = await _createSettingsCubit(languageCode: 'en');

        await tester.pumpWidget(
          _buildHarness(
            settingsCubit: settingsCubit,
            child: Scaffold(
              body: Builder(
                builder: (context) => HomeHelpMenu(
                  onOpenKeyboardShortcuts: () =>
                      showKeyboardShortcutsDialog(context),
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        // Open Help dropdown menu
        await tester.tap(
          find.byKey(const ValueKey('header_help_menu_trigger')),
        );
        await tester.pumpAndSettle();

        final onboardingItem = find.byKey(
          const ValueKey('help_menu_onboarding_item'),
        );
        expect(onboardingItem, findsOneWidget);
        expect(find.text('Quick Start Guide'), findsOneWidget);

        // Tap Quick Start Guide to open onboarding dialog
        await tester.tap(onboardingItem);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('app_onboarding_dialog')),
          findsOneWidget,
        );
        expect(find.text('Step 1 of 4'), findsOneWidget);
        expect(find.text('Set Up Your Store & Team'), findsOneWidget);

        // Step 2
        await tester.tap(
          find.byKey(const ValueKey('app_onboarding_next_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Step 2 of 4'), findsOneWidget);
        expect(find.text('Catalog, Inventory & Purchases'), findsOneWidget);

        // Step back to Step 1
        await tester.tap(
          find.byKey(const ValueKey('app_onboarding_prev_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('Step 1 of 4'), findsOneWidget);

        // Advance to final step (Step 4)
        for (var i = 0; i < 3; i++) {
          await tester.tap(
            find.byKey(const ValueKey('app_onboarding_next_button')),
          );
          await tester.pumpAndSettle();
        }
        expect(find.text('Step 4 of 4'), findsOneWidget);
        expect(find.text('Document Designer & Printing'), findsOneWidget);

        // Finish onboarding
        await tester.tap(
          find.byKey(const ValueKey('app_onboarding_done_button')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('app_onboarding_dialog')),
          findsNothing,
        );
      },
    );

    testWidgets(
      'invokes custom onOpenOnboarding callback when provided',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final settingsCubit = await _createSettingsCubit(languageCode: 'en');
        var onboardingOpened = false;

        await tester.pumpWidget(
          _buildHarness(
            settingsCubit: settingsCubit,
            child: Scaffold(
              body: HomeHelpMenu(
                onOpenKeyboardShortcuts: () {},
                onOpenOnboarding: () => onboardingOpened = true,
              ),
            ),
          ),
        );
        await tester.pump();

        await tester.tap(
          find.byKey(const ValueKey('header_help_menu_trigger')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('help_menu_onboarding_item')),
        );
        await tester.pumpAndSettle();

        expect(onboardingOpened, isTrue);
      },
    );

    testWidgets(
      'renders AppOnboardingDialog cleanly in Arabic RTL and dark mode',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final settingsCubit = await _createSettingsCubit(
          languageCode: 'ar',
          themeMode: BkThemeMode.dark,
        );

        await tester.pumpWidget(
          _buildHarness(
            settingsCubit: settingsCubit,
            child: const Scaffold(body: AppOnboardingDialog()),
          ),
        );
        await tester.pump();

        expect(tester.takeException(), isNull);
        expect(find.text('مرحباً بك في بكرة للمتاجر'), findsOneWidget);
        expect(find.text('الخطوة 1 من 4'), findsOneWidget);
        expect(find.text('تهيئة المتجر وفريق العمل'), findsOneWidget);
      },
    );

    testWidgets(
      'runs TutorialCoachMark spotlight tour across mounted targets and finishes cleanly',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final settingsCubit = await _createSettingsCubit(languageCode: 'en');
        final posKey = GlobalKey();
        final purchasesKey = GlobalKey();
        final itemsKey = GlobalKey();
        final accountKey = GlobalKey();
        var finished = false;

        await tester.pumpWidget(
          _buildHarness(
            settingsCubit: settingsCubit,
            child: Scaffold(
              body: Column(
                children: [
                  Builder(
                    builder: (context) => HomeDesktopMenuBar(
                      selectedIndex: 0,
                      isSidebarVisible: true,
                      isGuest: false,
                      userState: AppUserState.authenticatedWithStore,
                      onSelectPage: (_) {},
                      onShowSidebar: () {},
                      onToggleSidebar: () {},
                      onOpenSync: () {},
                      onOpenNotifications: () {},
                      onOpenUpdates: () {},
                      onOpenProfile: () {},
                      onOpenSettings: () {},
                      onOpenStoreProfile: () {},
                      onAddStore: () {},
                      onOpenDocumentDesigner: () {},
                      onOpenOnboarding: () => showAppOnboardingTour(
                        context: context,
                        targets: HomeOnboardingTargets(
                          posKey: posKey,
                          purchasesKey: purchasesKey,
                          itemsKey: itemsKey,
                          accountMenuKey: accountKey,
                        ),
                        onFinish: () => finished = true,
                      ),
                      onOpenKeyboardShortcuts: () {},
                      onShowAppInfo: () {},
                      onSignIn: () {},
                      onRegister: () {},
                      onSignOut: () {},
                    ),
                  ),
                  HomeDesktopTopBar(
                    selectedIndex: 0,
                    accountMenuKey: accountKey,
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
                  Expanded(
                    child: Row(
                      children: [
                        SizedBox(
                          width: 240,
                          child: Column(
                            children: [
                              ListTile(key: posKey, title: const Text('POS')),
                              ListTile(
                                key: purchasesKey,
                                title: const Text('Purchases'),
                              ),
                              ListTile(
                                key: itemsKey,
                                title: const Text('Items'),
                              ),
                            ],
                          ),
                        ),
                        const Expanded(child: SizedBox()),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pump();

        Future<void> pumpCoachMarkTransition() async {
          for (var i = 0; i < 12; i++) {
            await tester.pump(const Duration(milliseconds: 100));
          }
        }

        // Trigger onboarding tour from Menu Bar Help menu
        await tester.tap(find.byKey(const ValueKey('menu_bar_help')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('menu_bar_onboarding')));
        await pumpCoachMarkTransition();

        expect(
          find.byKey(const ValueKey('onboarding_coach_mark_card')),
          findsOneWidget,
        );
        expect(find.text('Step 1 of 4'), findsOneWidget);

        // Advance through remaining steps
        for (var step = 2; step <= 4; step++) {
          await tester.tap(
            find.byKey(const ValueKey('onboarding_coach_next_button')),
          );
          await pumpCoachMarkTransition();
          expect(find.text('Step $step of 4'), findsOneWidget);
        }

        // Complete the tour
        await tester.tap(
          find.byKey(const ValueKey('onboarding_coach_done_button')),
        );
        await pumpCoachMarkTransition();

        expect(finished, isTrue);
        expect(
          find.byKey(const ValueKey('onboarding_coach_mark_card')),
          findsNothing,
        );
      },
    );

    testWidgets(
      'does not duplicate help icon in HomeDesktopTopBar',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final settingsCubit = await _createSettingsCubit(languageCode: 'en');

        await tester.pumpWidget(
          _buildHarness(
            settingsCubit: settingsCubit,
            authStatus: AuthStatus.guest,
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

        expect(
          find.byKey(const ValueKey('header_help_menu_trigger')),
          findsNothing,
        );
        expect(find.byIcon(Icons.help_outline_rounded), findsNothing);
      },
    );
  });
}
