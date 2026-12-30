enum CameraPermissionStatus {
  granted,
  denied,
  permanentlyDenied,
  unavailable,
}

abstract interface class CameraPermissionClient {
  Future<CameraPermissionStatus> request();

  Future<bool> openSettings();
}

