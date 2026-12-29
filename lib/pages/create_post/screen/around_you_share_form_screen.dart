import 'package:around_you/utils/image_loader.dart';
import 'package:around_you/shared/video_s.dart';
import 'package:around_you/router/api_route.dart';
import 'package:around_you/utils/geo_precision.dart';
import 'dart:io';
import 'package:video_player/video_player.dart';
import 'package:flutter/gestures.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:google_places_flutter/google_places_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:around_you/pages/create_post/domain/create_post_cubit.dart';
import 'package:around_you/pages/create_post/domain/create_post_state.dart';
import 'package:around_you/core/api_client/api_client.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';

/// Four screenshot-matched creation layouts. Wire callbacks to CreatePostCubit.
enum AroundShareType { post, whatsNew, help, memory }

class AroundYouShareFormScreen extends StatefulWidget {
  final AroundShareType type;
  final String username;
  final String? profileImageUrl;
  final VoidCallback? onGallery;
  final VoidCallback? onCamera;
  final VoidCallback? onPublish;
  final ValueChanged<List<XFile>>? onMediaSelected;
  final ValueChanged<String>? onAudienceChanged;
  final ValueChanged<String>? onCaptionChanged;
  final ValueChanged<String>? onCategoryChanged;
  final ValueChanged<String>? onEmergencyTypeChanged;
  final ValueChanged<String>? onMoodChanged;
  final ValueChanged<bool>? onStatusChanged;
  final ValueChanged<bool>? onManualAddressChanged;
  final VoidCallback? onFetchLocation;
  final Widget? mediaPreview;
  final Widget? locationSearch;
  final Widget? mapPicker;
  final int mediaCount;
  final bool publishing;
  final String? editPostId;
  final String initialCaption;
  final List<String> existingMedia;
  final int? initialPostType;
  final int? initialSubType;
  final int? initialStatus;
  final LatLng? initialLocation;
  final VoidCallback? onUpdated;

  const AroundYouShareFormScreen({super.key, required this.type,
    required this.username, this.profileImageUrl, this.onGallery, this.onCamera,
    this.onPublish, this.onMediaSelected, this.onAudienceChanged, this.onCaptionChanged, this.onCategoryChanged,
    this.onEmergencyTypeChanged, this.onMoodChanged, this.onStatusChanged,
    this.onManualAddressChanged, this.onFetchLocation, this.mediaPreview,
    this.locationSearch, this.mapPicker, this.mediaCount = 0,
    this.publishing = false, this.editPostId, this.initialCaption = '',
    this.existingMedia = const [], this.initialPostType, this.initialSubType,
    this.initialStatus, this.initialLocation, this.onUpdated});

  @override
  State<AroundYouShareFormScreen> createState() => _AroundYouShareFormScreenState();
}

class _AroundYouShareFormScreenState extends State<AroundYouShareFormScreen> {
  static const green = Color(0xFF2EB92D);
  static const panel = Color(0xFF141414);
  static const border = Color(0xFF292929);
  final caption = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _locationSearchController = TextEditingController();
  final TextEditingController _manualAddressController = TextEditingController();
  GoogleMapController? _mapController;
  static const LatLng _initialMapCenter = LatLng(12.9716, 77.5946);
  LatLng? _selectedLocation;
  bool _fetchingLocation = false;
  bool _showLocation = true;
  final PageController _mediaController = PageController();
  int _mediaIndex = 0;
  String? _locationError;

  bool _resolvingLocation = false;
  String? _manualResolvedAddress;
  bool get _locationBusy => _fetchingLocation || _resolvingLocation;

  // Validate the country, not just a rectangular geographic boundary.
  Future<Placemark> _indiaPlacemark(LatLng location) async {
    final places = await placemarkFromCoordinates(
      location.latitude, location.longitude,
    ).timeout(const Duration(seconds: 15));
    for (final place in places) {
      if (place.isoCountryCode?.toUpperCase() == 'IN') return place;
    }
    throw StateError('Please select a location within India.');
  }

  String _formattedAddress(Placemark place) => [
    place.name, place.street, place.subLocality, place.locality,
    place.administrativeArea, place.postalCode, place.country,
  ].whereType<String>().where((value) => value.trim().isNotEmpty).toSet().join(', ');

  Future<void> _commitLocation(LatLng location, String address) async {
    if (!mounted) return;
    setState(() {
      _selectedLocation = location;
      if (_editing) _locationChanged = true;
      _locationError = null;
      if (address.isNotEmpty) {
        _locationSearchController.text = address;
        _locationSearchController.selection = TextSelection.collapsed(offset: address.length);
      }
    });
    // The marker and selected coordinates are already stored even if the
    // native map is not ready yet. onMapCreated handles that case.
    try {
      await _mapController?.animateCamera(CameraUpdate.newLatLngZoom(location, 16));
    } catch (_) { /* Map may have been disposed while navigating. */ }
  }

  Future<void> _moveToLocation(LatLng location, {String? address}) async {
    if (_locationBusy || !mounted) return;
    setState(() {
      _resolvingLocation = true;
      _locationError = null;
      _manualResolvedAddress = null;
    });
    try {
      final place = await _indiaPlacemark(location);
      if (!mounted) return;
      await _commitLocation(location, address ?? _formattedAddress(place));
      if (mounted) FocusManager.instance.primaryFocus?.unfocus();
    } catch (error) {
      if (mounted) setState(() {
        _locationError = error is StateError ? error.message.toString()
            : 'Could not verify the location in India. Please try again.';
      });
    } finally {
      if (mounted) setState(() => _resolvingLocation = false);
    }
  }

  Future<bool> _resolveManualAddress() async {
    if (_locationBusy || !mounted) return false;
    final address = _manualAddressController.text.trim();
    if (address.isEmpty) {
      setState(() => _locationError = 'Enter an address in India.');
      return false;
    }
    if (_manualResolvedAddress == address && _selectedLocation != null) return true;
    setState(() { _resolvingLocation = true; _locationError = null; });
    try {
      // Search the address as written; do not silently substitute GPS or a
      // default city if the address cannot be resolved.
      final locations = await locationFromAddress(address)
          .timeout(const Duration(seconds: 15));
      if (locations.isEmpty) throw StateError('Address not found. Try the area and city.');
      final match = locations.first;
      final point = LatLng(match.latitude, match.longitude);
      final place = await _indiaPlacemark(point);
      if (!mounted || !manualAddress || _manualAddressController.text.trim() != address) return false;
      await _commitLocation(point, _formattedAddress(place));
      if (!mounted || !manualAddress || _manualAddressController.text.trim() != address) return false;
      setState(() => _manualResolvedAddress = address);
      FocusManager.instance.primaryFocus?.unfocus();
      return true;
    } catch (error) {
      if (mounted) setState(() => _locationError = error is StateError
          ? error.message.toString()
          : 'Could not find this address in India. Try the area and city or select a map location.');
      return false;
    } finally {
      if (mounted) setState(() => _resolvingLocation = false);
    }
  }

