import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart' as ph;

import '../domain/camera_permission_client.dart';

class PermissionHandlerCameraClient implements CameraPermissionClient {
  @override
  Future<CameraPermissionStatus> request() async {
    try {
      // Use the result of request() directly so permanent denial is detected
      // accurately on Android 11+ after the system dialog is dismissed twice.
      final status = await ph.Permission.camera.request();
      if (status.isGranted || status.isLimited || status.isProvisional) {
        return CameraPermissionStatus.granted;
      }
      if (status.isPermanentlyDenied || status.isRestricted) {
        return CameraPermissionStatus.permanentlyDenied;
      }
      return CameraPermissionStatus.denied;
    } on MissingPluginException {
      return CameraPermissionStatus.unavailable;
    } on PlatformException {
      return CameraPermissionStatus.unavailable;
    }
  }

  @override
  Future<bool> openSettings() async {
    try {
      return await ph.openAppSettings();
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}

