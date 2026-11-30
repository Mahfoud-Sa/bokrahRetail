import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:bokrah_retailer/app/features/settings/data/services/desktop_icon_host.dart';
import 'package:bokrah_retailer/app/features/settings/data/services/icon_image_processor.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/cubits/app_icon_cubit.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/cubits/app_icon_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

class FakeDesktopIconHost implements DesktopIconHost {
  @override
  bool isWindows;

  final Directory supportDir;
  String? exePath;
  String? helperPath;
  String? appIcoPath;
  String buildSignature;
  bool writable;
  Uint8List defaultIconBytes;

  bool flushedAndClosed = false;
  Map<String, String?>? launchedPatcherCall;

  FakeDesktopIconHost({
    required this.supportDir,
    this.isWindows = true,
    this.exePath = r'C:\App\bokrah_retailer.exe',
    this.helperPath = r'C:\App\bokrah_icon_patcher.exe',
    this.appIcoPath = r'C:\App\app_icon.ico',
    this.buildSignature = '1.0.3+1:1000',
    this.writable = true,
    required this.defaultIconBytes,
  });

  @override
  Future<Directory> getSupportDirectory() async => supportDir;

  @override
  Future<String?> getExecutablePath() async => exePath;

  @override
  Future<String?> getHelperExecutablePath() async => helperPath;

  @override
  Future<String?> getInstalledAppIconPath() async => appIcoPath;

  @override
  Future<String> getCurrentBuildSignature() async => buildSignature;

  @override
  Future<bool> canWriteInstallDirectory() async => writable;

  @override
  Future<Uint8List> loadDefaultIconAsset() async => defaultIconBytes;

  @override
  Future<void> flushAndCloseLocalStorage() async {
    flushedAndClosed = true;
  }

  @override
  Future<void> launchPatcherAndExit({
    required String exePath,
    required String icoPath,
    String? appIcoPath,
    required String statusPath,
  }) async {
    launchedPatcherCall = {
      'exePath': exePath,
      'icoPath': icoPath,
      'appIcoPath': appIcoPath,
      'statusPath': statusPath,
    };
  }
}

Uint8List _samplePng() {
  final image = img.Image(width: 64, height: 32, numChannels: 4);
  img.fill(image, color: img.ColorRgba8(10, 150, 80, 255));
  return Uint8List.fromList(img.encodePng(image));
}

Uint8List _sampleIco() {
  return const IconImageProcessor()
      .processBytes(bytes: _samplePng(), fileName: 'default.png')
      .icoBytes;
}

