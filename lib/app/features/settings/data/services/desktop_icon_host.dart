import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'package:bokrah_retailer/app/core/database/app_database.dart';
import 'package:bokrah_retailer/app/initialzation_dependencies.dart';

/// OS-boundary seam isolating Windows process, filesystem, and lifecycle
/// operations from the Custom App Icon domain and presentation layers.
abstract class DesktopIconHost {
  bool get isWindows;

  Future<Directory> getSupportDirectory();

  Future<String?> getExecutablePath();

  Future<String?> getHelperExecutablePath();

  Future<String?> getInstalledAppIconPath();

  Future<String> getCurrentBuildSignature();

  Future<bool> canWriteInstallDirectory();

  Future<Uint8List> loadDefaultIconAsset();

  Future<void> flushAndCloseLocalStorage();

  Future<void> launchPatcherAndExit({
    required String exePath,
    required String icoPath,
    String? appIcoPath,
    required String statusPath,
  });
}

class WindowsDesktopIconHost implements DesktopIconHost {
  static const String helperFileName = 'bokrah_icon_patcher.exe';
  static const String defaultIconAssetPath = 'assets/icon/app_icon.ico';

  const WindowsDesktopIconHost();

  @override
  bool get isWindows => Platform.isWindows;

  @override
  Future<Directory> getSupportDirectory() async {
    final base = await getApplicationSupportDirectory();
    final dir = Directory(p.join(base.path, 'custom_app_icon'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  @override
  Future<String?> getExecutablePath() async {
    if (!isWindows) return null;
    final exe = Platform.resolvedExecutable;
    if (exe.isEmpty || !await File(exe).exists()) return null;
    return exe;
  }

  @override
  Future<String?> getHelperExecutablePath() async {
    final exe = await getExecutablePath();
    if (exe == null) return null;
    final helperPath = p.join(p.dirname(exe), helperFileName);
    if (!await File(helperPath).exists()) return null;
    return helperPath;
  }

  @override
  Future<String?> getInstalledAppIconPath() async {
    final exe = await getExecutablePath();
    if (exe == null) return null;
    final candidate = p.join(p.dirname(exe), 'app_icon.ico');
    if (await File(candidate).exists()) {
      return candidate;
    }
    return null;
  }

  @override
  Future<String> getCurrentBuildSignature() async {
    final info = await PackageInfo.fromPlatform();
    final exe = await getExecutablePath();
    var exeStamp = 'no-exe';
    if (exe != null) {
      final stat = await File(exe).stat();
      exeStamp = '${stat.size}';
    }
    return '${info.version}+${info.buildNumber}:$exeStamp';
  }

  @override
  Future<bool> canWriteInstallDirectory() async {
    final exe = await getExecutablePath();
    if (exe == null) return false;
    final dir = p.dirname(exe);
    final probe = File(
      p.join(
        dir,
        '.bokrah_write_probe_${DateTime.now().microsecondsSinceEpoch}',
      ),
    );
    try {
      await probe.writeAsString('ok', flush: true);
      if (await probe.exists()) {
        await probe.delete();
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<Uint8List> loadDefaultIconAsset() async {
    final byteData = await rootBundle.load(defaultIconAssetPath);
    return byteData.buffer.asUint8List(
      byteData.offsetInBytes,
      byteData.lengthInBytes,
    );
  }

  @override
  Future<void> flushAndCloseLocalStorage() async {
    // SharedPreferences commits each write asynchronously upon set*; closing
    // the local Drift database guarantees all pending SQLite transactions flush.
    try {
      if (singelton.isRegistered<AppDatabase>()) {
        await singelton<AppDatabase>().close();
      }
    } catch (e) {
      debugPrint('Failed to close AppDatabase before icon patch exit: $e');
    }
  }

  @override
  Future<void> launchPatcherAndExit({
    required String exePath,
    required String icoPath,
    String? appIcoPath,
    required String statusPath,
  }) async {
    final helperPath = await getHelperExecutablePath();
    if (helperPath == null) {
      throw StateError('Icon patcher helper not found next to executable.');
    }

    final args = <String>[
      '--pid',
      '$pid',
      '--exe',
      exePath,
      '--ico',
      icoPath,
      '--status',
      statusPath,
      if (appIcoPath != null) ...['--app-ico', appIcoPath],
    ];

    await Process.start(helperPath, args, mode: ProcessStartMode.detached);

    exit(0);
  }
}
