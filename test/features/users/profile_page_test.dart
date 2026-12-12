import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/core/auth/app_access_guard.dart';
import 'package:bokrah_retailer/app/features/auth/data/datasources/auth_token_storage.dart';
import 'package:bokrah_retailer/app/features/auth/data/services/mock_auth_service.dart';
import 'package:bokrah_retailer/app/features/auth/presentation/cubits/auth_cubit.dart';
import 'package:bokrah_retailer/app/features/auth/presentation/cubits/auth_state.dart';
import 'package:bokrah_retailer/app/features/home/widgets/home_desktop_menu_bar.dart';
import 'package:bokrah_retailer/app/features/settings/data/datasources/settings_local_datasource.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/cubits/settings_cubit.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/cubits/settings_state.dart';
import 'package:bokrah_retailer/app/features/users/data/models/user_profile_dto.dart';
import 'package:bokrah_retailer/app/features/users/data/models/working_day_model.dart';
import 'package:bokrah_retailer/app/features/users/data/services/profile_service.dart';
import 'package:bokrah_retailer/app/features/users/data/services/working_days_service.dart';
import 'package:bokrah_retailer/app/features/users/presentation/pages/profile_page.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeProfileService implements ProfileService {
  UserProfileDto stored;
  int getCount = 0;

  _FakeProfileService(this.stored);

  @override
  Future<UserProfileDto> getProfile() async {
    getCount++;
    return stored;
  }

  @override
  Future<UserProfileDto> updateProfile(UserProfileDto profile) async {
    stored = profile.copyWith(id: stored.id);
    return stored;
  }

  @override
  Future<String?> uploadProfileImage({
    required List<int> fileBytes,
    required String fileName,
  }) async {
    return 'https://example.com/$fileName';
  }

  @override
  Future<void> changePassword({
    required String newPassword,
    required String confirmedPassword,
  }) async {}
}

class _FakeWorkingDaysService implements WorkingDaysService {
  @override
  Future<List<WorkingDayModel>> getWorkingDays({int? userId}) async => const [];

  @override
  Future<WorkingDayModel> createWorkingDay(WorkingDayModel workingDay) async =>
      workingDay;

  @override
  Future<bool> deleteWorkingDay(int id) async => true;

