import 'package:around_you/pages/google_maps/screen/custom_maps.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

/// Wrapper used on Create Post. Other features use their own `GoogleMap` widgets.
class GoogleMapsScreen extends StatelessWidget {
  final LatLng initialPosition;

  /// Forwarded to [CustomMaps.openSearchDialogOnTap]. Default keeps Create Post behavior.
  final bool openSearchDialogOnTap;

  const GoogleMapsScreen({
    super.key,
    required this.initialPosition,
    this.openSearchDialogOnTap = true,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12.widthMultiplier),
      child: CustomMaps(
        initialPosition: initialPosition,
        openSearchDialogOnTap: openSearchDialogOnTap,
      ),
    );
  }
}
