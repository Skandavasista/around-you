import 'package:around_you/pages/create_post/domain/create_post_cubit.dart';
import 'package:around_you/pages/home/domain/home_cubit.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/router/app_routes.dart';
import 'package:around_you/shared/widgets/common_post_widget.dart';

import 'package:around_you/shared/widgets/dialog/app_dialog.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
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
  static Future<void> show({
    required BuildContext context,
    required LatLng latlang,
    required String searchMessage,
  }) async {
    await showDialog(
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
  late GoogleMapController _mapController;

  LatLng? _selectedLatLng;
  String? _selectedAddress;
  late final String apiKey;

  final TextEditingController _searchController = TextEditingController();

  late LatLng _defaultLatLng;
  @override
  initState() {
    super.initState();
    apiKey = dotenv.env['GOOGLE_MAPS_API_KEY'] ?? '';
    setState(() {
      _defaultLatLng = widget.initialLatLng;
    });
    // _mapController.animateCamera(
    //   CameraUpdate.newLatLngZoom(widget.initialLatLng, 15),
    // );
    // getCurrentLocation();
  }

  Future<void> getCurrentLocation() async {
    Position position = await Geolocator.getCurrentPosition();
    final placemarks = await placemarkFromCoordinates(
      position.latitude,
      position.longitude,
    );
    setState(() {
      _defaultLatLng = LatLng(position.latitude, position.longitude);
      _selectedLatLng = _defaultLatLng;
      _selectedAddress =
          "${placemarks.first.name}, ${placemarks.first.subLocality}, ${placemarks.first.administrativeArea}, ${placemarks.first.locality}";
    });

    // Optionally move camera to current location
    _mapController.animateCamera(
      CameraUpdate.newLatLngZoom(_defaultLatLng, 17),
    );
    context.read<HomeCubit>().travelModelLatLong(
      latLong: _selectedLatLng ?? LatLng(0, 0),
    );
  }

  void _onMapTap(LatLng position) async {
    setState(() {
      _selectedLatLng = position;
    });

    final placemarks = await placemarkFromCoordinates(
      position.latitude,
      position.longitude,
    );
    context.read<CreatePostCubit>().onLocationSelected(
      _selectedLatLng ?? LatLng(0, 0),
    );

    if (placemarks.isNotEmpty) {
      setState(() {
        _selectedAddress =
            "${placemarks.first.name}, ${placemarks.first.subLocality}, ${placemarks.first.administrativeArea}, ${placemarks.first.locality}";
      });
      context.read<CreatePostCubit>().onLocationSelected(position);
      context.read<CreatePostCubit>().onPlaceControllerChanged(
        _selectedAddress ?? '',
      );
    }
  }

  void _moveCameraTo(LatLng latLng) {
    _mapController.animateCamera(CameraUpdate.newLatLngZoom(latLng, 17));
    setState(() {
      _selectedLatLng = latLng;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkModeOn;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.widthMultiplier),
      child: AppDialog(
        hideCloseIcon: true,
        hideHider: true,
        showDivider: false,
        borderRadius: 24.radiusMultiplier,
        backgroundColor: isDark ? AppColors.neutral01 : AppColors.neutral09,
        dialogTitle: "Search Location",
        titleStyle: CustomTextStyle.heading4M(),
        child: SizedBox(
          height: 500.heightMultiplier,
          width: 600.widthMultiplier,
          child: Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(24.radiusMultiplier),
                child: GoogleMap(
                  myLocationEnabled: true,
                  // The map's own controls are hidden because they sit in the
                  // bottom-right corner, on top of the "Fetch my Location" and
                  // "Okay" buttons. Nothing is lost: the blue location dot stays
                  // (myLocationEnabled), and "Fetch my Location" already calls
                  // getCurrentLocation(), which is all the GPS button did.
                  myLocationButtonEnabled: false,
                  zoomControlsEnabled: false,

                  initialCameraPosition: CameraPosition(
                    target: _defaultLatLng,
                    zoom: 20,
                  ),

                  onMapCreated: (controller) async {
                    _mapController = controller;

                    final isDark = context.isDarkModeOn;

                    String style = await DefaultAssetBundle.of(
                      context,
                    ).loadString(
                      isDark
                          ? "assets/map_styles/dark.json"
                          : "assets/map_styles/light.json",
                    );

                    _mapController.setMapStyle(style);
                  },
                  markers:
                      _selectedLatLng != null
                          ? {
                            Marker(
                              markerId: const MarkerId('selected'),
                              position: _selectedLatLng!,
                              infoWindow: InfoWindow(
                                title: _selectedAddress ?? 'Selected',
                              ),
                            ),
                          }
                          : {},
                  circles:
                      _selectedLatLng != null
                          ? {
                            Circle(
                              circleId: const CircleId('selected_radius'),
                              center: _selectedLatLng!,
                              radius: 100, // meters = 10 km
                              // A radius overlay should tint the map, not
                              // hide it. Dark mode used primary01 (#005610)
                              // at FULL opacity — an opaque, near-black green
                              // that swallowed the map beneath it. Light mode
                              // used the same dark green at 0.1, so faint it
                              // barely registered.
                              //
                              // Dark mode now uses the brighter travel-mode
                              // green already used by this screen's gradient,
                              // so it reads against a dark map; light mode
                              // keeps the dark green but at an opacity you can
                              // actually see. Both stay translucent.
                              fillColor:
                                  isDark
                                      ? const Color(
                                        0xff04AF43,
                                      ).withValues(alpha: 0.30)
                                      : AppColors.primary01.withValues(
                                        alpha: 0.22,
                                      ),
                              strokeColor: Colors.transparent,
                            ),
                          }
                          : {},
                  onTap: _onMapTap,
                ),
              ),
              Positioned(
                top: 24.widthMultiplier,
                left: 8.widthMultiplier,
                right: 8.widthMultiplier,
                child: Material(
                  elevation: 4,
                  borderRadius: BorderRadius.circular(32.radiusMultiplier),
                  shadowColor: Colors.black,
                  child: GooglePlaceAutoCompleteTextField(
                    textEditingController: _searchController,

                    // getPlaceDetailWithLatLng: (place) {
                    //   context.read<HomeCubit>().travelModelLatLong(
                    //     latLong: LatLng(
                    //       double.tryParse(place.lat ?? '0.0') ?? 0.0,
                    //       double.tryParse(place.lng ?? '0.0') ?? 0.0,
                    //     ),
                    //   );
                    //   context.read<HomeCubit>().roleBasedAccess(
                    //     isUserProfileNeedToCall: false,
                    //   );
                    //   AppRoutes.appRouter.pop();
                    // },
                    itemClick: (Prediction placemarks) {
                      // setState(() {
                      //   _selectedAddress =
                      //       "${placemarks.matchedSubstrings?.firstOrNull.}, ${placemarks.first.subLocality}, ${placemarks.first.administrativeArea}, ${placemarks.first.locality}";
                      // });

                      _searchController.text = placemarks.description ?? '';
                      FocusScope.of(context).unfocus();
                    },

                    googleAPIKey: apiKey,
                    isCrossBtnShown: false,
                    boxDecoration: BoxDecoration(
                      color: AppColors.neutral09,
                      borderRadius: BorderRadius.circular(32.radiusMultiplier),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.neutral06,
                          blurRadius: 1,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                    inputDecoration: InputDecoration(
                      suffixIcon: Icon(Icons.search),
                      hintText: widget.searchMessage,
                      filled: true,
                      fillColor:
                          isDark ? AppColors.neutral01 : AppColors.neutral09,

                      contentPadding: EdgeInsets.symmetric(
                        vertical: 0,
                        horizontal: 16.widthMultiplier,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(
                          32.radiusMultiplier,
                        ),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(
                          32.radiusMultiplier,
                        ),
                        borderSide: BorderSide.none,
                      ),
                      hintStyle: const TextStyle(color: Colors.grey),
                    ),
                    debounceTime: 800,
                    countries: const ["in"],
                    isLatLngRequired: true,

                    getPlaceDetailWithLatLng: (place) {
                      final lat = double.tryParse(place.lat ?? '');
                      final lng = double.tryParse(place.lng ?? '');
                      final name = place.description;

                      if (lat != null && lng != null) {
                        final latLng = LatLng(lat, lng);
                        _moveCameraTo(latLng);

                        setState(() {
                          _selectedAddress = name;
                        });

                        context.read<HomeCubit>().travelModelLatLong(
                          latLong: LatLng(
                            double.tryParse(place.lat ?? '0.0') ?? 0.0,
                            double.tryParse(place.lng ?? '0.0') ?? 0.0,
                          ),
                        );
                      }

                      // itemClick already unfocuses, but this callback runs
                      // afterwards — the package fetches place details
                      // asynchronously and rebuilds the field, which puts the
                      // keyboard straight back up over the map you just moved
                      // to. Dismiss once the frame has settled, so nothing
                      // re-focuses behind us. Tapping the field still opens
                      // the keyboard again as normal.
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        FocusManager.instance.primaryFocus?.unfocus();
                      });
                    },
                  ),
                ),
              ),

              Positioned(
                bottom: 60.widthMultiplier,
                left: 20.widthMultiplier,
                right: 20.widthMultiplier,
                child: GestureDetector(
                  onTap: () {
                    getCurrentLocation();
                  },
                  child: Container(
                    margin: EdgeInsets.symmetric(
                      horizontal: 24.widthMultiplier,
                    ),
                    padding: EdgeInsets.symmetric(
                      horizontal: 20.widthMultiplier,
                      vertical: 12.heightMultiplier,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary01,
                      borderRadius: BorderRadius.circular(12.radiusMultiplier),
                      gradient: LinearGradient(
                        colors: [
                          Color(0xff002C10),
                          Color.fromARGB(255, 1, 72, 28),
                          Color(0xff04AF43),
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.neutral06,
                          blurRadius: 1,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        'Fetch my Location',
                        style: CustomTextStyle.outfitBold().copyWith(
                          color: AppColors.neutral09,
                          fontSize: 12.textMultiplier,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 16.widthMultiplier,
                left: 20.widthMultiplier,
                right: 20.widthMultiplier,
                child: GestureDetector(
                  onTap: () {
                    if (_selectedLatLng == null) {
                      context.read<HomeCubit>().travelModelLatLong(
                        latLong: _defaultLatLng,
                      );
                    }
                    context.read<HomeCubit>().roleBasedAccess(
                      isUserProfileNeedToCall: false,
                    );
                    AppRoutes.appRouter.pop();
                  },
                  child: Container(
                    margin: EdgeInsets.symmetric(
                      horizontal: 24.widthMultiplier,
                    ),
                    padding: EdgeInsets.symmetric(
                      horizontal: 20.widthMultiplier,
                      vertical: 12.heightMultiplier,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary01,
                      borderRadius: BorderRadius.circular(12.radiusMultiplier),
                      gradient: LinearGradient(
                        colors: [
                          Color(0xff002C10),
                          Color.fromARGB(255, 1, 72, 28),
                          Color(0xff04AF43),
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.neutral06,
                          blurRadius: 1,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        'Okay',
                        style: CustomTextStyle.outfitBold().copyWith(
                          color: AppColors.neutral09,
                          fontSize: 12.textMultiplier,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ),
              ),
              // if (_selectedLatLng != null)
              //   Padding(
              //     padding: const EdgeInsets.all(8.0),
              //     child: Text(
              //       'Lat: ${_selectedLatLng!.latitude}, Lng: ${_selectedLatLng!.longitude}\n$_selectedAddress',
              //       textAlign: TextAlign.center,
              //     ),
              //   ),
            ],
          ),
        ),
      ),
    );
  }
}
