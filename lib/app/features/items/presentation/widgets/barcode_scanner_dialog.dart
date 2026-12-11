import 'package:bokrah_design_system/bokrah_design_system.dart';
import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:bokrah_retailer/app/config/theme.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class BarcodeScannerDialog extends StatefulWidget {
  const BarcodeScannerDialog({super.key});

  /// `mobile_scanner` only provides native implementations on Android, iOS,
  /// macOS, and Web. Windows and Linux fall back to USB/keyboard barcode entry.
  static bool get isCameraScannerSupported {
    if (kIsWeb) return true;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;
  }

  @override
  State<BarcodeScannerDialog> createState() => _BarcodeScannerDialogState();
}

class _BarcodeScannerDialogState extends State<BarcodeScannerDialog> {
  MobileScannerController? _controller;
  final TextEditingController _manualController = TextEditingController();
  bool _isDisposed = false;

  @override
  void initState() {
    super.initState();
    if (BarcodeScannerDialog.isCameraScannerSupported) {
      _controller = MobileScannerController();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _controller?.dispose();
    _manualController.dispose();
    super.dispose();
  }

  void _submitManualCode() {
    final code = _manualController.text.trim();
    if (code.isNotEmpty) {
      Navigator.pop(context, code);
    }
  }

  Widget _buildDesktopFallback(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final title = l10n?.scanBarcodeTitle ?? 'Scan Barcode';
    final hint =
        l10n?.scanBarcodeDesktopHint ??
        'Scan with a USB barcode scanner or type the code and press Enter';
    final cancelLabel = l10n?.cancel ?? 'Cancel';
    final confirmLabel = l10n?.scanBarcodeConfirm ?? 'Apply';

    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BkRadius.lg),
      ),
      title: Row(
        children: [
          Icon(Icons.qr_code_scanner_rounded, color: theme.colorScheme.primary),
          const SizedBox(width: BkSpace.sm),
          Expanded(child: Text(title)),
        ],
      ),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              hint,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: BkSpace.md),
            TextField(
              controller: _manualController,
              autofocus: true,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.barcode_reader),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(BkRadius.sm),
                ),
              ),
              onSubmitted: (_) => _submitManualCode(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(cancelLabel),
        ),
        FilledButton(onPressed: _submitManualCode, child: Text(confirmLabel)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller == null) {
      return _buildDesktopFallback(context);
    }

    final l10n = AppLocalizations.of(context);
    final title = l10n?.scanBarcodeTitle ?? 'مسح الرمز';

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          children: [
            MobileScanner(
              controller: controller,
              onDetect: (capture) {
                if (_isDisposed) return;
                final List<Barcode> barcodes = capture.barcodes;
                if (barcodes.isNotEmpty) {
                  final String? code = barcodes.first.displayValue;
                  if (code != null) {
                    Navigator.pop(context, code);
                  }
                }
              },
            ),
            // Overlay for better UX
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white, width: 2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Center(
                  child: Container(
                    width: 200,
                    height: 200,
                    decoration: BoxDecoration(
                      border: Border.all(color: AppTheme.warmOrange, width: 4),
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ),
            // Header
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                color: Colors.black54,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
            ),
            // Flash toggle
            Positioned(
              bottom: 20,
              left: 0,
              right: 0,
              child: Center(
                child: CircleAvatar(
                  backgroundColor: Colors.black54,
                  child: ValueListenableBuilder(
                    valueListenable: controller,
                    builder: (context, state, child) {
                      switch (state.torchState) {
                        case TorchState.off:
                          return IconButton(
                            color: Colors.white,
                            icon: const Icon(Icons.flash_off),
                            onPressed: () => controller.toggleTorch(),
                          );
                        case TorchState.on:
                          return IconButton(
                            color: Colors.yellow,
                            icon: const Icon(Icons.flash_on),
                            onPressed: () => controller.toggleTorch(),
                          );
                        default:
                          return const Icon(
                            Icons.flash_off,
                            color: Colors.grey,
                          );
                      }
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
