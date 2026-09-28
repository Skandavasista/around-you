import 'package:around_you/constants/image_path.dart';
import 'package:around_you/pages/create_post/domain/create_post_cubit.dart';
import 'package:around_you/pages/create_post/domain/create_post_state.dart';
import 'package:around_you/pages/create_post/screen/google_maps_search.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geocoding/geocoding.dart';

/// Map preview wired to [CreatePostCubit] (marker, drag, optional search dialog).
///
/// **Usage:** Only [GoogleMapsScreen] imports this widget; the rest of the app
/// uses other `GoogleMap` implementations (`travel_map.dart`, `google_search.dart`,
/// `custom_map_view.dart`, onboarding map, etc.) and is not affected by changes here.
class CustomMaps extends StatefulWidget {
  final LatLng? initialPosition;

  /// When true, a map tap opens [MapSearchWithPlaces]. Disable if this widget is
  /// reused somewhere that should not show that dialog (defaults to match Create Post).
  final bool openSearchDialogOnTap;

  const CustomMaps({
    Key? key,
    this.initialPosition,
    this.openSearchDialogOnTap = true,
  }) : super(key: key);

  @override
  State<CustomMaps> createState() => _CustomMapsState();
}

class _CustomMapsState extends State<CustomMaps> {
  GoogleMapController? mapController;
  late LatLng currentPosition;
  BitmapDescriptor? customMarker;

  @override
  void initState() {
    super.initState();
    currentPosition = widget.initialPosition ?? const LatLng(28.6139, 77.2090);
    _loadCustomMarker();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _applyMapStyle(); // 🔥 apply map style whenever theme changes
  }

  Future<void> _applyMapStyle() async {
    if (mapController == null) return;

    final isDark = context.isDarkMode;

    final style = await DefaultAssetBundle.of(context).loadString(
      isDark ? "assets/map_styles/dark.json" : "assets/map_styles/light.json",
    );

    mapController!.setMapStyle(style);
  }

  Future<void> _loadCustomMarker() async {
    customMarker = await BitmapDescriptor.fromAssetImage(
      const ImageConfiguration(size: Size(16, 16)),
      ImagePath.mapLogo,
    );

    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (customMarker == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return BlocListener<CreatePostCubit, CreatePostState>(
      listenWhen:
          (prev, curr) => prev.selectedLocation != curr.selectedLocation,
      listener: (context, state) {
        if (state.selectedLocation != null && mapController != null) {
          currentPosition = state.selectedLocation!;
          mapController!.animateCamera(CameraUpdate.newLatLng(currentPosition));
        }
      },
      child: GoogleMap(
        onMapCreated: (controller) async {
          mapController = controller;
          await _applyMapStyle(); // 🔥 apply style immediately
        },
        initialCameraPosition: CameraPosition(
          target: currentPosition,
          zoom: 14,
        ),
        onTap: widget.openSearchDialogOnTap
            ? (_) async {
                final cubit = context.read<CreatePostCubit>();
                final start =
                    cubit.state.selectedLocation ??
                    widget.initialPosition ??
                    currentPosition;
                await MapSearchWithPlaces.show(
                  context: context,
                  latlang: start,
                  searchMessage: 'Search place (e.g. Mysore Palace Mysore)',
                  radius: 500,
                  initialSearchText: cubit.state.placeController.value.text,
                );
              }
            : null,
        markers: {
          Marker(
            markerId: const MarkerId('selectedLocation'),
            icon: customMarker!,
            position: currentPosition,
            draggable: true,
            onDragEnd: (newPosition) async {
              currentPosition = newPosition;

              context.read<CreatePostCubit>().emit(
                context.read<CreatePostCubit>().state.copyWith(
                  selectedLocation: newPosition,
                ),
              );

              final placemarks = await placemarkFromCoordinates(
                newPosition.latitude,
                newPosition.longitude,
              );

              if (placemarks.isNotEmpty) {
                final p = placemarks.first;
                final address =
                    "${p.name ?? ''}, ${p.locality ?? ''}, ${p.country ?? ''}";

                context
                    .read<CreatePostCubit>()
                    .state
                    .placeController
                    .value
                    .text = address;
              }
            },
          ),
        },
        myLocationButtonEnabled: false,
        compassEnabled: true,
        zoomControlsEnabled: false,
      ),
    );
  }
}
