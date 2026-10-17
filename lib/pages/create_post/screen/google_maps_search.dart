import 'package:around_you/constants/image_path.dart';
import 'package:around_you/pages/create_post/domain/create_post_cubit.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/router/app_routes.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/shared/widgets/dialog/app_dialog.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geocoding/geocoding.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_places_flutter/google_places_flutter.dart';
import 'package:google_places_flutter/model/prediction.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// When provided, replaces [CreatePostCubit] updates (e.g. organization onboarding).
typedef MapSearchCommitCallback = void Function(LatLng latLng, String placeName);

class MapSearchWithPlaces extends StatefulWidget {
  final LatLng initialLatLng;
  final String searchMessage;
  final double radius;
  /// Mirrors the main screen place field when opening from the map.
  final String initialSearchText;

  /// When non-null, location/search updates go here instead of [CreatePostCubit].
  final MapSearchCommitCallback? onCommitSelection;

  const MapSearchWithPlaces({
    super.key,
    required this.initialLatLng,
    required this.searchMessage,
    required this.radius,
    this.initialSearchText = '',
    this.onCommitSelection,
  });

  static Future<void> show({
    required BuildContext context,
    required LatLng latlang,
    required String searchMessage,
    required double radius,
    String initialSearchText = '',
    MapSearchCommitCallback? onCommitSelection,
  }) async {
    await showDialog(
      context: context,
      builder:
          (_) => Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: double.infinity,
                minWidth: double.infinity,
              ),
              child: MapSearchWithPlaces(
                initialLatLng: latlang,
                searchMessage: searchMessage,
                radius: radius,
                initialSearchText: initialSearchText,
                onCommitSelection: onCommitSelection,
              ),
            ),
          ),
    );
  }

  @override
  State<MapSearchWithPlaces> createState() => _MapSearchWithPlacesState();
}

class _MapSearchWithPlacesState extends State<MapSearchWithPlaces> {
  late GoogleMapController _mapController;

  LatLng? _selectedLatLng;
  String? _selectedAddress;
  late LatLng _defaultLatLng;

  late final String apiKey;

  late BitmapDescriptor customMarker;
  final TextEditingController _searchController = TextEditingController();

  // 🔥 India boundary logic
  bool isWithinIndia(double lat, double lon) {
    const latMin = 8.0667, latMax = 37.1000;
    const lonMin = 68.1167, lonMax = 97.4167;

    return lat >= latMin && lat <= latMax && lon >= lonMin && lon <= lonMax;
  }

