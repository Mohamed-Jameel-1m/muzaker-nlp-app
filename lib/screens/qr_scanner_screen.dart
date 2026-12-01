// qr_scanner_screen.dart
// ماسح QR احتياطي لقراءة الروابط والنصوص وتحليلها مباشرة
// Backup QR code scanner screen

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import '../state/muzaker_controller.dart';
import '../theme/muzaker_tokens.dart';

class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({super.key});

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> {
  final MobileScannerController _scannerCtrl = MobileScannerController();
  bool _handled = false;

  @override
  void dispose() {
    _scannerCtrl.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    final code = capture.barcodes.firstOrNull?.rawValue;
    if (code == null || code.trim().isEmpty) return;

    setState(() => _handled = true);
    _showResultSheet(code.trim());
  }

  Future<void> _showResultSheet(String value) async {
    final ctrl = context.read<MuzakerController>();
    final isAr = ctrl.isArabicUi;

    await showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(MzSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isAr ? '✅ تم مسح رمز QR' : '✅ QR Code Scanned',
              style: Theme.of(ctx).textTheme.titleLarge,
            ),
            const SizedBox(height: MzSpacing.md),
            Container(
              padding: const EdgeInsets.all(MzSpacing.md),
              decoration: BoxDecoration(
                color: MzColors.bgSubtle,
                borderRadius: MzRadius.mdBr,
              ),
              child: SelectableText(
                value,
                style: const TextStyle(fontSize: 14, color: MzColors.textPrimary),
              ),
            ),
            const SizedBox(height: MzSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: value));
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(isAr ? 'تم النسخ 📋' : 'Copied 📋'),
                        ),
                      );
                    },
                    icon: const Icon(Icons.copy_rounded),
                    label: Text(isAr ? 'نسخ' : 'Copy'),
                  ),
                ),
                const SizedBox(width: MzSpacing.md),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      ctrl.setInputText(value);
                      Navigator.pop(ctx);
                      Navigator.pushReplacementNamed(context, '/analyzer');
                    },
                    icon: const Icon(Icons.auto_awesome_rounded),
                    label: Text(isAr ? 'تحليل النص' : 'Analyze'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    if (mounted) {
      setState(() => _handled = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = context.watch<MuzakerController>().isArabicUi;
    return Scaffold(
      appBar: AppBar(
        title: Text(isAr ? 'ماسح QR الاحتياطي' : 'QR Scanner'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.flash_on_rounded),
            onPressed: () => _scannerCtrl.toggleTorch(),
          ),
          IconButton(
            icon: const Icon(Icons.cameraswitch_rounded),
            onPressed: () => _scannerCtrl.switchCamera(),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _scannerCtrl,
            onDetect: _onDetect,
          ),
          Center(
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                border: Border.all(color: MzColors.brandPrimary, width: 3),
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
          Positioned(
            bottom: 32,
            left: 24,
            right: 24,
            child: Container(
              padding: const EdgeInsets.all(MzSpacing.md),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.65),
                borderRadius: MzRadius.mdBr,
              ),
              child: Text(
                isAr
                    ? 'وجّه الكاميرا نحو أي رمز QR لقراءته فوراً'
                    : 'Point camera at any QR code to scan',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
