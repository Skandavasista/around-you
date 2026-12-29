import 'package:around_you/shared/widgets/common_post_widget.dart';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geocoding/geocoding.dart';
import 'package:google_places_flutter/google_places_flutter.dart';
import 'package:google_places_flutter/model/prediction.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class TravelMapPopUp extends StatefulWidget {
  final LatLng initialLatLng;
  final String searchMessage;
  const TravelMapPopUp({
    super.key,
    required this.initialLatLng,
    required this.searchMessage,
  });
  static Future<LatLng?> show({
    required BuildContext context,
    required LatLng latlang,
    required String searchMessage,
  }) async {
    return showDialog<LatLng>(
      context: context,
      barrierDismissible: false,
      builder:
          (context) => TravelMapPopUp(
            initialLatLng: latlang,
            searchMessage: searchMessage,
          ),
    );
  }

  @override
  State<TravelMapPopUp> createState() => _TravelMapPopUpState();
}

class _TravelMapPopUpState extends State<TravelMapPopUp> {
  // In-memory only: resets on a fresh app launch, not on reopening the map.
  static bool _locationGuideShownThisSession = false;
  bool _showLocationGuide = false;
  GoogleMapController? _mapController;

  void _dismissLocationGuide() {
    if (mounted && _showLocationGuide) {
      setState(() => _showLocationGuide = false);
    }
  }

  void _onMapReady() {
    if (!mounted) return;
    setState(() {
      _mapReady = true;
      if (!_locationGuideShownThisSession && !_locating && _selectedLatLng == null) {
        _locationGuideShownThisSession = true;
        _showLocationGuide = true;
      }
    });
  }

  bool _mapReady = false;
  bool _locating = false;
  LatLng? _selectedLatLng;
  String? _selectedAddress;
  late final String apiKey;

  final TextEditingController _searchController = TextEditingController();

  late LatLng _defaultLatLng;
  @override
  void initState() {
    super.initState();
    apiKey = dotenv.env['GOOGLE_MAPS_API_KEY'] ?? '';
    _defaultLatLng = widget.initialLatLng;
  }

