import 'package:flutter/services.dart';

import '../domain/camera_permission_client.dart';
import '../domain/qr_scanner_service.dart';

typedef QrScannerPresenter = Future<QrScanResult> Function();

class CameraQrScannerService implements QrScannerService {
  CameraQrScannerService({
    required this.permissionClient,
    required this.presentScanner,
  });

  final CameraPermissionClient permissionClient;
  final QrScannerPresenter presentScanner;

  @override
  Future<QrScanResult> scanInvitePayload() async {
    final permissionStatus = await permissionClient.request();
    switch (permissionStatus) {
      case CameraPermissionStatus.granted:
        try {
          return await presentScanner();
        } on MissingPluginException {
          return const QrScanResult.unavailable();
        } on PlatformException {
          return const QrScanResult.unavailable();
        }
      case CameraPermissionStatus.denied:
        return const QrScanResult.permissionDenied();
      case CameraPermissionStatus.permanentlyDenied:
        return const QrScanResult.permissionPermanentlyDenied();
      case CameraPermissionStatus.unavailable:
        return const QrScanResult.unavailable();
    }
  }
}
