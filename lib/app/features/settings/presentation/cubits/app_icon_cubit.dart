import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:path/path.dart' as p;

import 'package:bokrah_retailer/app/features/settings/data/services/desktop_icon_host.dart';
import 'package:bokrah_retailer/app/features/settings/data/services/icon_image_processor.dart';
import 'package:bokrah_retailer/app/features/settings/presentation/cubits/app_icon_state.dart';

class AppIconCubit extends Cubit<AppIconState> {
  static const String customIcoFileName = 'custom_app_icon.ico';
  static const String customPreviewFileName = 'custom_app_icon_preview.png';
  static const String stagedIcoFileName = 'staged_app_icon.ico';
  static const String stagedPreviewFileName = 'staged_app_icon_preview.png';
  static const String defaultStagedIcoFileName = 'default_app_icon.ico';
  static const String metadataFileName = 'metadata.json';
  static const String statusFileName = 'patch_status.json';

  final DesktopIconHost host;
  final IconImageProcessor processor;

  AppIconCubit({
    required this.host,
    this.processor = const IconImageProcessor(),
  }) : super(AppIconState(isWindows: host.isWindows));

  Future<void> initialize() async {
    if (!host.isWindows) {
      emit(state.copyWith(isWindows: false, isLoading: false));
      return;
    }

    emit(state.copyWith(isWindows: true, isLoading: true, clearError: true));

    try {
      final supportDir = await host.getSupportDirectory();
      final statusFile = File(p.join(supportDir.path, statusFileName));
      final metadataFile = File(p.join(supportDir.path, metadataFileName));
      final customIcoFile = File(p.join(supportDir.path, customIcoFileName));
      final customPreviewFile = File(
        p.join(supportDir.path, customPreviewFileName),
      );
      final stagedIcoFile = File(p.join(supportDir.path, stagedIcoFileName));
      final stagedPreviewFile = File(
        p.join(supportDir.path, stagedPreviewFileName),
      );

      var meta = await _readMetadata(metadataFile);
      final currentSignature = await host.getCurrentBuildSignature();

      AppIconErrorCode? lastErrorCode;
      String? lastErrorDetails;
      var lastSucceeded = false;

      if (await statusFile.exists()) {
        final status = await _readStatus(statusFile);
        await _safeDelete(statusFile);

        if (status != null) {
          final ok = status['success'] == true;
          final pendingOp = meta['pendingOperation'] as String?;

          if (ok) {
            lastSucceeded = true;
            if (pendingOp == 'apply') {
              if (await stagedIcoFile.exists()) {
                await stagedIcoFile.copy(customIcoFile.path);
                await _safeDelete(stagedIcoFile);
              }
              if (await stagedPreviewFile.exists()) {
                await stagedPreviewFile.copy(customPreviewFile.path);
                await _safeDelete(stagedPreviewFile);
              }
              meta = {
                'isCustomActive': true,
                'appliedBuildSignature': currentSignature,
                'dismissedBuildSignature': null,
                'updatedAt': DateTime.now().toIso8601String(),
              };
              await _writeMetadata(metadataFile, meta);
            } else if (pendingOp == 'reset') {
              await _safeDelete(customIcoFile);
              await _safeDelete(customPreviewFile);
              meta = {
                'isCustomActive': false,
                'appliedBuildSignature': currentSignature,
                'dismissedBuildSignature': null,
                'updatedAt': DateTime.now().toIso8601String(),
              };
              await _writeMetadata(metadataFile, meta);
            }
          } else {
            lastErrorCode = AppIconErrorCode.patchFailed;
            lastErrorDetails = status['message'] as String?;
            await _safeDelete(stagedIcoFile);
            await _safeDelete(stagedPreviewFile);
            if (pendingOp != null) {
              meta = Map<String, dynamic>.from(meta)
                ..remove('pendingOperation');
              await _writeMetadata(metadataFile, meta);
            }
          }
        }
      }

      var hasCustom = false;
      Uint8List? activePreview;
      var pendingReapply = false;

      if (meta['isCustomActive'] == true && await customIcoFile.exists()) {
        hasCustom = true;
        if (await customPreviewFile.exists()) {
          activePreview = await customPreviewFile.readAsBytes();
        }
        final appliedSignature = meta['appliedBuildSignature'] as String?;
        final dismissedSignature = meta['dismissedBuildSignature'] as String?;
        if (appliedSignature != null &&
            appliedSignature.isNotEmpty &&
            appliedSignature != currentSignature &&
            dismissedSignature != currentSignature) {
          pendingReapply = true;
        }
      }

      emit(
        state.copyWith(
          isWindows: true,
          isLoading: false,
          hasCustomIcon: hasCustom,
          activeCustomPreviewBytes: activePreview,
          clearActiveCustomPreview: !hasCustom,
          hasPendingUpdateReapply: pendingReapply,
          errorCode: lastErrorCode,
          errorDetails: lastErrorDetails,
          clearError: lastErrorCode == null,
          patchSucceededOnLastLaunch: lastSucceeded,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isLoading: false,
          errorCode: AppIconErrorCode.unknown,
          errorDetails: e.toString(),
        ),
      );
    }
  }

