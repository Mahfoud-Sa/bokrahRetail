import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/features/settings/data/datasources/settings_local_datasource.dart';
import 'package:bokrah_retailer/app/features/settings/data/services/desktop_icon_host.dart';
import 'package:bokrah_retailer/app/features/settings/data/services/icon_image_processor.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/cubits/app_icon_cubit.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/cubits/settings_cubit.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/pages/settings_page.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/widgets/app_brand_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';

class _FakeHost implements DesktopIconHost {
  @override
  bool isWindows;
  final Directory supportDir;
  final Uint8List defaultIconBytes;
  bool launched = false;
  final Completer<void> launchedCompleter = Completer<void>();

  _FakeHost({
    required this.supportDir,
    required this.defaultIconBytes,
    this.isWindows = true,
  });

  @override
  Future<bool> canWriteInstallDirectory() async => true;

  @override
  Future<void> flushAndCloseLocalStorage() async {}

  @override
  Future<String> getCurrentBuildSignature() async => '1.0.3+1:100';

  @override
  Future<String?> getExecutablePath() async => r'C:\App\bokrah_retailer.exe';

  @override
  Future<String?> getHelperExecutablePath() async =>
      r'C:\App\bokrah_icon_patcher.exe';

  @override
  Future<String?> getInstalledAppIconPath() async => r'C:\App\app_icon.ico';

  @override
  Future<Directory> getSupportDirectory() async => supportDir;

  @override
  Future<void> launchPatcherAndExit({
    required String exePath,
    required String icoPath,
    String? appIcoPath,
    required String statusPath,
  }) async {
    launched = true;
    if (!launchedCompleter.isCompleted) {
      launchedCompleter.complete();
    }
  }

  @override
  Future<Uint8List> loadDefaultIconAsset() async => defaultIconBytes;
}

Uint8List _makePng() {
  final image = img.Image(width: 48, height: 48, numChannels: 4);
  img.fill(image, color: img.ColorRgba8(0, 120, 215, 255));
  return Uint8List.fromList(img.encodePng(image));
}

