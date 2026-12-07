import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:pharmex/core/l10n/l10n_extensions.dart';
import 'package:pharmex/core/widgets/app_button.dart';
import 'package:pharmex/core/widgets/app_card.dart';
import 'package:pharmex/core/widgets/app_text_field.dart';

class BarcodeScannerPage extends StatefulWidget {
  const BarcodeScannerPage({super.key});

  @override
  State<BarcodeScannerPage> createState() => _BarcodeScannerPageState();
}

class _BarcodeScannerPageState extends State<BarcodeScannerPage> {
  final MobileScannerController _scannerController = MobileScannerController();
  final TextEditingController _manualController = TextEditingController();
  bool _returned = false;

  bool get _supportsLiveCamera =>
      kIsWeb ||
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  @override
  void dispose() {
    _scannerController.dispose();
    _manualController.dispose();
    super.dispose();
  }

  void _completeWithCode(String code) {
    final trimmed = code.trim();
    if (trimmed.isEmpty || _returned) return;
    _returned = true;
    context.pop(trimmed);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.scannerTitle),
        actions: _supportsLiveCamera
            ? [
                IconButton(
                  tooltip: l10n.scannerTorchToggle,
                  icon: const Icon(Icons.flash_on_rounded),
                  onPressed: () => _scannerController.toggleTorch(),
                ),
                IconButton(
                  tooltip: l10n.scannerSwitchCamera,
                  icon: const Icon(Icons.cameraswitch_outlined),
                  onPressed: () => _scannerController.switchCamera(),
                ),
              ]
            : null,
      ),
      body: Column(
        children: [
          if (_supportsLiveCamera)
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  MobileScanner(
                    controller: _scannerController,
                    onDetect: (capture) {
                      for (final barcode in capture.barcodes) {
                        final val = barcode.rawValue;
                        if (val != null && val.trim().isNotEmpty) {
                          _completeWithCode(val);
                          break;
                        }
                      }
                    },
                  ),
                  Align(
                    alignment: Alignment.topCenter,
                    child: Container(
                      margin: const EdgeInsets.all(16),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        l10n.scannerInstruction,
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    l10n.scannerInstruction,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: AppCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: AppTextField(
                      label: l10n.scannerManualHint,
                      controller: _manualController,
                      prefixIcon: Icons.qr_code_2_rounded,
                      onFieldSubmitted: _completeWithCode,
                    ),
                  ),
                  const SizedBox(width: 10),
                  AppButton(
                    label: l10n.scannerManualSubmit,
                    onPressed: () => _completeWithCode(_manualController.text),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