  @override
  void initState() {
    super.initState();
    apiKey = dotenv.env['GOOGLE_MAPS_API_KEY'] ?? '';
    _defaultLatLng = widget.initialLatLng;
    _selectedLatLng = widget.initialLatLng;
    _searchController.text = widget.initialSearchText;
    _loadCustomMarker();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _prefillAddressFromInitial();
    });
  }

  Future<void> _prefillAddressFromInitial() async {
    if (!mounted) return;
    final lat = widget.initialLatLng.latitude;
    final lng = widget.initialLatLng.longitude;
    if (!isWithinIndia(lat, lng)) return;
    try {
      final placemarks = await placemarkFromCoordinates(lat, lng);
      if (!mounted || placemarks.isEmpty) return;
      final p = placemarks.first;
      final parts = <String>[
        if (p.name != null && p.name!.trim().isNotEmpty) p.name!.trim(),
        if (p.subLocality != null && p.subLocality!.trim().isNotEmpty)
          p.subLocality!.trim(),
        if (p.locality != null && p.locality!.trim().isNotEmpty)
          p.locality!.trim(),
      ];
      final fallback = parts.join(', ');
      if (fallback.isEmpty) return;
      setState(() {
        _selectedAddress ??= fallback;
      });
    } catch (_) {}
  }

  Future<void> _loadCustomMarker() async {
    customMarker = await BitmapDescriptor.fromAssetImage(
      const ImageConfiguration(size: Size(16, 16)),
      ImagePath.mapLogo,
    );
    if (mounted) setState(() {});
  }

  void _commitLocationAndPlace(LatLng lat, String place) {
    if (widget.onCommitSelection != null) {
      widget.onCommitSelection!(lat, place);
    } else {
      context.read<CreatePostCubit>().onPlaceControllerChanged(place);
      context.read<CreatePostCubit>().onLocationSelected(lat);
    }
  }

  Future<void> getCurrentLocation() async {
    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Enable location permissions.")),
      );
      return;
    }

    Position position = await Geolocator.getCurrentPosition();

    final placemarks = await placemarkFromCoordinates(
      position.latitude,
      position.longitude,
    );

    setState(() {
      _defaultLatLng = LatLng(position.latitude, position.longitude);
      _selectedLatLng = _defaultLatLng;
      _selectedAddress =
          "${placemarks.first.name}, ${placemarks.first.subLocality}, ${placemarks.first.locality}";
    });

    _mapController.animateCamera(
      CameraUpdate.newLatLngZoom(_defaultLatLng, 11),
    );
    _commitLocationAndPlace(
      LatLng(position.latitude, position.longitude),
      _selectedAddress ?? '',
    );
  }

  void _onMapTap(LatLng position) async {
    // 🔥 Check India boundary
    if (!isWithinIndia(position.latitude, position.longitude)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select a location within India.")),
      );
      return;
    }

    setState(() => _selectedLatLng = position);

    final placemarks = await placemarkFromCoordinates(
      position.latitude,
      position.longitude,
    );

    if (placemarks.isNotEmpty) {
      setState(() {
        _selectedAddress =
            "${placemarks.first.name}, ${placemarks.first.subLocality}, ${placemarks.first.locality}";
      });
    }

    _commitLocationAndPlace(position, _selectedAddress ?? '');
  }

  void _moveCameraTo(LatLng latLng) {
    _mapController.animateCamera(CameraUpdate.newLatLngZoom(latLng, 11));
    setState(() => _selectedLatLng = latLng);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 24.widthMultiplier),
      child: AppDialog(
        hideCloseIcon: true,
        hideHider: true,
        showDivider: false,
        width: double.infinity,
        backgroundColor: isDark ? AppColors.neutral01 : Colors.white,
        dialogTitle: "Search Location",
        titleStyle: CustomTextStyle.heading4M(),
        child: SizedBox(
          height: 500.heightMultiplier,

          width: 600.widthMultiplier,
          child: Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12.radiusMultiplier),
                child: GoogleMap(
                  myLocationEnabled: true,
                  // Hidden for the same reason as travel_map.dart: the zoom and
                  // GPS controls overlap the buttons pinned at the bottom of the
                  // stack. The bottom-most button already calls
                  // getCurrentLocation().
                  myLocationButtonEnabled: false,
                  zoomControlsEnabled: false,
                  initialCameraPosition: CameraPosition(
                    target: _defaultLatLng,
                    zoom: 11,
                  ),
                  onMapCreated: (controller) async {
                    _mapController = controller;

                    final mapStyle = await DefaultAssetBundle.of(
                      context,
                    ).loadString(
                      isDark
                          ? "assets/map_styles/dark.json"
                          : "assets/map_styles/light.json",
                    );

                    controller.setMapStyle(mapStyle);
                  },
                  markers: {
                    if (_selectedLatLng != null)
                      Marker(
                        markerId: const MarkerId("selected"),
                        icon: customMarker,
                        position: _selectedLatLng!,
                        infoWindow: InfoWindow(
                          title: _selectedAddress ?? "Selected location",
                        ),
                      ),
                  },
                  circles: {
                    if (_selectedLatLng != null)
                      Circle(
                        circleId: const CircleId("radius"),
                        center: _selectedLatLng!,
                        radius: widget.radius,
                        fillColor: AppColors.primary01.withOpacity(0.15),
                        strokeColor: Colors.transparent,
                      ),
                  },
                  onTap: _onMapTap,
                ),
              ),

              // 🔍 Search bar
              Positioned(
                top: 24.widthMultiplier,
                left: 8.widthMultiplier,
                right: 8.widthMultiplier,
                child: Material(
                  elevation: 4,
                  borderRadius: BorderRadius.circular(32.radiusMultiplier),
                  child: GooglePlaceAutoCompleteTextField(
                    googleAPIKey: apiKey,
                    textEditingController: _searchController,
                    isCrossBtnShown: false,
                    countries: const ["in"],
                    debounceTime: 800,
                    isLatLngRequired: true,

                    boxDecoration: BoxDecoration(
                      color: isDark ? AppColors.neutral01 : Colors.white,
                      borderRadius: BorderRadius.circular(32.radiusMultiplier),
                    ),

                    itemClick: (Prediction place) {
                      _searchController.text = place.description ?? '';
                      FocusScope.of(context).unfocus();
                    },

                    getPlaceDetailWithLatLng: (place) {
                      final lat = double.tryParse(place.lat ?? '');
                      final lng = double.tryParse(place.lng ?? '');
                      final name = place.description;

                      if (lat == null || lng == null) return;

                      // 🔥 Validate India boundary
                      if (!isWithinIndia(lat, lng)) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              "Please select a location within India.",
                            ),
                          ),
                        );
                        return;
                      }

                      final newLatLng = LatLng(lat, lng);
                      _moveCameraTo(newLatLng);

                      setState(() => _selectedAddress = name);

                      _commitLocationAndPlace(newLatLng, name ?? '');
                      // Runs after itemClick's unfocus: the package fetches place
                      // details asynchronously and rebuilds the field, bringing the
                      // keyboard back. Dismiss once the frame settles. Tapping the
                      // field still reopens it as normal.
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        FocusManager.instance.primaryFocus?.unfocus();
                      });
                    },

                    inputDecoration: InputDecoration(
                      filled: true,
                      fillColor: isDark ? Colors.black : Colors.white,
                      hintText: widget.searchMessage,
                      hintStyle: TextStyle(
                        color: isDark ? Colors.white70 : Colors.black54,
                      ),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 16.widthMultiplier,
                      ),
                      suffixIcon: Icon(
                        Icons.search,
                        color: isDark ? Colors.white : Colors.grey,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(
                          32.radiusMultiplier,
                        ),
                        borderSide: BorderSide(
                          color: isDark ? Colors.white24 : Colors.black26,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // Confirm button showing selected address
              if (_selectedAddress != null)
                Positioned(
                  bottom: 60,
                  left: 20,
                  right: 20,
                  child: GestureDetector(
                    onTap: () => AppRoutes.appRouter.pop(),
                    child: Container(
                      height: 48,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xff002C10),
                            Color(0xff024837),
                            Color(0xff029437),
                          ],
                        ),
                      ),
                      child: Center(
                        child: Text(
                          _selectedAddress!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: CustomTextStyle.body2B(color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                ),

              // Fetch current location
              Positioned(
                bottom: 10,
                left: 20,
                right: 20,
                child: GestureDetector(
                  onTap: () {
                    getCurrentLocation();
                  },
                  child: Container(
                    height: 48,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xff002C10),
                          Color(0xff024837),
                          Color(0xff029437),
                        ],
                      ),
                    ),
                    child: const Center(
                      child: Text(
                        "Fetch My Location",
                        style: TextStyle(color: Colors.white, fontSize: 14),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
