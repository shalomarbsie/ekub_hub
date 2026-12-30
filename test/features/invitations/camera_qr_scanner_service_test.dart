import 'package:ekub_hub/features/invitations/data/camera_qr_scanner_service.dart';
import 'package:ekub_hub/features/invitations/domain/camera_permission_client.dart';
import 'package:ekub_hub/features/invitations/domain/qr_scanner_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeCameraPermissionClient implements CameraPermissionClient {
  _FakeCameraPermissionClient(this._status);

  final CameraPermissionStatus _status;
  bool openSettingsCalled = false;

  @override
  Future<CameraPermissionStatus> request() async => _status;

  @override
  Future<bool> openSettings() async {
    openSettingsCalled = true;
    return true;
  }
}

void main() {
  test('returns scanned payload when permission is granted', () async {
    final permissionClient = _FakeCameraPermissionClient(
      CameraPermissionStatus.granted,
    );
    var presenterCalls = 0;
    final service = CameraQrScannerService(
      permissionClient: permissionClient,
      presentScanner: () async {
        presenterCalls++;
        return const QrScanResult.scanned('ekubhub://join?code=EKUB01');
      },
    );

    final result = await service.scanInvitePayload();

    expect(presenterCalls, 1);
    expect(result.status, QrScanStatus.scanned);
    expect(result.payload, 'ekubhub://join?code=EKUB01');
  });

  test('returns cancelled when user backs out or enters manually', () async {
    final service = CameraQrScannerService(
      permissionClient: _FakeCameraPermissionClient(
        CameraPermissionStatus.granted,
      ),
      presentScanner: () async => const QrScanResult.cancelled(),
    );

    final result = await service.scanInvitePayload();

    expect(result.status, QrScanStatus.cancelled);
    expect(result.payload, isNull);
  });

  test('returns permissionDenied and skips presenter when denied', () async {
    var presenterCalls = 0;
    final service = CameraQrScannerService(
      permissionClient: _FakeCameraPermissionClient(
        CameraPermissionStatus.denied,
      ),
      presentScanner: () async {
        presenterCalls++;
        return const QrScanResult.cancelled();
      },
    );

    final result = await service.scanInvitePayload();

    expect(presenterCalls, 0);
    expect(result.status, QrScanStatus.permissionDenied);
  });

  test(
    'returns permissionPermanentlyDenied and skips presenter when blocked',
    () async {
      var presenterCalls = 0;
      final service = CameraQrScannerService(
        permissionClient: _FakeCameraPermissionClient(
          CameraPermissionStatus.permanentlyDenied,
        ),
        presentScanner: () async {
          presenterCalls++;
          return const QrScanResult.cancelled();
        },
      );

      final result = await service.scanInvitePayload();

      expect(presenterCalls, 0);
      expect(result.status, QrScanStatus.permissionPermanentlyDenied);
    },
  );

  test('returns unavailable when permission client reports unavailable', () async {
    var presenterCalls = 0;
    final service = CameraQrScannerService(
      permissionClient: _FakeCameraPermissionClient(
        CameraPermissionStatus.unavailable,
      ),
      presentScanner: () async {
        presenterCalls++;
        return const QrScanResult.cancelled();
      },
    );

    final result = await service.scanInvitePayload();

    expect(presenterCalls, 0);
    expect(result.status, QrScanStatus.unavailable);
  });

  test('returns unavailable when presenter throws MissingPluginException', () async {
    final service = CameraQrScannerService(
      permissionClient: _FakeCameraPermissionClient(
        CameraPermissionStatus.granted,
      ),
      presentScanner: () async => throw MissingPluginException('no camera'),
    );

    final result = await service.scanInvitePayload();

    expect(result.status, QrScanStatus.unavailable);
  });
}