void main() {
  late Directory tempDir;
  late SharedPreferences prefs;
  late Uint8List defaultIco;

  setUp(() async {
    SharedPreferences.setMockInitialValues({'language_code': 'en'});
    prefs = await SharedPreferences.getInstance();
    tempDir = await Directory.systemTemp.createTemp('bokrah_settings_ui_test_');
    defaultIco = const IconImageProcessor()
        .processBytes(bytes: _makePng(), fileName: 'def.png')
        .icoBytes;
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  Widget buildHarness({
    required SettingsCubit settingsCubit,
    required AppIconCubit appIconCubit,
    required bool canManageAppIcon,
    Locale locale = const Locale('en'),
  }) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<SettingsCubit>.value(value: settingsCubit),
        BlocProvider<AppIconCubit>.value(value: appIconCubit),
      ],
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: SettingsPage(canManageAppIconOverride: canManageAppIcon),
      ),
    );
  }

  testWidgets('hides Custom App Icon section for non-Admin / Guest users', (
    tester,
  ) async {
    final settingsCubit = SettingsCubit(
      localDataSource: SettingsLocalDataSource(sharedPreferences: prefs),
    );
    final host = _FakeHost(supportDir: tempDir, defaultIconBytes: defaultIco);
    final appIconCubit = AppIconCubit(host: host);
    addTearDown(() async {
      await settingsCubit.close();
      await appIconCubit.close();
    });

    await tester.pumpWidget(
      buildHarness(
        settingsCubit: settingsCubit,
        appIconCubit: appIconCubit,
        canManageAppIcon: false,
      ),
    );
    await tester.pump();

    expect(find.text('Appearance & Language'), findsOneWidget);
    expect(find.text('Custom App Icon'), findsNothing);
  });

  testWidgets('hides Custom App Icon section on non-Windows even for Admins', (
    tester,
  ) async {
    final settingsCubit = SettingsCubit(
      localDataSource: SettingsLocalDataSource(sharedPreferences: prefs),
    );
    final host = _FakeHost(
      supportDir: tempDir,
      defaultIconBytes: defaultIco,
      isWindows: false,
    );
    final appIconCubit = AppIconCubit(host: host);
    addTearDown(() async {
      await settingsCubit.close();
      await appIconCubit.close();
    });

    await tester.pumpWidget(
      buildHarness(
        settingsCubit: settingsCubit,
        appIconCubit: appIconCubit,
        canManageAppIcon: true,
      ),
    );
    await tester.pump();

    expect(find.text('Appearance & Language'), findsOneWidget);
    expect(find.text('Custom App Icon'), findsNothing);
  });

  testWidgets(
    'shows Custom App Icon section for Windows Admin and confirms restart on Apply',
    (tester) async {
      final settingsCubit = SettingsCubit(
        localDataSource: SettingsLocalDataSource(sharedPreferences: prefs),
      );
      final host = _FakeHost(
        supportDir: tempDir,
        defaultIconBytes: defaultIco,
        isWindows: true,
      );
      final appIconCubit = AppIconCubit(host: host);
      addTearDown(() async {
        await settingsCubit.close();
        await appIconCubit.close();
      });

      await tester.runAsync(() => appIconCubit.initialize());

      await tester.pumpWidget(
        buildHarness(
          settingsCubit: settingsCubit,
          appIconCubit: appIconCubit,
          canManageAppIcon: true,
        ),
      );
      await tester.pump();

      expect(find.text('Custom App Icon'), findsOneWidget);
      expect(
        find.text('Drag & drop an image here, or click to browse'),
        findsOneWidget,
      );

      // Simulate selecting a valid image through the cubit.
      await tester.runAsync(
        () => appIconCubit.selectBytes(bytes: _makePng(), fileName: 'shop.png'),
      );
      await tester.pump();

      expect(find.text('Live Square Preview'), findsOneWidget);
      expect(find.text('shop.png'), findsOneWidget);

      final applyButton = find.text('Apply Icon');
      await tester.ensureVisible(applyButton);
      await tester.tap(applyButton);
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Restart Required'), findsOneWidget);

      await tester.tap(find.text('Confirm & Restart'));
      for (var i = 0; i < 20 && !host.launched; i++) {
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
      }
      await tester.pump();

      expect(host.launched, isTrue);
    },
  );

  testWidgets('renders cleanly in Arabic RTL', (tester) async {
    SharedPreferences.setMockInitialValues({'language_code': 'ar'});
    final arPrefs = await SharedPreferences.getInstance();
    final settingsCubit = SettingsCubit(
      localDataSource: SettingsLocalDataSource(sharedPreferences: arPrefs),
    );
    final host = _FakeHost(
      supportDir: tempDir,
      defaultIconBytes: defaultIco,
      isWindows: true,
    );
    final appIconCubit = AppIconCubit(host: host);
    addTearDown(() async {
      await settingsCubit.close();
      await appIconCubit.close();
    });

    await tester.runAsync(() => appIconCubit.initialize());

    await tester.pumpWidget(
      buildHarness(
        settingsCubit: settingsCubit,
        appIconCubit: appIconCubit,
        canManageAppIcon: true,
        locale: const Locale('ar'),
      ),
    );
    await tester.pump();

    expect(find.text('الإعدادات والمظهر'), findsAtLeastNWidgets(1));
    expect(find.text('أيقونة التطبيق المخصصة'), findsOneWidget);
  });

  testWidgets(
    'AppBrandIcon renders default icon when inactive and custom image when active',
    (tester) async {
      final host = _FakeHost(
        supportDir: tempDir,
        defaultIconBytes: defaultIco,
        isWindows: true,
      );
      final appIconCubit = AppIconCubit(host: host);
      addTearDown(appIconCubit.close);

      await tester.runAsync(() => appIconCubit.initialize());

      await tester.pumpWidget(
        BlocProvider<AppIconCubit>.value(
          value: appIconCubit,
          child: const MaterialApp(
            home: Scaffold(body: AppBrandIcon(size: 42)),
          ),
        ),
      );
      await tester.pump();

      expect(find.byIcon(Icons.storefront_rounded), findsOneWidget);
      expect(
        find.byKey(const ValueKey('custom_app_brand_icon_image')),
        findsNothing,
      );

      // Simulate active custom icon committed after patch success.
      await tester.runAsync(() async {
        await appIconCubit.selectBytes(bytes: _makePng(), fileName: 'logo.png');
        await appIconCubit.applySelectedIcon();
        await File(
          '${tempDir.path}/patch_status.json',
        ).writeAsString('{"success":true,"code":"ok","message":""}');
        await appIconCubit.initialize();
      });
      await tester.pump();

      expect(
        find.byKey(const ValueKey('custom_app_brand_icon_image')),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.storefront_rounded), findsNothing);
    },
  );
}