  Future<void> selectFile(String filePath) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) {
        emit(
          state.copyWith(
            errorCode: AppIconErrorCode.invalidImageData,
            errorDetails: 'File not found.',
          ),
        );
        return;
      }
      final bytes = await file.readAsBytes();
      await selectBytes(bytes: bytes, fileName: p.basename(filePath));
    } catch (e) {
      emit(
        state.copyWith(
          errorCode: AppIconErrorCode.unknown,
          errorDetails: e.toString(),
        ),
      );
    }
  }

  Future<void> selectBytes({
    required Uint8List bytes,
    required String fileName,
  }) async {
    emit(state.copyWith(clearError: true));
    try {
      final processed = processor.processBytes(
        bytes: bytes,
        fileName: fileName,
      );
      emit(
        state.copyWith(
          selectedIcoBytes: processed.icoBytes,
          selectedPreviewBytes: processed.previewPngBytes,
          selectedFileName: fileName,
          clearError: true,
        ),
      );
    } on IconValidationException catch (e) {
      final code = switch (e.code) {
        IconValidationErrorCode.unsupportedFormat =>
          AppIconErrorCode.unsupportedFormat,
        IconValidationErrorCode.fileTooLarge => AppIconErrorCode.fileTooLarge,
        IconValidationErrorCode.invalidImageData =>
          AppIconErrorCode.invalidImageData,
      };
      emit(state.copyWith(errorCode: code, errorDetails: e.message));
    } catch (e) {
      emit(
        state.copyWith(
          errorCode: AppIconErrorCode.unknown,
          errorDetails: e.toString(),
        ),
      );
    }
  }

  void reportSelectionError(Object error) {
    emit(
      state.copyWith(
        errorCode: AppIconErrorCode.unknown,
        errorDetails: error.toString(),
      ),
    );
  }

  void clearSelection() {
    emit(state.copyWith(clearSelection: true, clearError: true));
  }

  void clearError() {
    emit(state.copyWith(clearError: true));
  }

  Future<void> dismissUpdateReapplyPrompt() async {
    emit(state.copyWith(hasPendingUpdateReapply: false));
    if (!host.isWindows) return;
    try {
      final supportDir = await host.getSupportDirectory();
      final metadataFile = File(p.join(supportDir.path, metadataFileName));
      final meta = await _readMetadata(metadataFile);
      meta['dismissedBuildSignature'] = await host.getCurrentBuildSignature();
      await _writeMetadata(metadataFile, meta);
    } catch (e) {
      debugPrint('Failed to persist icon prompt dismissal: $e');
    }
  }

  Future<bool> applySelectedIcon() async {
    final icoBytes = state.selectedIcoBytes;
    final previewBytes = state.selectedPreviewBytes;
    if (icoBytes == null || previewBytes == null) return false;

    return _stageAndLaunchPatcher(
      icoBytes: icoBytes,
      previewBytes: previewBytes,
      isCustomActive: true,
    );
  }

  Future<bool> reapplySavedIcon() async {
    if (!host.isWindows) return false;
    try {
      final supportDir = await host.getSupportDirectory();
      final customIcoFile = File(p.join(supportDir.path, customIcoFileName));
      if (!await customIcoFile.exists()) {
        emit(state.copyWith(hasPendingUpdateReapply: false));
        return false;
      }
      final icoBytes = await customIcoFile.readAsBytes();
      final previewFile = File(p.join(supportDir.path, customPreviewFileName));
      final previewBytes = await previewFile.exists()
          ? await previewFile.readAsBytes()
          : null;

      return _stageAndLaunchPatcher(
        icoBytes: icoBytes,
        previewBytes: previewBytes,
        isCustomActive: true,
      );
    } catch (e) {
      emit(
        state.copyWith(
          isApplying: false,
          errorCode: AppIconErrorCode.unknown,
          errorDetails: e.toString(),
        ),
      );
      return false;
    }
  }

  Future<bool> resetToDefault() async {
    if (!host.isWindows) return false;
    try {
      final defaultIcoBytes = await host.loadDefaultIconAsset();
      return _stageAndLaunchPatcher(
        icoBytes: defaultIcoBytes,
        previewBytes: null,
        isCustomActive: false,
      );
    } catch (e) {
      emit(
        state.copyWith(
          isApplying: false,
          errorCode: AppIconErrorCode.unknown,
          errorDetails: e.toString(),
        ),
      );
      return false;
    }
  }

  Future<bool> _stageAndLaunchPatcher({
    required Uint8List icoBytes,
    required Uint8List? previewBytes,
    required bool isCustomActive,
  }) async {
    if (!host.isWindows) return false;

    emit(state.copyWith(isApplying: true, clearError: true));

    try {
      final exePath = await host.getExecutablePath();
      final helperPath = await host.getHelperExecutablePath();
      if (exePath == null || helperPath == null) {
        emit(
          state.copyWith(
            isApplying: false,
            errorCode: AppIconErrorCode.helperMissing,
          ),
        );
        return false;
      }

      final writable = await host.canWriteInstallDirectory();
      if (!writable) {
        emit(
          state.copyWith(
            isApplying: false,
            errorCode: AppIconErrorCode.installDirNotWritable,
          ),
        );
        return false;
      }

      final supportDir = await host.getSupportDirectory();
      final targetIcoFile = File(
        p.join(
          supportDir.path,
          isCustomActive ? stagedIcoFileName : defaultStagedIcoFileName,
        ),
      );
      await targetIcoFile.writeAsBytes(icoBytes, flush: true);

      if (isCustomActive && previewBytes != null) {
        final stagedPreview = File(
          p.join(supportDir.path, stagedPreviewFileName),
        );
        await stagedPreview.writeAsBytes(previewBytes, flush: true);
      }

      // Record pending operation without mutating active custom icon before
      // the helper confirms patch success on next launch.
      final metadataFile = File(p.join(supportDir.path, metadataFileName));
      final existingMeta = await _readMetadata(metadataFile);
      existingMeta['pendingOperation'] = isCustomActive ? 'apply' : 'reset';
      await _writeMetadata(metadataFile, existingMeta);

      final appIcoPath = await host.getInstalledAppIconPath();
      final statusPath = p.join(supportDir.path, statusFileName);

      emit(
        state.copyWith(
          isApplying: false,
          hasPendingUpdateReapply: false,
          clearSelection: true,
        ),
      );

      await host.flushAndCloseLocalStorage();
      await host.launchPatcherAndExit(
        exePath: exePath,
        icoPath: targetIcoFile.path,
        appIcoPath: appIcoPath,
        statusPath: statusPath,
      );

      return true;
    } catch (e) {
      emit(
        state.copyWith(
          isApplying: false,
          errorCode: AppIconErrorCode.unknown,
          errorDetails: e.toString(),
        ),
      );
      return false;
    }
  }

  Future<Map<String, dynamic>> _readMetadata(File metadataFile) async {
    if (!await metadataFile.exists()) return <String, dynamic>{};
    try {
      final raw = await metadataFile.readAsString();
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (e) {
      debugPrint('Failed to read custom icon metadata: $e');
    }
    return <String, dynamic>{};
  }

  Future<void> _writeMetadata(
    File metadataFile,
    Map<String, dynamic> meta,
  ) async {
    await metadataFile.writeAsString(jsonEncode(meta), flush: true);
  }

  Future<Map<String, dynamic>?> _readStatus(File statusFile) async {
    try {
      final raw = await statusFile.readAsString();
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (e) {
      debugPrint('Failed to read icon patch status: $e');
    }
    return null;
  }

  Future<void> _safeDelete(File file) async {
    try {
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      debugPrint('Failed to delete temporary icon file ${file.path}: $e');
    }
  }
}
