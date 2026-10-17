import 'package:around_you/constants/image_path.dart';
import 'package:around_you/core/user_notifier/user_cubit.dart';
import 'package:around_you/gen/translation/locale_keys.g.dart';
import 'package:around_you/pages/onboarding/domain/onboarding_cubit.dart';
import 'package:around_you/pages/onboarding/domain/onboarding_state.dart';
import 'package:around_you/pages/profile/domain/profile_cubit.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/router/app_routes.dart';
import 'package:around_you/router/routes.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/shared/widgets/common_post_widget.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geocoding/geocoding.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gmf;
import 'package:google_maps_apis/places.dart' as gapi;
import 'package:flutter_typeahead/flutter_typeahead.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class LocationSearchScreen extends StatefulWidget {
  final bool isForEditScreen;
  const LocationSearchScreen({super.key, required this.isForEditScreen});

  @override
  State<LocationSearchScreen> createState() => _LocationSearchScreenState();
}

class _LocationSearchScreenState extends State<LocationSearchScreen> {
  gmf.GoogleMapController? _mapController;
  final TextEditingController _searchController = TextEditingController();
  late gapi.GoogleMapsPlaces _places;
  late final String _googleMapsApiKey;
  String address = '';
  late gmf.LatLng latLng;
  late gmf.BitmapDescriptor customMarker;

  static const gmf.CameraPosition _kInitialCameraPosition = gmf.CameraPosition(
    target: gmf.LatLng(28.7041, 77.1025), // New Delhi, India
    zoom: 10.0,
  );

  Set<gmf.Marker> _markers = {};
  Set<gmf.Circle> _circles = {}; // ✅ Added for circles

  @override
  void initState() {
    super.initState();
    _googleMapsApiKey = dotenv.env['GOOGLE_MAPS_API_KEY'] ?? '';
    _places = gapi.GoogleMapsPlaces(apiKey: _googleMapsApiKey);
    _loadCustomMarker();
    if (mounted) {
      setState(() {});
    }
    // _getCurrentLocation() already requests locationWhenInUse itself; the
    // separate locationPermission() call that used to sit here fired a second,
    // concurrent request for the same permission on screen entry.
    _getCurrentLocation();
    if (!widget.isForEditScreen) {
      saveRoute();
    }
  }

  Future<void> _loadCustomMarker() async {
    customMarker = await getCustomMarker(ImagePath.mapLogo, 16);
  }

  Future<gmf.BitmapDescriptor> getCustomMarker(
    String assetPath,
    int targetWidth,
  ) async {
    return await gmf.BitmapDescriptor.fromAssetImage(
      ImageConfiguration(
        size: Size(targetWidth.toDouble(), targetWidth.toDouble()),
      ),
      assetPath,
    );
  }

  void saveRoute() async {
    context.read<UserCubit>().saveUserLastScreenRoutes(Routes.searchPlace);
  }

  void _addCircle(gmf.LatLng center) {
    setState(() {
      _circles.clear();
      _circles.add(
        gmf.Circle(
          circleId: const gmf.CircleId('radius_circle'),
          center: center,
          radius: 10000, // 10 km in meters
          fillColor: AppColors.primary01.withOpacity(0.2),
          strokeColor: Colors.transparent,
          strokeWidth: 2,
        ),
      );
    });
  }