  @override
  Future<List<WorkingDayModel>> saveWorkingDaysForUser({
    required int userId,
    required List<WorkingDayModel> days,
  }) async => days;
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

Widget _wrap({
  required SettingsCubit settingsCubit,
  required AuthCubit authCubit,
  required Widget child,
}) {
  return MultiBlocProvider(
    providers: [
      BlocProvider<SettingsCubit>.value(value: settingsCubit),
      BlocProvider<AuthCubit>.value(value: authCubit),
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

// 1x1 transparent PNG bytes for avatar image testing.
final Uint8List _samplePngBytes = Uint8List.fromList(<int>[
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1F,
  0x15,
  0xC4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x0A,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9C,
  0x63,
  0x00,
  0x01,
  0x00,
  0x00,
  0x05,
  0x00,
  0x01,
  0x0D,
  0x0A,
  0x2D,
  0xB4,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4E,
  0x44,
  0xAE,
  0x42,
  0x60,
  0x82,
]);

void main() {
  testWidgets(
    'renders embedded ProfilePage without duplicate AppBar in English LTR and High Contrast',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final settingsCubit = await _createSettingsCubit(
        languageCode: 'en',
        themeMode: BkThemeMode.highContrast,
      );
      addTearDown(settingsCubit.close);

      final authCubit = AuthCubit(
        authService: MockAuthService(tokenStorage: InMemoryAuthTokenStorage()),
      );
      addTearDown(authCubit.close);
      await authCubit.syncProfile(
        userName: 'Mahfoud Owner',
        email: 'owner@bokrah.app',
      );

      final profileService = _FakeProfileService(
        const UserProfileDto(
          id: 7,
          fullName: 'Mahfoud Owner',
          email: 'owner@bokrah.app',
          phoneNumbers: [
            ProfilePhoneNumberDto(number: '0501234567', type: 'Mobile'),
          ],
        ),
      );

      await tester.pumpWidget(
        _wrap(
          settingsCubit: settingsCubit,
          authCubit: authCubit,
          child: ProfilePage(
            showAppBar: false,
            profileService: profileService,
            workingDaysService: _FakeWorkingDaysService(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(AppBar), findsNothing);
      expect(find.text('Basic Information'), findsOneWidget);
      expect(find.text('Phone Numbers'), findsOneWidget);
      expect(find.text('Change Password'), findsOneWidget);
      expect(find.text('Active & Verified'), findsOneWidget);

      // Embedded refresh button works
      await tester.tap(find.byKey(const ValueKey('profile_refresh_button')));
      await tester.pumpAndSettle();
      expect(profileService.getCount, greaterThanOrEqualTo(2));
    },
  );

  testWidgets(
    'renders standalone ProfilePage with Fluent AppBar in Arabic RTL',
    (tester) async {
      tester.view.physicalSize = const Size(1024, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final settingsCubit = await _createSettingsCubit(languageCode: 'ar');
      addTearDown(settingsCubit.close);

      final authCubit = AuthCubit(
        authService: MockAuthService(tokenStorage: InMemoryAuthTokenStorage()),
      );
      addTearDown(authCubit.close);

      final profileService = _FakeProfileService(
        const UserProfileDto(
          id: 3,
          fullName: 'أحمد المدير',
          email: 'ahmed@bokrah.app',
        ),
      );

      await tester.pumpWidget(
        _wrap(
          settingsCubit: settingsCubit,
          authCubit: authCubit,
          child: ProfilePage(
            showAppBar: true,
            profileService: profileService,
            workingDaysService: _FakeWorkingDaysService(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(AppBar), findsOneWidget);
      expect(find.text('ملفي الشخصي'), findsOneWidget);
      expect(find.text('البيانات الأساسية'), findsOneWidget);
      expect(find.text('أرقام الهاتف'), findsOneWidget);
      expect(find.text('تغيير كلمة المرور'), findsOneWidget);
    },
  );

  testWidgets(
    'saving ProfilePage syncs updated name and avatar live to HomeDesktopMenuBar',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final settingsCubit = await _createSettingsCubit(languageCode: 'en');
      addTearDown(settingsCubit.close);

      final authCubit = AuthCubit(
        authService: MockAuthService(tokenStorage: InMemoryAuthTokenStorage()),
      );
      addTearDown(authCubit.close);
      authCubit.emit(
        AuthState.initial().copyWith(
          status: AuthStatus.authenticated,
          userName: 'Initial Name',
          email: 'initial@bokrah.app',
          roles: const ['Admin'],
        ),
      );

      final profileService = _FakeProfileService(
        const UserProfileDto(
          id: 9,
          fullName: 'Initial Name',
          email: 'initial@bokrah.app',
          phoneNumbers: [
            ProfilePhoneNumberDto(number: '0500000001', type: 'Mobile'),
          ],
        ),
      );

      await tester.pumpWidget(
        _wrap(
          settingsCubit: settingsCubit,
          authCubit: authCubit,
          child: Scaffold(
            body: Column(
              children: [
                HomeDesktopMenuBar(
                  selectedIndex: 12,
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
                  onOpenOnboarding: () {},
                  onOpenKeyboardShortcuts: () {},
                  onShowAppInfo: () {},
                  onSignIn: () {},
                  onRegister: () {},
                  onSignOut: () {},
                ),
                Expanded(
                  child: ProfilePage(
                    showAppBar: false,
                    profileService: profileService,
                    workingDaysService: _FakeWorkingDaysService(),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Update full name on ProfilePage and save
      await tester.enterText(
        find.byKey(const ValueKey('profile_full_name_field')),
        'Updated Operator',
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('profile_save_button')),
      );
      await tester.tap(find.byKey(const ValueKey('profile_save_button')));
      await tester.pumpAndSettle();

      // Top bar reflects updated name immediately
      expect(authCubit.state.userName, 'Updated Operator');
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('home_desktop_menu_bar')),
          matching: find.text('Updated Operator'),
        ),
        findsOneWidget,
      );

      // Syncing profile photo bytes updates the top bar BkAvatar image provider
      await authCubit.syncProfile(profileImageBytes: _samplePngBytes);
      await tester.pump();

      final avatar = tester.widget<BkAvatar>(
        find.descendant(
          of: find.byKey(const ValueKey('home_desktop_menu_bar')),
          matching: find.byType(BkAvatar),
        ),
      );
      expect(avatar.image, isA<MemoryImage>());
      expect(avatar.size, 28);
    },
  );
}
