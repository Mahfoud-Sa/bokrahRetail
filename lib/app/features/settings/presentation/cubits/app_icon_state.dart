import 'dart:typed_data';

import 'package:equatable/equatable.dart';

enum AppIconErrorCode {
  unsupportedFormat,
  fileTooLarge,
  invalidImageData,
  installDirNotWritable,
  helperMissing,
  patchFailed,
  unknown,
}

class AppIconState extends Equatable {
  final bool isWindows;
  final bool isLoading;
  final bool isApplying;
  final bool hasCustomIcon;
  final Uint8List? activeCustomPreviewBytes;
  final Uint8List? selectedPreviewBytes;
  final Uint8List? selectedIcoBytes;
  final String? selectedFileName;
  final bool hasPendingUpdateReapply;
  final AppIconErrorCode? errorCode;
  final String? errorDetails;
  final bool patchSucceededOnLastLaunch;

  const AppIconState({
    this.isWindows = false,
    this.isLoading = false,
    this.isApplying = false,
    this.hasCustomIcon = false,
    this.activeCustomPreviewBytes,
    this.selectedPreviewBytes,
    this.selectedIcoBytes,
    this.selectedFileName,
    this.hasPendingUpdateReapply = false,
    this.errorCode,
    this.errorDetails,
    this.patchSucceededOnLastLaunch = false,
  });

  bool get hasSelection =>
      selectedIcoBytes != null && selectedPreviewBytes != null;

  AppIconState copyWith({
    bool? isWindows,
    bool? isLoading,
    bool? isApplying,
    bool? hasCustomIcon,
    Uint8List? activeCustomPreviewBytes,
    Uint8List? selectedPreviewBytes,
    Uint8List? selectedIcoBytes,
    String? selectedFileName,
    bool? hasPendingUpdateReapply,
    AppIconErrorCode? errorCode,
    String? errorDetails,
    bool? patchSucceededOnLastLaunch,
    bool clearActiveCustomPreview = false,
    bool clearSelection = false,
    bool clearError = false,
  }) {
    return AppIconState(
      isWindows: isWindows ?? this.isWindows,
      isLoading: isLoading ?? this.isLoading,
      isApplying: isApplying ?? this.isApplying,
      hasCustomIcon: hasCustomIcon ?? this.hasCustomIcon,
      activeCustomPreviewBytes: clearActiveCustomPreview
          ? null
          : (activeCustomPreviewBytes ?? this.activeCustomPreviewBytes),
      selectedPreviewBytes: clearSelection
          ? null
          : (selectedPreviewBytes ?? this.selectedPreviewBytes),
      selectedIcoBytes: clearSelection
          ? null
          : (selectedIcoBytes ?? this.selectedIcoBytes),
      selectedFileName: clearSelection
          ? null
          : (selectedFileName ?? this.selectedFileName),
      hasPendingUpdateReapply:
          hasPendingUpdateReapply ?? this.hasPendingUpdateReapply,
      errorCode: clearError ? null : (errorCode ?? this.errorCode),
      errorDetails: clearError ? null : (errorDetails ?? this.errorDetails),
      patchSucceededOnLastLaunch:
          patchSucceededOnLastLaunch ?? this.patchSucceededOnLastLaunch,
    );
  }

  @override
  List<Object?> get props => [
    isWindows,
    isLoading,
    isApplying,
    hasCustomIcon,
    activeCustomPreviewBytes,
    selectedPreviewBytes,
    selectedIcoBytes,
    selectedFileName,
    hasPendingUpdateReapply,
    errorCode,
    errorDetails,
    patchSucceededOnLastLaunch,
  ];
}
