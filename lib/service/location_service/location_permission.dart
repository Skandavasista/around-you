import 'dart:developer';

import 'package:geolocator/geolocator.dart';

/// Asks the OS for permission to use location while the app is in use.
///
/// Deliberately NOT called during app start-up or from any screen's
/// `initState`. It used to fire from the sign-up screen and from the onboarding
/// location screen the moment they opened, so the system dialog appeared before
/// sign-in with no explanation. Google Play requires the in-app disclosure to
/// come first and the request to follow an affirmative action, so this is now
/// invoked from the permission disclosure shown after login.
///
/// Returns the resulting permission. Never throws, and never sends the user to
/// system settings — being thrown out of the app to a settings screen is what
/// the old sign-up code did, and it is not an acceptable response to a decline.
Future<LocationPermission> requestLocationPermission() async {
  try {
    final existing = await Geolocator.checkPermission();

    // Already answered: asking again shows nothing, and on a permanent denial
    // the OS will not prompt at all, so don't pretend otherwise.
    if (existing == LocationPermission.whileInUse ||
        existing == LocationPermission.always ||
        existing == LocationPermission.deniedForever) {
      return existing;
    }

    final result = await Geolocator.requestPermission();
    log('Location: permission ${result.name}');
    return result;
  } catch (e) {
    // Declining, or a device with location services off, must never break the
    // sign-in flow.
    log('Location: permission request failed: $e');
    return LocationPermission.denied;
  }
}
