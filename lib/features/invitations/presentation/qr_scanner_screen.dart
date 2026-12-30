import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/routing/app_router.dart';
import '../data/camera_qr_scanner_service.dart';
import '../domain/qr_scanner_service.dart';

final qrScannerPresenterProvider = Provider<QrScannerPresenter>((ref) {
  return () async {
    final context = rootNavigatorKey.currentContext;
    if (context == null || !context.mounted) {
      return const QrScanResult.unavailable();
    }
    return presentQrScanner(context);
  };
});

Future<QrScanResult> presentQrScanner(BuildContext context) async {
  final result = await Navigator.of(context, rootNavigator: true)
      .push<QrScanResult>(
        MaterialPageRoute<QrScanResult>(
          fullscreenDialog: true,
          builder: (_) => const QrScannerScreen(),
        ),
      );
  return result ?? const QrScanResult.cancelled();
}

class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({super.key});

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen>
    with WidgetsBindingObserver {
  final MobileScannerController _controller = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
  );
  bool _hasCompleted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_hasCompleted) {
      return;
    }
    switch (state) {
      case AppLifecycleState.resumed:
        _controller.start();
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        _controller.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  void _complete(QrScanResult result) {
    if (_hasCompleted || !mounted) {
      return;
    }
    _hasCompleted = true;
    _controller.stop();
    Navigator.of(context).pop(result);
  }

  void _onDetect(BarcodeCapture capture) {
    if (_hasCompleted) {
      return;
    }
    for (final barcode in capture.barcodes) {
      final rawValue = barcode.rawValue;
      if (rawValue != null && rawValue.isNotEmpty) {
        _complete(QrScanResult.scanned(rawValue));
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan Equb QR'),
        leading: IconButton(
          key: const Key('scanner-close-button'),
          tooltip: 'Close scanner',
          icon: const Icon(Icons.close),
          onPressed: () => _complete(const QrScanResult.cancelled()),
        ),
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
            errorBuilder: (context, error) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.videocam_off_outlined,
                        size: 48,
                        semanticLabel: 'Camera unavailable',
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Camera unavailable on this device.',
                        style: Theme.of(context).textTheme.titleMedium,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: () =>
                            _complete(const QrScanResult.unavailable()),
                        child: const Text('Enter code manually'),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton.tonal(
                  key: const Key('scanner-manual-button'),
                  onPressed: () => _complete(const QrScanResult.cancelled()),
                  child: const Text('Enter code manually'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