  Future<void> _fetchCurrentLocation() async {
    if (_locationBusy) return;
    setState(() { _fetchingLocation = true; _locationError = null; _manualResolvedAddress = null; });
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) throw StateError('Enable device location services and try again.');
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        throw StateError('Location permission is required. Enable it in app settings.');
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      ).timeout(const Duration(seconds: 20));
      final point = LatLng(position.latitude, position.longitude);
      final place = await _indiaPlacemark(point);
      if (!mounted) return;
      await _commitLocation(point, _formattedAddress(place));
      if (mounted) widget.onFetchLocation?.call();
    } catch (error) {
      if (mounted) setState(() => _locationError = error is StateError
          ? error.message.toString() : 'Could not verify your current location in India. Try again.');
    } finally {
      if (mounted) setState(() => _fetchingLocation = false);
    }
  }
  final List<XFile> _selectedMedia = [];
  String audience = 'Public';
  bool get _editing => widget.editPostId != null;
  bool? _editShowLocation;
  bool _statusChanged = false;
  bool _locationChanged = false;
  bool get _usesCubitMedia => !_editing && ( widget.type == AroundShareType.post || widget.type == AroundShareType.whatsNew || widget.type == AroundShareType.help || widget.type == AroundShareType.memory);
  bool get _canEditAudience => !_editing && widget.type == AroundShareType.post;
  String get _effectiveAudience => _canEditAudience ? audience : 'Public';
  bool _picking = false;
  bool _submitted = false;

  Future<void> _pickGallery() async {
    if (widget.onGallery != null && widget.type != AroundShareType.whatsNew && widget.type != AroundShareType.help && widget.type != AroundShareType.memory) { widget.onGallery!(); return; }
    if (_picking) return;
    setState(() => _picking = true);
    try {
      if (_usesCubitMedia) {
        await context.read<CreatePostCubit>().pickMedia(isUserPost: true);
      } else {
        final files = await _picker.pickMultiImage(imageQuality: 85);
        if (mounted) {
          setState(() => _selectedMedia.addAll(files.take(5 - _selectedMedia.length)));
          widget.onMediaSelected?.call(List.unmodifiable(_selectedMedia));
        }
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _pickCamera() async {
    if (widget.onCamera != null && widget.type != AroundShareType.whatsNew && widget.type != AroundShareType.help && widget.type != AroundShareType.memory) { widget.onCamera!(); return; }
    if (_picking) return;
    setState(() => _picking = true);
    try {
      if (_usesCubitMedia) {
        await context.read<CreatePostCubit>().pickFromCamera(isUserPost: true);
      } else {
        final file = await _picker.pickImage(source: ImageSource.camera);
        if (file != null && mounted && _selectedMedia.length < 5) {
          setState(() => _selectedMedia.add(file));
          widget.onMediaSelected?.call(List.unmodifiable(_selectedMedia));
        }
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  @override
  void initState() {
    super.initState();
    if (!_editing) return;
    caption.text = widget.initialCaption;
    _selectedLocation = widget.initialLocation;
    helpKind = widget.initialPostType == 3 ? 'Lost and Found' : 'Emergency';
    active = widget.initialStatus == 1;
    final sub = widget.initialSubType;
    if (sub != null && sub >= 0) {
      if (widget.type == AroundShareType.help && sub + 1 < _emergencyTypes.length) {
        emergencyType = _emergencyTypes[sub + 1];
      }
      if (widget.type == AroundShareType.memory && sub < _memoryMoods.length) {
        mood = _memoryMoods[sub];
      }
    }
  }

  Future<void> _updatePost() async {
    if (_submitted || _locationBusy) return;
    final id = widget.editPostId;
    if (id == null || id.isEmpty) return;
    final endpoint = switch (widget.type) {
      AroundShareType.post => ApiRoute.v2SharePost,
      AroundShareType.whatsNew => ApiRoute.v2WhatsNew,
      AroundShareType.help => ApiRoute.v2NeedHelp,
      AroundShareType.memory => ApiRoute.v2Memory,
    };
    final location = _selectedLocation;
    final body = <String, dynamic>{
      'post_id': id,
      if (widget.type == AroundShareType.post || caption.text.trim() != widget.initialCaption.trim())
        'caption': caption.text.trim(),
      if (widget.type != AroundShareType.post && _locationChanged && location != null) ...{
        'latitude': location.latitude.asApiCoordinate,
        'longitude': location.longitude.asApiCoordinate,
      },
      if (widget.type != AroundShareType.post && _editShowLocation != null)
        'show_location': _editShowLocation,
      if (widget.type == AroundShareType.help && _statusChanged) 'status': active ? 1 : 2,
    };
    if (body.length == 1) return;
    setState(() => _submitted = true);
    try {
      final response = await DioUtil().put(endpoint, body: body);
      if (response is! Map || response['updated'] is! num || (response['updated'] as num) <= 0) {
        throw StateError('Update not confirmed');
      }
      if (!mounted) return;
      widget.onUpdated?.call();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Post updated successfully')));
      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _submitted = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not update post. Please try again.')));
    }
  }

  Future<void> _publishPost() async {
    if (_submitted || _locationBusy) return;
    if (widget.type != AroundShareType.post && manualAddress) {
      if (!await _resolveManualAddress() || !mounted) return;
    }
    if (widget.type != AroundShareType.post && _locationError != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_locationError!)));
      return;
    }
    if (_editing) { _updatePost(); return; }
    if (!_canEditAudience) {
      widget.onAudienceChanged?.call('Public');
    }
    if (widget.type == AroundShareType.whatsNew && widget.onPublish == null) {
      final cubit = context.read<CreatePostCubit>();
      if (_submitted || cubit.isMediaUploading ||
          cubit.state.createPostApiStatus == ApiStatus.loading) return;
      final location = _selectedLocation;
      if (location == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a location.')),
        );
        return;
      }
      cubit.onLocationSelected(location);
      cubit.onShowLocationChanged(_showLocation);
      cubit.state.captionController.value.text = caption.text.trim();
      cubit.postWhatsNew(showLocation: _showLocation);
      return;
    }
    if (widget.type == AroundShareType.help && widget.onPublish == null) {
      final cubit = context.read<CreatePostCubit>();
      if (_submitted || cubit.isMediaUploading ||
          cubit.state.createPostApiStatus == ApiStatus.loading) return;
      final location = _selectedLocation;
      if (location == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a location.')),
        );
        return;
      }
      final isEmergency = helpKind == 'Emergency';
      final index = _emergencyTypes.indexOf(emergencyType);
      cubit.onLocationSelected(location);
      cubit.onShowLocationChanged(_showLocation);
      cubit.state.captionController.value.text = caption.text.trim();
      cubit.postNeedHelp(
        postType: isEmergency ? 2 : 3,
        status: active ? 1 : 2,
        subEmergency: isEmergency && index > 0 ? index - 1 : null,
        showLocation: _showLocation,
      );
      return;
    }
    if (widget.type == AroundShareType.memory && widget.onPublish == null) {
      final cubit = context.read<CreatePostCubit>();
      if (_submitted || cubit.isMediaUploading ||
          cubit.state.createPostApiStatus == ApiStatus.loading) return;
      final location = _selectedLocation;
      if (location == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a location.')),
        );
        return;
      }
      final moodIndex = _memoryMoods.indexOf(mood);
      cubit.onLocationSelected(location);
      cubit.onShowLocationChanged(_showLocation);
      cubit.state.captionController.value.text = caption.text.trim();
      cubit.postMemoryV2(
        emotionalTag: moodIndex < 0 ? null : moodIndex,
        showLocation: _showLocation,
      );
      return;
    }
    if (widget.type != AroundShareType.post) {
      if (widget.onPublish != null) {
        widget.onPublish!();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(
            '$heading publishing is not connected to an API yet. '
            'Connect the existing publishing callback to submit this post.',
          )),
        );
      }
      return;
    }
    if (widget.onPublish != null) {
      widget.onAudienceChanged?.call(_effectiveAudience);
      widget.onPublish!();
      return;
    }
    final cubit = context.read<CreatePostCubit>();
    // Share a Post accepts a non-empty caption with or without media.
    // Keep pending uploads and duplicate API submissions blocked.
    final text = caption.text.trim();
    if (_submitted || cubit.isMediaUploading ||
        cubit.state.createPostApiStatus == ApiStatus.loading ||
        text.isEmpty) return;
    cubit.onVisibilityChanged(_effectiveAudience == 'Public' ? 1 : 2);
    cubit.state.captionController.value.text = text;
    setState(() => _submitted = true);
    cubit.postUserRegularPost(false, '');
    // Cubit owns success/failure navigation and API status.
  }

  final GlobalKey _audienceAnchorKey = GlobalKey();

  Future<void> _chooseAudience() async {
    if (!_canEditAudience) return;
    final anchor = _audienceAnchorKey.currentContext?.findRenderObject();
    final overlay = Navigator.of(context).overlay?.context.findRenderObject();
    if (anchor is! RenderBox || overlay is! RenderBox ||
        !anchor.hasSize || !overlay.hasSize) return;
    final bottom = anchor.localToGlobal(
      Offset(0, anchor.size.height + 8), ancestor: overlay,
    );
    final menuWidth = (overlay.size.width - 32).clamp(0.0, 264.0).toDouble();
    final left = (bottom.dx - 84).clamp(16.0,
      (overlay.size.width - menuWidth - 16).clamp(16.0, double.infinity)).toDouble();
    final selected = await showMenu<String>(
      context: context,
      color: const Color(0xFF191919),
      elevation: 10,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: border),
      ),
      position: RelativeRect.fromLTRB(
        left, bottom.dy, overlay.size.width - left - menuWidth,
        overlay.size.height - bottom.dy,
      ),
      constraints: BoxConstraints.tightFor(width: menuWidth),
      menuPadding: const EdgeInsets.symmetric(vertical: 6),
      items: [
        for (final option in ['Public', 'Local'])
          PopupMenuItem<String>(
            value: option,
            height: 52,
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(option, style: const TextStyle(
                        color: Colors.white, fontSize: 14,
                        fontWeight: FontWeight.w700)),
                      Text(
                        option == 'Public'
                          ? 'Anyone on Around You can see it'
                          : 'Only people within 10 km of you',
                        style: const TextStyle(
                          color: Color(0xFFAAAAAA), fontSize: 14),
                      ),
                    ],
                  ),
                ),
                if (audience == option)
                  const Icon(Icons.check, color: green, size: 17),
              ],
            ),
          ),
      ],
    );
    if (selected == null || !mounted) return;
    setState(() => audience = selected);
    if (widget.type == AroundShareType.post) {
      context.read<CreatePostCubit>().onVisibilityChanged(selected == 'Public' ? 1 : 2);
    }
    widget.onAudienceChanged?.call(selected);
  }

  String helpKind = 'Emergency';
  String emergencyType = '';
  String mood = '';
  bool active = true;
  bool manualAddress = false;

  String get heading => switch (widget.type) {
    AroundShareType.post => 'Share a Post',
    AroundShareType.whatsNew => "What's New",
    AroundShareType.help => 'Need Help',
    AroundShareType.memory => 'Share a Memory',
  };

  String get hint => switch (widget.type) {
    AroundShareType.post => 'What would you like people nearby to know?',
    AroundShareType.whatsNew => 'What would you like people nearby to know?',
    AroundShareType.help => 'Describe what happened and how people can help...',
    AroundShareType.memory => 'Tell the story behind this moment...',
  };

  @override
  void dispose() {
    _mediaController.dispose();
    caption.dispose();
    _locationSearchController.dispose();
    _manualAddressController.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isPost = widget.type == AroundShareType.post;
    if (_editing) {
      final changed = caption.text.trim() != widget.initialCaption.trim() ||
          _locationChanged || _editShowLocation != null || _statusChanged;
      return _scaffold(isPost, !_submitted && !_locationBusy && (changed || (manualAddress && _manualAddressController.text.trim().isNotEmpty)));
    }
    if (_usesCubitMedia) {
      return BlocConsumer<CreatePostCubit, CreatePostState>(
        listener: (context, state) {
          if (state.createPostApiStatus == ApiStatus.failed && _submitted) {
            setState(() => _submitted = false);
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Post could not be published. Please try again.')),
            );
          }
        },
        builder: (context, state) {
          final cubit = context.read<CreatePostCubit>();
          final canPublish = !_submitted && !_locationBusy && !widget.publishing && !_picking &&
              !cubit.isMediaUploading && state.createPostApiStatus != ApiStatus.loading &&
              !state.adultContent.any((item) => item.values.contains(true)) &&
              state.selectedFiles.asMap().keys.every((index) => state.adultContent.any((item) => item['$index'] == false && item['url'] is String && (item['url'] as String).isNotEmpty)) &&
              // For Share a Post, media is optional; a caption is still required.
              // If media is present, the upload/content checks above still apply.
              (isPost ? caption.text.trim().isNotEmpty
                  : (state.selectedFiles.isNotEmpty || caption.text.trim().isNotEmpty));
          return _scaffold(isPost, canPublish);
        },
      );
    }
    final canPublish = !_submitted && !_locationBusy && !widget.publishing && !_picking &&
        caption.text.trim().isNotEmpty && (isPost || _selectedMedia.isNotEmpty);
    return _scaffold(isPost, canPublish);
  }

  Widget _scaffold(bool isPost, bool canPublish) => Scaffold(
    backgroundColor: Colors.black,
    appBar: AppBar(
      backgroundColor: Colors.black,
      elevation: 0,
      centerTitle: true,
      leadingWidth: 75,
      leading: Padding(
        padding: const EdgeInsets.only(left: 8, top: 5, bottom: 5),
        child: OutlinedButton(
          onPressed: () => Navigator.maybePop(context),
          style: OutlinedButton.styleFrom(
            padding: EdgeInsets.zero,
            side: const BorderSide(color: border),
            shape: const StadiumBorder(),
          ),
          child: const Text('Cancel', style: TextStyle(
            color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
        ),
      ),
      title: Text(_editing ? 'Edit $heading' : heading, style: const TextStyle(
        color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 8, top: 5, bottom: 5),
          child: TextButton(
            onPressed: canPublish ? _publishPost : null,
            style: TextButton.styleFrom(
              backgroundColor: canPublish ? green : const Color(0xFF232323),
              disabledBackgroundColor: const Color(0xFF232323),
              shape: const StadiumBorder(),
              padding: const EdgeInsets.symmetric(horizontal: 18),
            ),
            child: Text(
              _usesCubitMedia && context.read<CreatePostCubit>().isMediaUploading
                  ? 'Checking…'
                  : _submitted || widget.publishing || (_usesCubitMedia && context.watch<CreatePostCubit>().state.createPostApiStatus == ApiStatus.loading)
                      ? (_editing ? 'Updating' : 'Publishing')
                      : (_editing ? 'Update' : 'Publish'),
              style: TextStyle(
                color: canPublish ? Colors.black : Colors.grey,
                fontSize: 13, fontWeight: FontWeight.w700)),
          ),
        ),
      ],
    ),
    body: SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _mediaArea(isPost),
        _mediaIndicators(),
        _mediaControls(),
        _profileAndCaption(),
        if (widget.type == AroundShareType.help) _helpFields(),
        if (widget.type == AroundShareType.memory) _moodPicker(),
        if (!isPost) _locationCard(),
        const SizedBox(height: 48),
      ]),
    ),
  );

  Widget _mediaArea(bool isPost) {
    // Square-ish media panel, matching the taller vertical reference layout.
    final mediaHeight = MediaQuery.sizeOf(context).width * 0.98;
    if (_editing) {
      if (widget.existingMedia.isEmpty) return const SizedBox.shrink();
      return SizedBox(height: mediaHeight, child: Stack(fit: StackFit.expand, children: [
        PageView.builder(
          controller: _mediaController,
          scrollBehavior: ScrollConfiguration.of(context).copyWith(dragDevices: {
            PointerDeviceKind.touch, PointerDeviceKind.mouse, PointerDeviceKind.trackpad,
          }),
          itemCount: widget.existingMedia.length,
          onPageChanged: (index) => setState(() => _mediaIndex = index),
          itemBuilder: (_, index) => MediaPreview(
            key: ValueKey(widget.existingMedia[index]), url: widget.existingMedia[index],
            isLocal: false, autoPlay: false, height: mediaHeight, width: double.infinity,
          ),
        ),
        Positioned(bottom: 8, right: 10, child: _counter('${_mediaIndex + 1}/${widget.existingMedia.length}')),
      ]));
    }
    final cubit = _usesCubitMedia ? context.read<CreatePostCubit>() : null;
    final files = cubit?.state.selectedFiles;
    if (_usesCubitMedia && files != null && files.isNotEmpty) {
      return Container(
        height: mediaHeight,
        color: const Color(0xFF101010),
        child: Stack(fit: StackFit.expand, children: [
          PageView.builder(
            controller: _mediaController,
            scrollDirection: Axis.horizontal,
            physics: const PageScrollPhysics(),
            scrollBehavior: ScrollConfiguration.of(context).copyWith(
              dragDevices: {
                PointerDeviceKind.touch,
                PointerDeviceKind.mouse,
                PointerDeviceKind.stylus,
                PointerDeviceKind.invertedStylus,
                PointerDeviceKind.trackpad,
              },
            ),
            onPageChanged: (index) => setState(() => _mediaIndex = index),
            itemCount: files.length,
            itemBuilder: (context, index) {
              final path = files[index].path;
              if (path == null || path.isEmpty) {
                return const Center(child: Text('Image unavailable',
                  style: TextStyle(color: Colors.white70)));
              }
              final ext = path.toLowerCase();
              if (ext.endsWith('.mp4') || ext.endsWith('.mov') ||
                  ext.endsWith('.mkv') || ext.endsWith('.avi')) {
                return _SelectedVideoPreview(
                  key: ValueKey(path),
                  path: path,
                );
              }
              return Image.file(
                File(path),
                key: ValueKey('$index:$path'),
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => const Center(
                  child: Text('Unable to preview this image',
                    style: TextStyle(color: Colors.white70)),
                ),
              );
            },
          ),
          Positioned(top: 8, right: 8,
            child: IconButton(
              onPressed: (cubit == null || cubit.isMediaUploading)
                  ? null
                  : () {
                      final index = _mediaIndex.clamp(0, files.length - 1).toInt();
                      cubit.removeImage(index);
                      final remaining = cubit.state.selectedFiles.length;
                      setState(() => _mediaIndex = remaining == 0 ? 0 : index.clamp(0, remaining - 1).toInt());
                      if (remaining > 0 && _mediaController.hasClients) {
                        _mediaController.jumpToPage(_mediaIndex);
                      }
                    },
              icon: const Icon(Icons.close, color: Colors.white),
              style: IconButton.styleFrom(backgroundColor: Colors.black54),
            ),
          ),
          Positioned(bottom: 8, right: 10,
            child: _counter('${_mediaIndex.clamp(0, files.length - 1) + 1}/${files.length}')),
        ]),
      );
    }
    return Container(
    height: mediaHeight, color: const Color(0xFF101010),
    child: widget.mediaPreview ?? (_selectedMedia.isNotEmpty
      ? Stack(fit: StackFit.expand, children: [
          PageView.builder(
            controller: _mediaController,
            scrollDirection: Axis.horizontal,
            physics: const PageScrollPhysics(),
            scrollBehavior: ScrollConfiguration.of(context).copyWith(
              dragDevices: {
                PointerDeviceKind.touch,
                PointerDeviceKind.mouse,
                PointerDeviceKind.stylus,
                PointerDeviceKind.invertedStylus,
                PointerDeviceKind.trackpad,
              },
            ),
            onPageChanged: (index) => setState(() => _mediaIndex = index),
            itemCount: _selectedMedia.length,
            itemBuilder: (context, index) => Image.file(
              File(_selectedMedia[index].path),
              fit: BoxFit.contain,
              width: double.infinity,
            ),
          ),
          Positioned(
            top: 8, right: 8,
            child: IconButton(
              onPressed: () {
                setState(() {
                  _selectedMedia.removeAt(_mediaIndex.clamp(0, _selectedMedia.length - 1).toInt());
                  _mediaIndex = _selectedMedia.isEmpty ? 0 : _mediaIndex.clamp(0, _selectedMedia.length - 1).toInt();
                });
                if (_selectedMedia.isNotEmpty && _mediaController.hasClients) _mediaController.jumpToPage(_mediaIndex);
                widget.onMediaSelected?.call(List.unmodifiable(_selectedMedia));
              },
              icon: const Icon(Icons.close, color: Colors.white),
              style: IconButton.styleFrom(backgroundColor: Colors.black54),
            ),
          ),
          Positioned(
            bottom: 8, right: 10,
            child: _counter('${_selectedMedia.length}/5'),
          ),
        ])
      : Stack(children: [
      Align(alignment: const Alignment(0, 0.18), child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 52, height: 52, decoration: BoxDecoration(
          shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 1)),
          child: const Icon(Icons.image_outlined, color: Colors.white, size: 24)),
        const SizedBox(height: 14),
        Text(isPost ? 'Add photos, videos or a reel' : 'Add photos or videos',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
        const SizedBox(height: 4),
        Text('Optional · up to 5 photos or 1 video',
          style: const TextStyle(color: Color(0xFFB5B5C1), fontSize: 13)),
        const SizedBox(height: 12),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          ElevatedButton.icon(onPressed: _pickGallery,
            icon: const Icon(Icons.grid_view_rounded, size: 14),
            label: const Text('Select from gallery', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
            style: ElevatedButton.styleFrom(
              backgroundColor: green,
              foregroundColor: Colors.black,
              disabledBackgroundColor: green,
              disabledForegroundColor: Colors.black,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7)),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12))),
          const SizedBox(width: 8),
          OutlinedButton(onPressed: _pickCamera,
            style: OutlinedButton.styleFrom(foregroundColor: Colors.white,
              side: const BorderSide(color: border), padding: const EdgeInsets.all(10),
              minimumSize: const Size(38, 38),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(7))),
            child: const Icon(Icons.camera_alt_outlined, size: 16)),
        ]),
      ])),
      Positioned(bottom: 8, right: 10, child: _counter('${widget.mediaCount}/5')),
    ])),
  );
  }

  Widget _mediaIndicators() {
    final count = _editing ? widget.existingMedia.length : _usesCubitMedia
        ? context.read<CreatePostCubit>().state.selectedFiles.length
        : _selectedMedia.length;
    if (count < 2) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (int i = 0; i < count; i++)
          Semantics(
            button: true,
            label: 'Show image ${i + 1} of $count',
            selected: i == _mediaIndex,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                if (_mediaController.hasClients) {
                  _mediaController.animateToPage(i,
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOut);
                }
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 4),
                child: Container(width: i == _mediaIndex ? 18 : 7, height: 7,
                  decoration: BoxDecoration(color: i == _mediaIndex ? green : Colors.grey,
                    borderRadius: BorderRadius.circular(8))),
              ),
            ),
          ),
      ]),
    );
  }

  Widget _mediaControls() {
    if (_editing) return const SizedBox.shrink();
    final cubit = _usesCubitMedia ? context.read<CreatePostCubit>() : null;
    final state = cubit?.state;
    final count = state?.selectedFiles.length ?? _selectedMedia.length;
    if (count == 0) return const SizedBox.shrink();
    final busy = _picking || (cubit?.isMediaUploading ?? false);
    final video = cubit?.selectedType == 'video';
    final missing = state == null ? 0 : state.selectedFiles.asMap().keys.where((index) => !state.adultContent.any((item) => item.containsKey('$index') && item['url'] is String && (item['url'] as String).isNotEmpty)).length;
    final flagged = state?.adultContent.any((item) => item.values.contains(true)) ?? false;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 2, 12, 2),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text('$count/${video ? 1 : 5}',
              style: const TextStyle(color: Colors.white70, fontSize: 12)),
            const SizedBox(width: 8),
            IconButton(
              tooltip: 'Add from gallery',
              onPressed: busy || video || count >= 5 ? null : _pickGallery,
              icon: const Icon(Icons.add_photo_alternate_outlined, size: 22),
              style: IconButton.styleFrom(foregroundColor: green,
                disabledForegroundColor: Colors.grey, backgroundColor: panel),
            ),
            const SizedBox(width: 4),
            IconButton(
              tooltip: 'Take a photo',
              onPressed: busy || video || count >= 5 ? null : _pickCamera,
              icon: const Icon(Icons.camera_alt_outlined, size: 22),
              style: IconButton.styleFrom(foregroundColor: green,
                disabledForegroundColor: Colors.grey, backgroundColor: panel),
            ),
          ],
        ),
        if (busy) ...[
          const LinearProgressIndicator(color: green),
          const SizedBox(height: 6),
          const Text('Checking media…', style: TextStyle(color: Colors.white70, fontSize: 13)),
        ] else if (flagged)
          const Text('Remove media flagged by the content check before publishing.', style: TextStyle(color: Colors.orangeAccent, fontSize: 13))
        else if (missing > 0)
          const Text('Some media could not be uploaded or checked. Remove the affected item and select it again.', style: TextStyle(color: Colors.orangeAccent, fontSize: 13)),
      ]),
    );
  }

  Widget _counter(String value) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(color: const Color(0xFF080808), borderRadius: BorderRadius.circular(14)),
    child: Text(value, style: const TextStyle(color: Colors.white, fontSize: 10)));

  Widget _profileAndCaption() => Padding(
    padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(radius: 15, child: ClipOval(child: ImageLoader.profileAvatar(widget.profileImageUrl, width: 30, height: 30))),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(widget.username,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14, fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 6),
                  if (!_editing) Material(
                    key: _audienceAnchorKey,
                    color: const Color(0xFF1D1D1D),
                    borderRadius: BorderRadius.circular(5),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(5),
                      onTap: _canEditAudience ? _chooseAudience : null,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 4),
                        decoration: BoxDecoration(
                          border: Border.all(color: const Color(0xFF393939)),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(_effectiveAudience == 'Local' ? Icons.location_on_outlined : Icons.public,
                              color: Colors.white70, size: 12),
                            const SizedBox(width: 4),
                            Text(_effectiveAudience, style: const TextStyle(
                              color: Colors.white, fontSize: 10,
                              fontWeight: FontWeight.w600)),
                            if (_canEditAudience) ...[
                              const SizedBox(width: 4),
                              const Icon(Icons.edit_outlined,
                                color: Colors.white70, size: 12),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: caption,
                maxLength: 2200,
                minLines: 3,
                maxLines: 6,
                onChanged: (value) {
                  if (!_editing && widget.type == AroundShareType.post) {
                    context.read<CreatePostCubit>().state.captionController.value.text = value;
                  }
                  setState(() {});
                  widget.onCaptionChanged?.call(value);
                },
                style: const TextStyle(
                  color: Colors.white, fontSize: 14, height: 1.45),
                decoration: InputDecoration(
                  hintText: hint,
                  hintStyle: const TextStyle(
                    color: Color(0xFFAAAAAA), fontSize: 14, height: 1.45),
                  filled: true,
                  fillColor: const Color(0xFF141414),
                  counterText: '',
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF363636))),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: green, width: 1.5)),
                ),
              ),
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerRight,
                child: Text('${caption.text.length}/2200',
                  style: const TextStyle(
                    color: Color(0xFF858585), fontSize: 10)),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _helpFields() => Padding(padding: const EdgeInsets.fromLTRB(12, 14, 12, 0),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Text('What do you need help with?', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      Row(children: [Expanded(child: _helpButton('Emergency', Icons.warning_amber_rounded)),
        const SizedBox(width: 8), Expanded(child: _helpButton('Lost and Found', Icons.person_search_outlined))]),
      if (helpKind == 'Emergency') ...[
      const SizedBox(height: 10),
      Material(
        color: panel,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: border),
          borderRadius: BorderRadius.circular(10),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: _editing ? null : _showEmergencyTypeSheet,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
            child: Row(children: [
              Expanded(child: Row(children: [
                Flexible(child: Text(
                  emergencyType.isEmpty ? 'Choose emergency type' : emergencyType,
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                  overflow: TextOverflow.ellipsis,
                )),
                if (emergencyType.isEmpty) ...[
                  const SizedBox(width: 12),
                  const Text('Optional', style: TextStyle(color: Colors.white54, fontSize: 10)),
                ],
              ])),
              const Icon(Icons.keyboard_arrow_down, color: Colors.white70, size: 20),
            ]),
          ),
        ),
      ),
      ],
      const SizedBox(height: 10),
      Container(padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: panel, border: Border.all(color: border), borderRadius: BorderRadius.circular(12)),
        child: Column(children: [
          Row(children: [
            const Expanded(
              child: Text('Status:', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
            ),
            Expanded(
              child: Center(
                child: Text(active ? 'Open' : 'Closed',
                  style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
              ),
            ),
            Expanded(
              child: Align(
                alignment: Alignment.centerRight,
                child: Switch(value: active, activeColor: Colors.white, activeTrackColor: green,
                  onChanged: (v) { setState(() { active = v; if (_editing) _statusChanged = true; }); widget.onStatusChanged?.call(v); }),
              ),
            ),
          ]),
          Container(width: double.infinity, padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: const Color(0xFF35280E), borderRadius: BorderRadius.circular(8)),
            child: const Text('After 30 days it will be marked as inactive. You have to update it to continue or close it once you’re done with this post.',
              style: TextStyle(color: Color(0xFFFFC44A), fontSize: 13))),
        ])),
    ]));

  static const List<String> _emergencyTypes = [
    'Skip',
    'Medical Emergencies',
    'Blood-Related Emergencies',
    'Fire Accidents',
    'Road Accidents',
    'Road Closures',
    'Natural Disasters',
    'Gas Leaks and Chemical Hazards',
    'Crime or Public Safety Threats',
    'Utility or Infrastructure Failures',
    'Public Health Emergencies',
    'Others',
  ];

  Future<void> _showEmergencyTypeSheet() async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: const Color(0xFF141414),
      barrierColor: Colors.black.withValues(alpha: 0.72),
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) => FractionallySizedBox(
        heightFactor: 0.78,
        child: Column(children: [
          const SizedBox(height: 8),
          Container(width: 34, height: 4,
            decoration: BoxDecoration(color: const Color(0xFF454545),
              borderRadius: BorderRadius.circular(4))),
          const SizedBox(height: 14),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 14),
            child: Align(alignment: Alignment.centerLeft,
              child: Text('Emergency type',
                style: TextStyle(color: Colors.white, fontSize: 14,
                  fontWeight: FontWeight.w800))),
          ),
          const SizedBox(height: 6),
          Expanded(child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 13),
            itemCount: _emergencyTypes.length,
            separatorBuilder: (_, __) => const Divider(
              height: 1, thickness: 0.6, color: Color(0xFF282828)),
            itemBuilder: (_, index) {
              final option = _emergencyTypes[index];
              final checked = option == (emergencyType.isEmpty ? 'Skip' : emergencyType);
              return InkWell(
                onTap: () => Navigator.of(sheetContext).pop(option),
                child: SizedBox(height: 42, child: Row(children: [
                  Expanded(child: Text(option,
                    style: const TextStyle(color: Colors.white,
                      fontSize: 13, fontWeight: FontWeight.w600))),
                  if (checked) const Icon(Icons.check, color: green, size: 18),
                ])),
              );
            },
          )),
          SizedBox(height: MediaQuery.of(sheetContext).padding.bottom + 8),
        ]),
      ),
    );
    if (!mounted || selected == null) return;
    final value = selected == 'Skip' ? '' : selected;
    setState(() => emergencyType = value);
    widget.onEmergencyTypeChanged?.call(value);
  }

  Widget _helpButton(String name, IconData icon) {
    final selected = helpKind == name;
    final selectedColor = name == 'Emergency'
        ? const Color(0xFFFFA21A)
        : green;
    final selectedBackground = name == 'Emergency'
        ? const Color(0xFF2A1905)
        : const Color(0xFF0E200D);
    return OutlinedButton.icon(
      onPressed: _editing ? null : () {
        if (helpKind == name) return;
        setState(() {
          helpKind = name;
          if (name != 'Emergency') emergencyType = '';
        });
        if (name != 'Emergency') widget.onEmergencyTypeChanged?.call('');
        widget.onCategoryChanged?.call(name);
      },
      icon: Icon(icon, size: 16, color: selected ? selectedColor : Colors.white),
      label: Text(name, style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.bold,
        color: selected ? selectedColor : Colors.white,
      )),
      style: OutlinedButton.styleFrom(
        backgroundColor: selected ? selectedBackground : panel,
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
        side: BorderSide(color: selected ? selectedColor : border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
      ),
    );
  }

  static const List<String> _memoryMoods = ['😀', '😞', '😨', '😡', '🤮', '😯'];

  Widget _moodPicker() => Padding(padding: const EdgeInsets.fromLTRB(12, 20, 12, 4),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Mood', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
      const SizedBox(height: 9),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: _memoryMoods.map((emoji) => GestureDetector(
          onTap: _editing ? null : () {setState(() => mood = emoji); widget.onMoodChanged?.call(emoji);},
          child: Container(width: 39, height: 39, alignment: Alignment.center,
            decoration: BoxDecoration(shape: BoxShape.circle, color: panel,
              border: Border.all(color: mood == emoji ? green : border, width: mood == emoji ? 2 : 1)),
            child: Text(emoji, style: const TextStyle(fontSize: 19))))).toList()),
    ]));

  Widget _locationCard() {
    final apiKey = dotenv.env['GOOGLE_MAPS_API_KEY'] ?? '';
    final outline = OutlineInputBorder(
      borderRadius: BorderRadius.circular(9),
      borderSide: const BorderSide(color: border),
    );
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 16, 12, 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF101010),
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Location', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        widget.locationSearch ?? (apiKey.isEmpty
          ? TextField(
              controller: _locationSearchController,
              style: const TextStyle(color: Colors.white, fontSize: 14),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search, color: Colors.white54, size: 18),
                hintText: 'Configure GOOGLE_MAPS_API_KEY for place search',
                hintStyle: const TextStyle(color: Colors.white54, fontSize: 10),
                filled: true, fillColor: panel, enabledBorder: outline, focusedBorder: outline,
              ),
            )
          : GooglePlaceAutoCompleteTextField(
              textEditingController: _locationSearchController,
              googleAPIKey: apiKey,
              countries: const ['in'],
              isLatLngRequired: true,
              isCrossBtnShown: false,
              textStyle: const TextStyle(color: Colors.white, fontSize: 14),
              boxDecoration: BoxDecoration(
                color: panel, borderRadius: BorderRadius.circular(9),
                border: Border.all(color: border),
              ),
              inputDecoration: const InputDecoration(
                prefixIcon: Icon(Icons.search, color: Colors.white54, size: 18),
                hintText: 'Search for a place, landmark or address',
                hintStyle: TextStyle(color: Colors.white54, fontSize: 13),
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 13),
              ),
              itemClick: (prediction) {
                FocusManager.instance.primaryFocus?.unfocus();
              },
              getPlaceDetailWithLatLng: (prediction) {
                if (_locationBusy) return;
                final lat = double.tryParse(prediction.lat ?? '');
                final lng = double.tryParse(prediction.lng ?? '');
                if (lat != null && lng != null) {
                  _moveToLocation(LatLng(lat, lng), address: prediction.description);
                } else if (mounted) {
                  setState(() => _locationError = 'Could not find the selected location. Please try again.');
                }
              },
            )),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: _locationBusy ? null : _fetchCurrentLocation,
            icon: _fetchingLocation
                ? const SizedBox(width: 13, height: 13,
                    child: CircularProgressIndicator(strokeWidth: 2, color: green))
                : const Icon(Icons.my_location, size: 13, color: green),
            label: Text(_fetchingLocation ? 'Finding location...' : 'Fetch current location',
              style: const TextStyle(color: green, fontSize: 13)),
          ),
        ),
        if (_locationError != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(_locationError!, style: const TextStyle(color: Colors.orangeAccent, fontSize: 13)),
          ),
        if (_editing)
          DropdownButtonFormField<String>(
            value: _editShowLocation == null ? 'keep' : (_editShowLocation! ? 'show' : 'hide'),
            dropdownColor: panel,
            style: const TextStyle(color: Colors.white, fontSize: 13),
            decoration: const InputDecoration(labelText: 'Show location on this post'),
            items: const [
              DropdownMenuItem(value: 'keep', child: Text('Keep existing setting')),
              DropdownMenuItem(value: 'show', child: Text('Show location')),
              DropdownMenuItem(value: 'hide', child: Text('Hide location')),
            ],
            onChanged: (value) => setState(() => _editShowLocation = value == 'keep' ? null : value == 'show'),
          )
        else Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Show location on this post',
              style: TextStyle(color: Color(0xFFB5B5B5), fontSize: 13)),
            Text(_selectedLocation == null ? 'Add a location first.' : 'Choose whether to display your location.',
              style: TextStyle(color: Color(0xFF858585), fontSize: 10)),
          ])),
          Switch(
            value: _showLocation,
            activeTrackColor: green,
            onChanged: (value) => setState(() => _showLocation = value),
          ),
        ]),
        const SizedBox(height: 8),
        SizedBox(
          height: 180,
          width: double.infinity,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: widget.mapPicker ?? GoogleMap(
              initialCameraPosition: const CameraPosition(target: _initialMapCenter, zoom: 12),
              onMapCreated: (controller) {
                _mapController = controller;
                if (_selectedLocation != null) {
                  controller.moveCamera(CameraUpdate.newLatLngZoom(_selectedLocation!, 16));
                }
              },
              onTap: (position) => _moveToLocation(position),
              markers: _selectedLocation == null ? {} : {
                Marker(markerId: const MarkerId('selected_location'), position: _selectedLocation!),
              },
              zoomControlsEnabled: true,
              myLocationButtonEnabled: false,
              mapToolbarEnabled: false,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(children: [
          const Expanded(child: Text('Place not in search? Enter address manually',
            style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600))),
          Switch(
            value: manualAddress,
            activeTrackColor: green,
            onChanged: _locationBusy ? null : (value) {
              setState(() { manualAddress = value; _manualResolvedAddress = null; });
              widget.onManualAddressChanged?.call(value);
            },
          ),
        ]),
        if (manualAddress) ...[
          const SizedBox(height: 4),
          TextField(
            controller: _manualAddressController,
            enabled: !_locationBusy,
            onChanged: (_) => setState(() => _manualResolvedAddress = null),
            minLines: 2,
            maxLines: 4,
            style: const TextStyle(color: Colors.white, fontSize: 14),
            decoration: InputDecoration(
              hintText: 'Shop, street, area, city',
              hintStyle: const TextStyle(color: Colors.white54, fontSize: 13),
              filled: true,
              fillColor: panel,
              enabledBorder: outline,
              focusedBorder: outline,
              contentPadding: const EdgeInsets.all(12),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: _locationBusy ? null : _resolveManualAddress,
              icon: const Icon(Icons.place_outlined, size: 14, color: green),
              label: Text(_resolvingLocation ? 'Finding location...' : 'Find on map',
                style: const TextStyle(color: green, fontSize: 12)),
            ),
          ),
          const SizedBox(height: 8),
        ],
        const Text('If not found, search using area and city, or select a location on the map.',
          style: TextStyle(color: Color(0xFF898991), fontSize: 10)),
      ]),
    );
  }
}