  Future<void> _getCurrentLocation() async {
    var status = await Permission.locationWhenInUse.request();
    if (status.isGranted) {
      try {
        Position position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
        );

        gmf.LatLng currentLatLng = gmf.LatLng(
          position.latitude,
          position.longitude,
        );
        setState(() {
          latLng = currentLatLng;
        });
        // ✅ Get address from coordinates
        List<Placemark> placemarks = await placemarkFromCoordinates(
          position.latitude,
          position.longitude,
        );

        if (placemarks.isNotEmpty) {
          Placemark place = placemarks[0];
          setState(() {
            address =
                "${place.street}, ${place.locality}, ${place.administrativeArea}, ${place.country}";
          });
        }

        _mapController?.animateCamera(
          gmf.CameraUpdate.newLatLngZoom(currentLatLng, 11.0),
        );

        setState(() {
          _markers.add(
            gmf.Marker(
              markerId: const gmf.MarkerId('current_location'),
              position: currentLatLng,
              infoWindow: gmf.InfoWindow(title: 'Your Current Location'),
              icon: customMarker,
            ),
          );
        });

        _addCircle(currentLatLng);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not get current location.')),
          );
        }
      }
    }
  }

  Future<List<gapi.Prediction>> _getPlaceSuggestions(String pattern) async {
    if (pattern.isEmpty) return [];
    final response = await _places.autocomplete(
      pattern,
      components: [gapi.Component(gapi.Component.country, "in")],
    );
    if (response.isOk) {
      return response.predictions ?? [];
    } else {
      print("Places API Error: ${response.errorMessage}");
      return [];
    }
  }

  Future<void> _onSuggestionSelected(gapi.Prediction prediction) async {
    _searchController.text = prediction.description ?? '';
    FocusScope.of(context).unfocus();

    final response = await _places.getDetailsByPlaceId(prediction.placeId!);
    if (response.isOk) {
      final place = response.result;
      if (place != null && place.geometry != null) {
        final lat = place.geometry!.location.lat;
        final lng = place.geometry!.location.lng;

        if (!isWithinIndia(lat, lng)) {
          setState(() {
            latLng = gmf.LatLng(lat, lng);
          });
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Please select a location within India.'),
              ),
            );
          }
          return;
        }
        gmf.LatLng selectedLatLng = gmf.LatLng(lat, lng);
        setState(() {
          latLng = gmf.LatLng(lat, lng);
        });
        _mapController?.animateCamera(
          gmf.CameraUpdate.newLatLngZoom(selectedLatLng, 11.0),
        );

        setState(() {
          address = response.result?.formattedAddress ?? '';
          _markers.clear();
          _markers.add(
            gmf.Marker(
              markerId: gmf.MarkerId(place.placeId!),
              position: selectedLatLng,
              icon: customMarker,
              infoWindow: gmf.InfoWindow(
                title: place.name,
                snippet: place.formattedAddress,
              ),
            ),
          );
        });

        _addCircle(selectedLatLng); // ✅ Add circle
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Could not get details for ${prediction.description}.',
            ),
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _mapController?.dispose();
    _searchController.dispose();
    _places.dispose();
    super.dispose();
  }

  bool isWithinIndia(double lat, double lon) {
    const latMin = 8.0667, latMax = 37.1000;
    const lonMin = 68.1167, lonMax = 97.4167;

    return lat >= latMin && lat <= latMax && lon >= lonMin && lon <= lonMax;
  }

  @override
  Widget build(BuildContext context) {
    final isdark = context.isDarkMode;
    return Scaffold(
      backgroundColor: isdark ? AppColors.neutral01 : AppColors.neutral09,
      body: SafeArea(
        child: Stack(
          children: [
            gmf.GoogleMap(
              initialCameraPosition: _kInitialCameraPosition,
              onMapCreated: (gmf.GoogleMapController controller) async {
                _mapController = controller;
                if (_markers.any(
                  (m) => m.markerId.value == 'current_location',
                )) {
                  final current = _markers.firstWhere(
                    (m) => m.markerId.value == 'current_location',
                  );
                  _mapController?.animateCamera(
                    gmf.CameraUpdate.newLatLng(current.position),
                  );
                }
                final isDark = context.isDarkModeOn;

                String style = await DefaultAssetBundle.of(context).loadString(
                  isDark
                      ? "assets/map_styles/dark.json"
                      : "assets/map_styles/light.json",
                );

                _mapController?.setMapStyle(style);
              },
              markers: _markers,
              circles: _circles, // ✅ Added circles

              myLocationEnabled: true,
              // Hidden: it overlaps the bottom sheet pinned at bottom: 0. The
              // "Fetch My Location" button in that sheet calls
              // _getCurrentLocation(), so the control is redundant here.
              myLocationButtonEnabled: false,
              zoomControlsEnabled: false,
            ),
            Positioned(
              top: 64.heightMultiplier,
              left: 10.widthMultiplier,
              right: 10.widthMultiplier,
              child: Card(
                color: isdark ? AppColors.neutral01 : AppColors.neutral09,
                elevation: 8.0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.0),
                ),
                child: TypeAheadField<gapi.Prediction>(
                  suggestionsCallback: (pattern) async {
                    return await _getPlaceSuggestions(pattern);
                  },
                  itemBuilder: (context, gapi.Prediction suggestion) {
                    return ListTile(
                      leading: const Icon(Icons.location_on),
                      title: Text(suggestion.description ?? ''),
                    );
                  },
                  onSelected: (gapi.Prediction suggestion) {
                    _onSuggestionSelected(suggestion);
                  },
                  builder: (
                    context,
                    TextEditingController controller,
                    FocusNode focusNode,
                  ) {
                    return TextField(
                      controller: controller,
                      focusNode: focusNode,
                      decoration: InputDecoration(
                        hintText: 'Search for a location...',
                        hintStyle: CustomTextStyle.body2M(),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12.0),
                          borderSide: BorderSide.none,
                        ),
                        filled: true,
                        fillColor:
                            isdark ? AppColors.neutral01 : AppColors.neutral09,
                        suffixIcon: Icon(
                          Icons.search,
                          color:
                              isdark
                                  ? AppColors.neutral09
                                  : AppColors.neutral01,
                        ),

                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16.0,
                          vertical: 12.0,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            Positioned(
              top: 120.heightMultiplier,
              right: 20.widthMultiplier,
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: 8.heightMultiplier,
                  vertical: 4.widthMultiplier,
                ),
                decoration: BoxDecoration(
                  color: AppColors.neutral03,
                  borderRadius: BorderRadius.circular(4.widthMultiplier),
                ),
                child: Text(
                  "Radius: 10km",
                  style: CustomTextStyle.body2B(
                    color: AppColors.neutral09,
                  ).copyWith(fontSize: 12.widthMultiplier),
                ),
              ),
            ),
            Positioned(
              bottom: 0.heightMultiplier,
              left: 0,
              right: 0,
              child: BlocBuilder<OnboardingCubit, OnboardingState>(
                builder: (context, state) {
                  return Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 16.widthMultiplier,
                    ),
                    decoration: BoxDecoration(
                      color: isdark ? AppColors.neutral01 : AppColors.neutral09,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(24.widthMultiplier),
                        topRight: Radius.circular(24.widthMultiplier),
                      ),
                    ),
                    child: Column(
                      children: [
                        Container(
                          margin: EdgeInsets.symmetric(
                            vertical: 8.heightMultiplier,
                          ),
                          width: 80.widthMultiplier,
                          height: 3.widthMultiplier,

                          color: AppColors.neutral06,
                          child: Text(""),
                        ),
                        12.toVerticalSizedBox,
                        Row(
                          children: [
                            Text(address, style: CustomTextStyle.body2M()),
                          ],
                        ),
                        12.toVerticalSizedBox,
                        GestureDetector(
                          onTap: () async {
                            _getCurrentLocation();
                          },
                          child: Container(
                            height: 54.heightMultiplier,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(
                                12.radiusMultiplier,
                              ),
                              gradient: LinearGradient(
                                colors: [
                                  Color(0xff002C10),
                                  Color(0xff002C10),
                                  Color.fromARGB(255, 1, 72, 28),
                                  Color.fromARGB(255, 2, 148, 55),
                                  Color.fromARGB(255, 2, 148, 55),
                                ],
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  "Fetch My Location",
                                  style: CustomTextStyle.outfitBold().copyWith(
                                    color: AppColors.neutral09,
                                    fontSize: 16.textMultiplier,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        ),

                        12.toVerticalSizedBox,
                        GestureDetector(
                          onTap: () async {
                            // LocationPermission permission =
                            //     await Geolocator.checkPermission();
                            // if (permission == LocationPermission.whileInUse ||
                            //     permission == LocationPermission.always) {
                            if (isWithinIndia(
                              latLng.latitude,
                              latLng.longitude,
                            )) {
                              if (widget.isForEditScreen) {
                                context.read<ProfileCubit>().selectedLocation(
                                  latLong: latLng,
                                  address: address,
                                );
                                AppRoutes.appRouter.pop();
                              } else {
                                context
                                    .read<OnboardingCubit>()
                                    .updateUserProfile(
                                      lat: latLng.latitude,
                                      long: latLng.longitude,
                                    );
                                AppRoutes.appRouter.go(Routes.interest);
                              }
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Please select a location within India.',
                                  ),
                                ),
                              );
                            }
                            // }
                          },
                          child: Container(
                            height: 54.heightMultiplier,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(
                                12.radiusMultiplier,
                              ),
                              gradient: LinearGradient(
                                colors: [
                                  Color(0xff002C10),
                                  Color(0xff002C10),
                                  Color.fromARGB(255, 1, 72, 28),
                                  Color.fromARGB(255, 2, 148, 55),
                                  Color.fromARGB(255, 2, 148, 55),
                                ],
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  LocaleKeys.continues.tr(),
                                  style: CustomTextStyle.outfitBold().copyWith(
                                    color: AppColors.neutral09,
                                    fontSize: 16.textMultiplier,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        ),

                        24.toVerticalSizedBox,
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
