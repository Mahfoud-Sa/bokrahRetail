import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/auth/presentation/cubits/auth_cubit.dart';
import 'package:bokrah_retailer/app/features/auth/presentation/cubits/auth_state.dart';
import 'package:bokrah_retailer/app/features/autoUpdate/presentation/cubits/app_update_cubit.dart';
import 'package:bokrah_retailer/app/features/autoUpdate/presentation/cubits/app_update_state.dart';
import 'package:bokrah_retailer/app/features/home/widgets/home_help_menu.dart';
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
}) {
  return MultiBlocProvider(
    providers: [
      BlocProvider<SettingsCubit>.value(value: settingsCubit),
      BlocProvider<AuthCubit>.value(
        value: _FakeAuthCubit(
          AuthState.initial().copyWith(status: AuthStatus.authenticated),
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
      'opens help menu next to notifications and displays keyboard shortcuts dialog in English LTR',
      (tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final settingsCubit = await _createSettingsCubit(languageCode: 'en');

        await tester.pumpWidget(
          _buildHarness(
            settingsCubit: settingsCubit,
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
  });
}
