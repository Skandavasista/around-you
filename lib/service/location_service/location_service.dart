import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

class LocationService {
  static Position? _currentPosition;

  static Placemark? _placemark;

  static Position? get currentPosition => _currentPosition;
  static Placemark? get address => _placemark;

  static final LocationService _instanse = LocationService._();

  /// Determine the current position of the device.
  ///
  /// When the location services are not enabled or permissions
  /// are denied the `Future` will return an error.
  static Future<Position?> getPosition() async {
    bool serviceEnabled;
    LocationPermission permission;

    // Test if location services are enabled.
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      // Location services are not enabled don't continue
      // accessing the position and request users of the
      // App to enable the location services.
      return Future.error('Location services are disabled.');
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        // Permissions are denied, next time you could try
        // requesting permissions again (this is also where
        // Android's shouldShowRequestPermissionRationale
        // returned true. According to Android guidelines
        // your App should show an explanatory UI now.
        return Future.error("Location permissions are denied");
      }
    }

    if (permission == LocationPermission.deniedForever) {
      // Permissions are denied forever, handle appropriately.

      return Future.error(
          'Location permissions are permanently denied, we cannot request permissions.');
    }

    // When we reach here, permissions are granted and we can
    // continue accessing the position of the device.
    _currentPosition = await Geolocator.getCurrentPosition();
    await getAddress();

    return _currentPosition;
  }

  static Future<Placemark?> getAddress({
    double? latitude,
    double? longitude,
  }) async {
    await placemarkFromCoordinates(
      latitude ?? _currentPosition?.latitude ?? 0,
      longitude ?? _currentPosition?.longitude ?? 0,
    ).then((List<Placemark> placemarks) {
      _placemark = placemarks.first;
    });

    return _placemark;
  }

  static Future<bool> checkLocationAccess() async {
    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      return false;
    }

    // If permission is granted, return true
    return true;
  }

  factory LocationService() {
    return _instanse;
  }

  LocationService._();
}