void main() {
  late Directory tempDir;
  late FakeDesktopIconHost host;
  late AppIconCubit cubit;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('bokrah_icon_cubit_test_');
    host = FakeDesktopIconHost(
      supportDir: tempDir,
      defaultIconBytes: _sampleIco(),
    );
    cubit = AppIconCubit(host: host);
  });

  tearDown(() async {
    await cubit.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('AppIconCubit', () {
    test(
      'selectBytes validates, converts, and exposes live square preview',
      () async {
        await cubit.initialize();
        await cubit.selectBytes(bytes: _samplePng(), fileName: 'logo.png');

        expect(cubit.state.errorCode, isNull);
        expect(cubit.state.selectedFileName, 'logo.png');
        expect(cubit.state.selectedPreviewBytes, isNotNull);
        expect(cubit.state.selectedIcoBytes, isNotNull);
      },
    );

    test(
      'selectBytes surfaces unsupportedFormat error on invalid extension',
      () async {
        await cubit.initialize();
        await cubit.selectBytes(bytes: _samplePng(), fileName: 'logo.gif');

        expect(cubit.state.errorCode, AppIconErrorCode.unsupportedFormat);
        expect(cubit.state.selectedIcoBytes, isNull);
      },
    );

    test(
      'applySelectedIcon aborts before exit when install dir is read-only',
      () async {
        host.writable = false;
        await cubit.initialize();
        await cubit.selectBytes(bytes: _samplePng(), fileName: 'logo.png');

        await cubit.applySelectedIcon();

        expect(cubit.state.errorCode, AppIconErrorCode.installDirNotWritable);
        expect(host.flushedAndClosed, isFalse);
        expect(host.launchedPatcherCall, isNull);
      },
    );

    test(
      'applySelectedIcon stages ICO, closes storage, launches helper, and commits post-patch signature on next launch without false mismatch',
      () async {
        await cubit.initialize();
        await cubit.selectBytes(bytes: _samplePng(), fileName: 'logo.png');

        await cubit.applySelectedIcon();

        expect(host.flushedAndClosed, isTrue);
        expect(host.launchedPatcherCall, isNotNull);
        expect(
          host.launchedPatcherCall!['exePath'],
          r'C:\App\bokrah_retailer.exe',
        );
        expect(host.launchedPatcherCall!['appIcoPath'], r'C:\App\app_icon.ico');

        // Simulate helper succeeding and changing the .exe size.
        host.buildSignature = '1.0.3+1:1450';
        await File(p.join(tempDir.path, 'patch_status.json')).writeAsString(
          jsonEncode({'success': true, 'code': 'ok', 'message': ''}),
        );

        final relaunched = AppIconCubit(host: host);
        addTearDown(relaunched.close);
        await relaunched.initialize();

        expect(relaunched.state.hasCustomIcon, isTrue);
        expect(relaunched.state.hasPendingUpdateReapply, isFalse);
        expect(
          await File(p.join(tempDir.path, 'custom_app_icon.ico')).exists(),
          isTrue,
        );
      },
    );

    test(
      'resetToDefault preserves custom icon on failed patch and clears it on successful patch',
      () async {
        await cubit.initialize();
        await cubit.selectBytes(bytes: _samplePng(), fileName: 'logo.png');
        await cubit.applySelectedIcon();
        await File(p.join(tempDir.path, 'patch_status.json')).writeAsString(
          jsonEncode({'success': true, 'code': 'ok', 'message': ''}),
        );

        final afterApply = AppIconCubit(host: host);
        addTearDown(afterApply.close);
        await afterApply.initialize();
        expect(afterApply.state.hasCustomIcon, isTrue);

        // Reset staged, then helper fails: custom icon must remain intact.
        host.flushedAndClosed = false;
        host.launchedPatcherCall = null;
        await afterApply.resetToDefault();
        expect(host.flushedAndClosed, isTrue);
        expect(host.launchedPatcherCall, isNotNull);

        await File(p.join(tempDir.path, 'patch_status.json')).writeAsString(
          jsonEncode({
            'success': false,
            'code': 'patch_failed',
            'message': 'err',
          }),
        );
        final afterFailedReset = AppIconCubit(host: host);
        addTearDown(afterFailedReset.close);
        await afterFailedReset.initialize();
        expect(afterFailedReset.state.hasCustomIcon, isTrue);
        expect(afterFailedReset.state.errorCode, AppIconErrorCode.patchFailed);

        // Retry reset and succeed: custom icon is cleared.
        await afterFailedReset.resetToDefault();
        await File(p.join(tempDir.path, 'patch_status.json')).writeAsString(
          jsonEncode({'success': true, 'code': 'ok', 'message': ''}),
        );
        final afterOkReset = AppIconCubit(host: host);
        addTearDown(afterOkReset.close);
        await afterOkReset.initialize();
        expect(afterOkReset.state.hasCustomIcon, isFalse);
      },
    );

    test(
      'initialize surfaces helper failure from patch_status.json and clears it',
      () async {
        final statusFile = File(p.join(tempDir.path, 'patch_status.json'));
        await statusFile.writeAsString(
          jsonEncode({
            'success': false,
            'code': 'patch_failed',
            'message': 'Access denied',
          }),
        );

        await cubit.initialize();

        expect(cubit.state.errorCode, AppIconErrorCode.patchFailed);
        expect(cubit.state.errorDetails, 'Access denied');
        expect(await statusFile.exists(), isFalse);
      },
    );

    test(
      'initialize detects post-App-Update mismatch and persists dismissal for that build',
      () async {
        await cubit.initialize();
        await cubit.selectBytes(bytes: _samplePng(), fileName: 'logo.png');
        await cubit.applySelectedIcon();
        await File(p.join(tempDir.path, 'patch_status.json')).writeAsString(
          jsonEncode({'success': true, 'code': 'ok', 'message': ''}),
        );
        await cubit.initialize();

        // Simulate App Update changing the installed build signature.
        host.buildSignature = '1.0.4+2:2048';
        final nextCubit = AppIconCubit(host: host);
        addTearDown(nextCubit.close);

        await nextCubit.initialize();
        expect(nextCubit.state.hasCustomIcon, isTrue);
        expect(nextCubit.state.hasPendingUpdateReapply, isTrue);

        await nextCubit.dismissUpdateReapplyPrompt();
        expect(nextCubit.state.hasPendingUpdateReapply, isFalse);

        // Dismissed prompt stays dismissed on subsequent restart of same build.
        final restartCubit = AppIconCubit(host: host);
        addTearDown(restartCubit.close);
        await restartCubit.initialize();
        expect(restartCubit.state.hasPendingUpdateReapply, isFalse);
      },
    );
  });
}
