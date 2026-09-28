import 'package:flutter/material.dart';

const List<Locale> supportedLocales = [
  Locale('en', 'US'),
  Locale('hi', 'IN'),
  Locale('kn', 'IN'),
];
const maxFileSize = 2000000;
const countryCode = '91';

/// Organization company-type label: onboarding hides map/location and omits lat/lng for this type.
const String kOrganizationTypeRealEstateAndPg = 'Real Estate and PG';

abstract class AppGradients {
  static final blueGradient = LinearGradient(
    colors: [Color(0XFF0C6A5C), Color(0XFF000000)],
    stops: [0, 1],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}

abstract class AppStrings {
  static const accessToken = "access-token";
  static const userType = 'user-type';
  static const currentUserState = 'current-user-state';
  static const travelMode = 'travel-mode';
  static const lat = 'lat';
  static const long = 'long';

  /// Set once the prominent permission disclosure has been shown and answered.
  /// Google Play requires the disclosure before any runtime permission request,
  /// including for users upgrading from a build that never showed one.
  static const permissionDisclosureShown = 'permission-disclosure-shown';
}
