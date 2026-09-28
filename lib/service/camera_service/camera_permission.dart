import 'dart:developer';

import 'package:permission_handler/permission_handler.dart';

/// Asks the OS for permission to use the camera.
///
/// Called from the permission disclosure shown after login, alongside
/// notifications and location, so all three are explained before any of them
/// is requested.
///
/// Returns the resulting status. Never throws, and never sends the user to
/// system settings — CameraUtil calls `openAppSettings()` when the camera is
/// actually opened without permission, which is the right moment for it. Doing
/// that here would throw the user out of the app during sign-in.
Future<PermissionStatus> requestCameraPermission() async {
  try {
    final existing = await Permission.camera.status;

    // Already answered, or unavailable on this device: requesting again shows
    // nothing, so don't pretend otherwise.
    if (existing.isGranted ||
        existing.isPermanentlyDenied ||
        existing.isRestricted) {
      return existing;
    }

    final result = await Permission.camera.request();
    log('Camera: permission $result');
    return result;
  } catch (e) {
    // A device with no camera, or a decline, must never break the sign-in flow.
    log('Camera: permission request failed: $e');
    return PermissionStatus.denied;
  }
}