  bool _validPin(LatLng pin) =>
      pin.latitude.isFinite && pin.longitude.isFinite &&
      pin.latitude.abs() <= 90 && pin.longitude.abs() <= 180 &&
      !(pin.latitude == 0 && pin.longitude == 0);

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  Future<void> getCurrentLocation() async {
    if (_locating) return;
    _dismissLocationGuide();
    setState(() => _locating = true);
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (!mounted) return;
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _message('Location permission unavailable. Search or tap the map.');
        return;
      }
      final position = await Geolocator.getCurrentPosition()
          .timeout(const Duration(seconds: 15));
      if (!mounted) return;
      final pin = LatLng(position.latitude, position.longitude);
      if (!_validPin(pin)) {
        _message('Current location unavailable. Select a place on the map.');
        return;
      }
      _moveCameraTo(pin);
      await _onMapTap(pin);
    } catch (_) {
      _message('Unable to fetch GPS location. Search or tap a place instead.');
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _onMapTap(LatLng position) async {
    if (!mounted || !_validPin(position)) return;
    _dismissLocationGuide();
    // Commit the marker immediately; reverse geocoding is only a label.
    setState(() {
      _selectedLatLng = position;
      _selectedAddress = null;
    });
    try {
      final placemarks = await placemarkFromCoordinates(
        position.latitude, position.longitude,
      );
      if (!mounted || _selectedLatLng != position || placemarks.isEmpty) return;
      final place = placemarks.first;
      setState(() {
        _selectedAddress = [place.name, place.subLocality,
          place.administrativeArea, place.locality]
            .whereType<String>().where((part) => part.isNotEmpty).join(', ');
      });
    } catch (_) {
      // A label lookup failure must not discard valid selected coordinates.
    }
  }

  void _moveCameraTo(LatLng latLng) {
    if (!mounted) return;
    setState(() => _selectedLatLng = latLng);
    _mapController?.animateCamera(CameraUpdate.newLatLngZoom(latLng, 17));
  }

  @override
  void dispose() {
    _searchController.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkModeOn;
    final surface = isDark ? const Color(0xFF151719) : Colors.white;
    final foreground = isDark ? Colors.white : const Color(0xFF172019);
    final muted = isDark ? const Color(0xFFABB4AD) : const Color(0xFF5D6861);
    final field = isDark ? const Color(0xFF24282A) : const Color(0xFFF1F4F1);
    final border = isDark ? const Color(0xFF343B36) : const Color(0xFFDCE5DE);
    const green = Color(0xFF32B526);
    final pin = _selectedLatLng;
    final canConfirm = pin != null && _validPin(pin);
    return Dialog(
      backgroundColor: surface,
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: 480,
        height: MediaQuery.sizeOf(context).height * .80,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 10),
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(color: green.withValues(alpha: .13), borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.explore_outlined, color: green, size: 24),
                ),
                const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Explore a location', style: TextStyle(color: foreground, fontSize: 18, fontWeight: FontWeight.w700)),
                  Text('Choose your Travel Mode destination', style: TextStyle(color: muted, fontSize: 11), maxLines: 2),
                ])),
                IconButton(tooltip: 'Close', onPressed: () => Navigator.of(context).pop(), icon: Icon(Icons.close, color: foreground)),
              ]),
            ),
            Expanded(
              child: Stack(children: [
                Positioned.fill(child: ColoredBox(
                  color: field,
                  child: GoogleMap(
                    myLocationEnabled: true,
                    myLocationButtonEnabled: false,
                    zoomControlsEnabled: false,
                    initialCameraPosition: CameraPosition(target: _defaultLatLng, zoom: 15),
                    onMapCreated: (controller) async {
                      _mapController = controller;
                      try {
                        final style = await DefaultAssetBundle.of(context).loadString(isDark ? 'assets/map_styles/dark.json' : 'assets/map_styles/light.json');
                        if (mounted) await controller.setMapStyle(style);
                      } catch (_) {
                        // Keep the default map style if the asset is unavailable.
                      } finally {
                        _onMapReady();
                      }
                      if (mounted && _selectedLatLng != null) {
                        controller.animateCamera(CameraUpdate.newLatLngZoom(_selectedLatLng!, 17));
                      }
                    },
                    markers: pin == null ? {} : {Marker(markerId: const MarkerId('selected'), position: pin, infoWindow: InfoWindow(title: _selectedAddress ?? 'Selected destination'))},
                    onTap: _onMapTap,
                  ),
                )),
                if (!_mapReady)
                  Positioned.fill(child: IgnorePointer(child: ColoredBox(color: field, child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const CircularProgressIndicator(color: green, strokeWidth: 2),
                    const SizedBox(height: 12),
                    Text('Loading map…', style: TextStyle(color: muted)),
                  ]))))),
                if (_showLocationGuide)
                  Positioned(top: 6, right: 6, child: IgnorePointer(
                    child: Container(
                      width: 60, height: 60,
                      decoration: BoxDecoration(
                        color: green.withValues(alpha: .20),
                        border: Border.all(color: green, width: 2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                  )),
                Positioned(top: 12, right: 12, child: Material(
                  color: surface, elevation: 3, borderRadius: BorderRadius.circular(14),
                  child: IconButton(
                    tooltip: 'Fetch My Location',
                    onPressed: _locating ? null : getCurrentLocation,
                    icon: _locating ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: green)) : const Icon(Icons.my_location, color: green),
                  ),
                )),
                Positioned(top: 12, left: 12, right: 68, child: Material(
                  color: surface, elevation: 3, borderRadius: BorderRadius.circular(14),
                  child: GooglePlaceAutoCompleteTextField(
                    textEditingController: _searchController,
                    googleAPIKey: apiKey,
                    isCrossBtnShown: false,
                    boxDecoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: border)),
                    inputDecoration: InputDecoration(
                      hintText: widget.searchMessage,
                      prefixIcon: Icon(Icons.search, color: muted, size: 20),
                      hintStyle: TextStyle(color: muted, fontSize: 13),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      border: InputBorder.none, enabledBorder: InputBorder.none, focusedBorder: InputBorder.none,
                    ),
                    debounceTime: 800,
                    countries: const ['in'],
                    isLatLngRequired: true,
                    itemClick: (Prediction place) {
                      if (!mounted) return;
                      _dismissLocationGuide();
                      _searchController.text = place.description ?? '';
                      FocusScope.of(context).unfocus();
                    },
                    getPlaceDetailWithLatLng: (place) {
                      if (!mounted) return;
                      final lat = double.tryParse(place.lat ?? '');
                      final lng = double.tryParse(place.lng ?? '');
                      if (lat != null && lng != null && _validPin(LatLng(lat, lng))) {
                        _moveCameraTo(LatLng(lat, lng));
                        setState(() => _selectedAddress = place.description);
                      } else {
                        _message('Location unavailable. Tap the map to select a place.');
                      }
                      FocusManager.instance.primaryFocus?.unfocus();
                    },
                  ),
                )),
                if (_showLocationGuide)
                  Positioned(top: 66, right: 12, left: 12, child: Align(
                    alignment: Alignment.topRight,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 300),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(right: 16),
                            child: Icon(Icons.arrow_drop_up, size: 24,
                              color: Color(0xFF145A27)),
                          ),
                          Material(
                            color: const Color(0xFF145A27),
                            elevation: 5,
                            borderRadius: BorderRadius.circular(12),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
                              child: Row(children: [
                                const Icon(Icons.my_location, color: Colors.white, size: 23),
                                const SizedBox(width: 10),
                                const Expanded(child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text('Fetch My Location', style: TextStyle(
                                      color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14)),
                                    SizedBox(height: 4),
                                    Text('Tap the highlighted icon above to fetch your current location.',
                                      style: TextStyle(color: Colors.white, fontSize: 12)),
                                  ],
                                )),
                                IconButton(
                                  tooltip: 'Dismiss location guide',
                                  onPressed: _dismissLocationGuide,
                                  icon: const Icon(Icons.close, color: Colors.white, size: 20),
                                ),
                              ]),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Row(children: [
                  Icon(Icons.place_outlined, color: canConfirm ? green : muted, size: 25),
                  const SizedBox(width: 10),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(canConfirm ? 'Selected destination' : 'Choose a destination', style: TextStyle(color: foreground, fontSize: 14, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 3),
                    Text(canConfirm ? (_selectedAddress?.trim().isNotEmpty == true ? _selectedAddress! : '${pin!.latitude.toStringAsFixed(5)}, ${pin!.longitude.toStringAsFixed(5)}') : 'Search for a place or tap anywhere on the map.', maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: muted, fontSize: 12)),
                  ])),
                ]),
                const SizedBox(height: 14),
                SizedBox(width: double.infinity, height: 48, child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: green, foregroundColor: Colors.black, disabledBackgroundColor: field, disabledForegroundColor: muted, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13))),
                  onPressed: canConfirm ? () {
                    FocusManager.instance.primaryFocus?.unfocus();
                    Navigator.of(context).pop(pin);
                  } : null,
                  icon: const Icon(Icons.explore_outlined, size: 20),
                  label: const Text('Start exploring', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                )),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}