/// Local compose preview. Initialize one controller for the selected video
/// and display its first frame immediately, without starting playback.
/// Keep it keyed by file path so unrelated composer rebuilds do not recreate it.
class _SelectedVideoPreview extends StatefulWidget {
  const _SelectedVideoPreview({super.key, required this.path});

  final String path;

  @override
  State<_SelectedVideoPreview> createState() => _SelectedVideoPreviewState();
}

class _SelectedVideoPreviewState extends State<_SelectedVideoPreview> {
  VideoPlayerController? _player;
  bool _loading = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _openPreview();
  }

  Future<void> _openPreview() async {
    if (_loading || _player != null) return;
    setState(() {
      _loading = true;
      _failed = false;
    });
    final player = VideoPlayerController.file(File(widget.path));
    _player = player;
    try {
      await player.initialize().timeout(const Duration(seconds: 15));
      if (!mounted || _player != player) return;
      // The initialized player is paused by default. Render its video texture
      // behind the play button; do not autoplay or play audio on selection.
      setState(() => _loading = false);
    } catch (_) {
      if (!mounted || _player != player) return;
      setState(() {
        _player = null;
        _loading = false;
        _failed = true;
      });
      try {
        await player.dispose();
      } catch (_) {}
    }
  }

  Future<void> _togglePlayback(VideoPlayerController player) async {
    try {
      if (player.value.isPlaying) {
        await player.pause();
      } else {
        if (player.value.position >= player.value.duration) {
          await player.seekTo(Duration.zero);
        }
        if (mounted && _player == player) await player.play();
      }
    } catch (_) {
      if (mounted && _player == player) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    final player = _player;
    _player = null;
    player?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final player = _player;
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF2EB92D)),
      );
    }
    if (player == null) {
      return Center(
        child: TextButton.icon(
          onPressed: _openPreview,
          icon: const Icon(Icons.play_circle_outline, size: 36),
          label: Text(_failed ? 'Retry video preview' : 'Preview video'),
          style: TextButton.styleFrom(foregroundColor: Colors.white),
        ),
      );
    }
    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: player,
      builder: (context, value, child) {
        if (value.hasError || _failed) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Unable to play this video on this device. '
                'You can remove it or publish if the media check passed.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70),
              ),
            ),
          );
        }
        return Stack(
          fit: StackFit.expand,
          children: [
            Center(
              child: AspectRatio(
                aspectRatio: value.aspectRatio > 0
                    ? value.aspectRatio
                    : 16 / 9,
                child: VideoPlayer(player),
              ),
            ),
            Center(
              child: IconButton(
                tooltip: value.isPlaying ? 'Pause video' : 'Play video',
                onPressed: () => _togglePlayback(player),
                icon: Icon(
                  value.isPlaying ? Icons.pause : Icons.play_arrow,
                  size: 32,
                ),
                style: IconButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: Colors.black54,
                ),
              ),
            ),
            Positioned(
              left: 12,
              right: 48,
              bottom: 12,
              child: VideoProgressIndicator(
                player,
                allowScrubbing: true,
                colors: const VideoProgressColors(
                  playedColor: Color(0xFF2EB92D),
                  bufferedColor: Colors.white54,
                  backgroundColor: Colors.white24,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
