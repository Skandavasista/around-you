import 'dart:async';

import 'package:around_you/constants/image_path.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class CustomMapView extends StatefulWidget {
  final LatLng initialPosition;

  final double? height;
  final double? width;
  final bool? enableZoomController;

  const CustomMapView({
    super.key,
    required this.initialPosition,
    this.height,
    this.width,
    this.enableZoomController,
  });

  @override
  State<CustomMapView> createState() => CustomMapViewState();
}

class CustomMapViewState extends State<CustomMapView> {
  final Completer<GoogleMapController> _controller =
      Completer<GoogleMapController>();
  final Set<Marker> markers = {};
  BitmapDescriptor? openMarkerIcon;

  BitmapDescriptor? currentLocationIcon;
  int length = 0;

  @override
  void initState() {
    super.initState();
    _initializeMarkers();
  }

  @override
  void didUpdateWidget(CustomMapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    // if (oldWidget.gymLocations != widget.gymLocations) {
    //   _generateMarkers(updatedGymLocation: widget.gymLocations);
    // }
  }

  Future<void> _initializeMarkers() async {
    await _loadCustomMarkers();
    // _generateMarkers();
    _fetchCurrentLocation();
  }

  Future<void> _loadCustomMarkers() async {
    try {
      currentLocationIcon = await BitmapDescriptor.fromAssetImage(
        const ImageConfiguration(size: Size(500, 500)),
        ImagePath.mapLocation,
      );
      setState(() {});
    } catch (e) {
      debugPrint("Error loading marker icons: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: GoogleMap(
        myLocationEnabled: false,
        myLocationButtonEnabled: false,
        zoomControlsEnabled: widget.enableZoomController ?? false,
        mapType: MapType.normal,
        initialCameraPosition: CameraPosition(
          target: widget.initialPosition,
          zoom: 50,
        ),
        onMapCreated: (GoogleMapController controller) {
          _controller.complete(controller);
          // _setMapStyle(controller); // Apply custom map style
          _adjustCameraView(); // Adjust camera to fit all markers
        },
        markers: markers,
      ),
    );
  }

  /// Apply custom map style
  // void _setMapStyle(GoogleMapController controller) async {
  //   String style = await DefaultAssetBundle.of(context)
  //       .loadString('assets/map/map_style.json');
  //   controller.setMapStyle(style);
  // }

  /// Fetch and move camera to the current location
  Future<void> _fetchCurrentLocation() async {
    bool isPermissionGranted = await _checkLocationPermission();
    if (!isPermissionGranted) return;
    Position position = await Geolocator.getCurrentPosition();
    LatLng currentLatLng = LatLng(position.latitude, position.longitude);

    setState(() {});
    markers.add(
      Marker(
        markerId: const MarkerId("current_location"),
        position: currentLatLng,
        infoWindow: const InfoWindow(title: "Your Location"),
        icon:
            currentLocationIcon ??
            BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
        zIndex: 500,
      ),
    );
    setState(() {}); // Refresh UI
    final GoogleMapController controller = await _controller.future;
    controller.animateCamera(CameraUpdate.newLatLngZoom(currentLatLng, 14));
  }

  /// Check and request location permissions
  Future<bool> _checkLocationPermission() async {
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return false;
    }
    return permission != LocationPermission.deniedForever;
  }

  /// Generate markers for gym locations
  // void _generateMarkers(
  //     {List<Map<String, dynamic>>? updatedGymLocation}) async {
  //   markers.clear();

  //   for (var gymLocation in updatedGymLocation ?? widget.gymLocations) {
  //     log(gymLocation['gymId']);
  //     markers.add(
  //       Marker(
  //         onTap: () {
  //           AppBottomSheet.show(
  //             constraints: const BoxConstraints(
  //               maxWidth: double.infinity,
  //             ),
  //             backgroundColor: AppColors.background,
  //             child: MapBottomSheet(
  //               gymId: gymLocation['gymId'],
  //             ),
  //           );
  //         },
  //         markerId: MarkerId(
  //           gymLocation.toString(),
  //         ),
  //         position: gymLocation['location'],
  //         zIndex: 1000.widthMultiplier,
  //         icon: openMarkerIcon ??
  //             BitmapDescriptor.defaultMarkerWithHue(
  //               BitmapDescriptor.hueGreen,
  //             ),
  //       ),
  //     );
  //   }
  //   if (mounted) setState(() {});
  // }

  /// Adjust camera to fit all gym locations
  void _adjustCameraView() async {
    if (markers.isEmpty) return;

    LatLngBounds bounds = _getBounds(markers.map((e) => e.position).toList());

    final GoogleMapController controller = await _controller.future;
    controller.animateCamera(CameraUpdate.newLatLngBounds(bounds, 100));
  }

  /// Calculate bounds for all markers
  LatLngBounds _getBounds(List<LatLng> locations) {
    double southWestLat = locations
        .map((e) => e.latitude)
        .reduce((a, b) => a < b ? a : b);
    double southWestLng = locations
        .map((e) => e.longitude)
        .reduce((a, b) => a < b ? a : b);
    double northEastLat = locations
        .map((e) => e.latitude)
        .reduce((a, b) => a > b ? a : b);
    double northEastLng = locations
        .map((e) => e.longitude)
        .reduce((a, b) => a > b ? a : b);

    return LatLngBounds(
      southwest: LatLng(southWestLat, southWestLng),
      northeast: LatLng(northEastLat, northEastLng),
    );
  }
}
